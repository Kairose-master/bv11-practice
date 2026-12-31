// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/PermitToken.sol";

contract PermitTokenTest is UnitTest {
    event Approval(address indexed owner, address indexed spender, uint256 amount);

    uint256 internal constant KEY = 0xA11CE;
    uint256 internal constant N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;
    PermitToken internal t;
    address internal owner;
    address internal s = who("spender");

    function setUp() public {
        vmx.warp(1_000);
        owner = vm.addr(KEY);
        t = new PermitToken(owner, 500);
    }

    function _domain(address token, uint256 chain) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("BV Permit"),
                keccak256("1"),
                chain,
                token
            )
        );
    }

    function _sign(bytes32 domain, address spender, uint256 value, uint256 nonce, uint256 deadline)
        internal
        view
        returns (uint8, bytes32, bytes32)
    {
        bytes32 h = keccak256(
            abi.encode(
                keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                owner,
                spender,
                value,
                nonce,
                deadline
            )
        );
        return vm.sign(KEY, keccak256(abi.encodePacked(hex"1901", domain, h)));
    }

    function test_Domain_FollowsChain() public {
        assertEq(t.DOMAIN_SEPARATOR(), _domain(address(t), block.chainid), unicode"지금 체인");
        vm.chainId(999);
        assertEq(t.DOMAIN_SEPARATOR(), _domain(address(t), 999), unicode"체인이 바뀌면 다시 계산");
    }

    function test_Permit_SetsAllowanceForAnyRelayer() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), block.chainid), s, 200, 0, 1_000);
        vm.expectEmit(true, true, false, true, address(t));
        emit Approval(owner, s, 200);
        vm.prank(who("relayer"));
        t.permit(owner, s, 200, 1_000, v, r, ss);
        assertEq(t.allowance(owner, s), 200, unicode"허용량");
        assertEq(t.nonces(owner), 1, unicode"논스");
        vm.prank(s);
        t.transferFrom(owner, s, 200);
        assertEq(t.balanceOf(s), 200, unicode"허용량으로 옮긴다");
    }

    function test_Permit_CannotReviveRevokedApproval() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), block.chainid), s, 200, 0, 2_000);
        t.permit(owner, s, 200, 2_000, v, r, ss);
        vm.prank(owner);
        t.approve(s, 0);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 200, 2_000, v, r, ss);
        assertEq(t.allowance(owner, s), 0, unicode"회수한 채로 남는다");
    }

    function test_Permit_Deadline() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), block.chainid), s, 200, 0, 1_500);
        vmx.warp(1_501);
        vm.expectRevert(PermitToken.PermitExpired.selector);
        t.permit(owner, s, 200, 1_500, v, r, ss);
        vmx.warp(1_500);
        t.permit(owner, s, 200, 1_500, v, r, ss);
        assertEq(t.allowance(owner, s), 200, unicode"기한과 같은 시각은 유효");
    }

    function test_Permit_FieldsAreBound() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), block.chainid), s, 200, 0, 1_500);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 201, 1_500, v, r, ss);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, who("thief"), 200, 1_500, v, r, ss);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 200, 1_501, v, r, ss);
    }

    function test_Permit_OtherChainOrToken() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), 5), s, 200, 0, 1_500);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 200, 1_500, v, r, ss);
        (v, r, ss) = _sign(_domain(address(0xBEEF), block.chainid), s, 200, 0, 1_500);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 200, 1_500, v, r, ss);
    }

    function test_Permit_ZeroOwnerNeverSigns() public {
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(address(0), s, 200, 1_500, 0, 0, 0);
    }

    function test_Permit_RejectsHighS() public {
        (uint8 v, bytes32 r, bytes32 ss) = _sign(_domain(address(t), block.chainid), s, 200, 0, 1_500);
        vm.expectRevert(PermitToken.InvalidSignature.selector);
        t.permit(owner, s, 200, 1_500, v == 27 ? 28 : 27, r, bytes32(N - uint256(ss)));
    }
}
