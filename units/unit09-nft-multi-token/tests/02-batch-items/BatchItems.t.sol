// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/BatchItems.sol";

contract Box is IERC1155Receiver {
    uint256 public singles;
    uint256 public batches;
    uint256 public seenBalance;
    bool public lie;

    function setLie(bool v) external {
        lie = v;
    }

    function onERC1155Received(address, address, uint256 id, uint256, bytes calldata) external returns (bytes4) {
        singles++;
        seenBalance = BatchItems(msg.sender).balanceOf(address(this), id);
        return lie ? bytes4(0) : IERC1155Receiver.onERC1155Received.selector;
    }

    function onERC1155BatchReceived(address, address, uint256[] calldata, uint256[] calldata, bytes calldata)
        external
        returns (bytes4)
    {
        batches++;
        return lie ? bytes4(0) : IERC1155Receiver.onERC1155BatchReceived.selector;
    }
}

contract BatchItemsTest is UnitTest {
    event TransferBatch(
        address indexed operator, address indexed from, address indexed to, uint256[] ids, uint256[] amounts
    );

    BatchItems internal m;
    address internal a = who("a");
    address internal b = who("b");

    function setUp() public {
        m = new BatchItems();
        m.mint(a, 1, 1);
        m.mint(a, 3, 8);
    }

    function _u(uint256 x, uint256 y) internal pure returns (uint256[] memory r) {
        r = new uint256[](2);
        (r[0], r[1]) = (x, y);
    }

    function test_Single_Moves() public {
        vm.prank(a);
        m.safeTransferFrom(a, b, 3, 5, "");
        assertEq(m.balanceOf(a, 3), 3, unicode"준 사람");
        assertEq(m.balanceOf(b, 3), 5, unicode"받은 사람");
        assertEq(m.balanceOf(a, 1), 1, unicode"다른 종류는 그대로");
    }

    function test_Batch_MovesAllAndEmitsOnce() public {
        vm.expectEmit(true, true, true, true, address(m));
        emit TransferBatch(a, a, b, _u(1, 3), _u(1, 8));
        vm.prank(a);
        m.safeBatchTransferFrom(a, b, _u(1, 3), _u(1, 8), "");
        assertEq(m.balanceOf(b, 1), 1, unicode"검");
        assertEq(m.balanceOf(b, 3), 8, unicode"물약");
    }

    function test_Batch_RepeatedIdIsSequential() public {
        vm.prank(a);
        m.safeBatchTransferFrom(a, b, _u(3, 3), _u(5, 3), "");
        assertEq(m.balanceOf(b, 3), 8, unicode"합쳐서 8");
        assertEq(m.balanceOf(a, 3), 0, unicode"남지 않는다");
        m.mint(a, 3, 8);
        vm.expectRevert(abi.encodeWithSelector(BatchItems.InsufficientBalance.selector, uint256(3)));
        vm.prank(a);
        m.safeBatchTransferFrom(a, b, _u(3, 3), _u(5, 5), "");
    }

    function test_Batch_AllOrNothing() public {
        vm.expectRevert(abi.encodeWithSelector(BatchItems.InsufficientBalance.selector, uint256(1)));
        vm.prank(a);
        m.safeBatchTransferFrom(a, b, _u(3, 1), _u(8, 2), "");
        assertEq(m.balanceOf(a, 3), 8, unicode"앞의 것도 되돌린다");
    }

    function test_Lengths_MustMatch() public {
        vmx.startPrank(a);
        vm.expectRevert(BatchItems.LengthMismatch.selector);
        m.safeBatchTransferFrom(a, b, _u(1, 3), new uint256[](1), "");
        vm.expectRevert(BatchItems.LengthMismatch.selector);
        m.balanceOfBatch(new address[](1), _u(1, 3));
        vmx.stopPrank();
    }

    function test_BalanceBatch_PairsUp() public view {
        address[] memory o = new address[](2);
        (o[0], o[1]) = (a, b);
        uint256[] memory r = m.balanceOfBatch(o, _u(3, 3));
        assertEq(r[0], 8, unicode"a 의 3번");
        assertEq(r[1], 0, unicode"b 의 3번");
    }

    function test_Authorization() public {
        vm.expectRevert(BatchItems.NotAuthorized.selector);
        vm.prank(b);
        m.safeTransferFrom(a, b, 3, 1, "");
        vm.expectRevert(BatchItems.NotAuthorized.selector);
        vm.prank(b);
        m.safeBatchTransferFrom(a, b, _u(1, 3), _u(1, 1), "");
        vm.prank(a);
        m.setApprovalForAll(b, true);
        vm.prank(b);
        m.safeTransferFrom(a, b, 3, 1, "");
        assertEq(m.balanceOf(b, 3), 1, unicode"전체 승인을 받으면 된다");
        vm.expectRevert(BatchItems.ZeroAddress.selector);
        vm.prank(a);
        m.safeTransferFrom(a, address(0), 3, 1, "");
    }

    function test_Receiver_MatchingCallback() public {
        Box box = new Box();
        vmx.startPrank(a);
        m.safeTransferFrom(a, address(box), 3, 2, "");
        m.safeBatchTransferFrom(a, address(box), _u(1, 3), _u(1, 1), "");
        vmx.stopPrank();
        assertEq(box.singles(), 1, unicode"한 종류용 콜백");
        assertEq(box.batches(), 1, unicode"묶음용 콜백");
        assertEq(box.seenBalance(), 2, unicode"콜백 때 이미 옮겨져 있다");
        box.setLie(true);
        vm.expectRevert(BatchItems.UnsafeReceiver.selector);
        vm.prank(a);
        m.safeTransferFrom(a, address(box), 3, 1, "");
        vm.expectRevert(BatchItems.UnsafeReceiver.selector);
        vm.prank(a);
        m.safeBatchTransferFrom(a, address(box), _u(3, 3), _u(1, 1), "");
    }

    function test_SelfTransfer_KeepsTotal() public {
        vm.prank(a);
        m.safeTransferFrom(a, a, 3, 8, "");
        assertEq(m.balanceOf(a, 3), 8, unicode"그대로");
    }

    function test_SupportsInterface() public view {
        assertTrue(m.supportsInterface(0xd9b67a26), "ERC-1155");
        assertTrue(m.supportsInterface(0x01ffc9a7), "ERC-165");
        assertFalse(m.supportsInterface(0x80ac58cd), unicode"ERC-721 은 아니다");
    }
}
