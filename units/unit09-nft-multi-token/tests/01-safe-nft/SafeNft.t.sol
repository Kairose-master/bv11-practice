// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/SafeNft.sol";

contract GoodReceiver is IERC721Receiver {
    address public seenOwner;
    bytes32 public seen;

    function onERC721Received(address op, address from, uint256 id, bytes calldata data) external returns (bytes4) {
        seenOwner = SafeNft(msg.sender).ownerOf(id);
        seen = keccak256(abi.encode(op, from, id, data));
        return IERC721Receiver.onERC721Received.selector;
    }
}

contract LiarReceiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return 0x12345678;
    }
}

contract NoReceiver {}

contract SafeNftTest is UnitTest {
    event Transfer(address indexed from, address indexed to, uint256 indexed id);

    SafeNft internal n;
    address internal a = who("a");
    address internal b = who("b");
    address internal op = who("operator");

    function setUp() public {
        n = new SafeNft();
        n.mint(a, 7);
        n.mint(b, 8);
    }

    function test_Transfer_ByOwner() public {
        vm.expectEmit(true, true, true, true, address(n));
        emit Transfer(a, b, 7);
        vm.prank(a);
        n.transferFrom(a, b, 7);
        assertEq(n.ownerOf(7), b, unicode"새 주인");
        assertEq(n.balanceOf(a), 0, unicode"준 사람");
        assertEq(n.balanceOf(b), 2, unicode"받은 사람");
    }

    function test_Transfer_ClearsSingleApproval() public {
        vm.prank(a);
        n.approve(op, 7);
        vm.prank(a);
        n.transferFrom(a, b, 7);
        assertEq(n.getApproved(7), address(0), unicode"승인을 지운다");
        vm.expectRevert(SafeNft.NotAuthorized.selector);
        vm.prank(op);
        n.transferFrom(b, op, 7);
    }

    function test_Transfer_ByApprovedAndOperator() public {
        vm.prank(a);
        n.approve(op, 7);
        vm.prank(op);
        n.transferFrom(a, b, 7);
        vm.prank(b);
        n.setApprovalForAll(op, true);
        vmx.startPrank(op);
        n.transferFrom(b, a, 7);
        n.transferFrom(b, a, 8);
        vmx.stopPrank();
        assertEq(n.balanceOf(a), 2, unicode"전체 승인으로 둘 다");
    }

    function test_Transfer_Rejects() public {
        vm.expectRevert(SafeNft.NotAuthorized.selector);
        vm.prank(op);
        n.transferFrom(a, op, 7);
        vm.expectRevert(SafeNft.WrongOwner.selector);
        vm.prank(a);
        n.transferFrom(b, a, 7);
        vm.expectRevert(SafeNft.ZeroAddress.selector);
        vm.prank(a);
        n.transferFrom(a, address(0), 7);
        vm.expectRevert(SafeNft.NoSuchToken.selector);
        n.transferFrom(a, b, 99);
    }

    function test_Approve_WhoMay() public {
        vm.expectRevert(SafeNft.NotAuthorized.selector);
        vm.prank(b);
        n.approve(b, 7);
        vm.prank(a);
        n.approve(b, 7);
        vm.expectRevert(SafeNft.NotAuthorized.selector);
        vm.prank(b);
        n.approve(op, 7);
        vm.prank(a);
        n.setApprovalForAll(op, true);
        vm.prank(op);
        n.approve(op, 7);
        assertEq(n.getApproved(7), op, unicode"전체 승인을 받은 쪽은 개별 승인도 한다");
    }

    function test_Safe_CallsReceiverAfterUpdate() public {
        GoodReceiver r = new GoodReceiver();
        vm.prank(a);
        n.setApprovalForAll(op, true);
        vm.prank(op);
        n.safeTransferFrom(a, address(r), 7, "hi");
        assertEq(r.seenOwner(), address(r), unicode"콜백 때 이미 새 주인");
        assertEq(r.seen(), keccak256(abi.encode(op, a, uint256(7), bytes("hi"))), unicode"콜백 인자");
    }

    function test_Safe_RejectsBadReceivers() public {
        address liar = address(new LiarReceiver());
        address none = address(new NoReceiver());
        vmx.startPrank(a);
        vm.expectRevert(SafeNft.UnsafeReceiver.selector);
        n.safeTransferFrom(a, liar, 7, "");
        vm.expectRevert(SafeNft.UnsafeReceiver.selector);
        n.safeTransferFrom(a, none, 7, "");
        n.safeTransferFrom(a, b, 7, "");
        vmx.stopPrank();
        assertEq(n.ownerOf(7), b, unicode"코드 없는 주소에는 묻지 않는다");
    }

    function test_SupportsInterface() public view {
        assertTrue(n.supportsInterface(0x01ffc9a7), "ERC-165");
        assertTrue(n.supportsInterface(0x80ac58cd), "ERC-721");
        assertFalse(n.supportsInterface(0xffffffff), unicode"언제나 거짓");
        assertFalse(n.supportsInterface(0xd9b67a26), unicode"ERC-1155 는 아니다");
    }
}
