// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/VoucherOnce.sol";

contract VoucherOnceTest is UnitTest {
    uint256 internal constant KEY = 0x1550E;
    uint256 internal constant N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;
    VoucherOnce internal v;
    address internal a = who("a");
    address internal thief = who("thief");

    function setUp() public {
        vmx.warp(1_000);
        v = new VoucherOnce(vm.addr(KEY));
    }

    function _sig(uint256 chain, address target, address to, uint256 amount, uint256 id, uint256 deadline)
        internal
        pure
        returns (bytes memory)
    {
        bytes32 h = keccak256(abi.encode(chain, target, to, amount, id, deadline));
        return signed(KEY, keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n32", h)));
    }

    function _ok(uint256 id) internal view returns (bytes memory) {
        return _sig(block.chainid, address(v), a, 100, id, 2_000);
    }

    function _twin(bytes memory sig) internal pure returns (bytes memory) {
        bytes32 r;
        bytes32 s;
        assembly {
            r := mload(add(sig, 32))
            s := mload(add(sig, 64))
        }
        return abi.encodePacked(r, bytes32(N - uint256(s)), uint8(sig[64]) == 27 ? uint8(28) : uint8(27));
    }

    function test_Redeem_AnyoneSubmitsOwnerReceives() public {
        vm.prank(thief);
        v.redeem(a, 100, 7, 2_000, _ok(7));
        assertEq(v.pointsOf(a), 100, unicode"교환권의 주인이 받는다");
        assertEq(v.pointsOf(thief), 0, unicode"제출한 사람은 받지 않는다");
    }

    function test_Redeem_OncePerId() public {
        v.redeem(a, 100, 7, 2_000, _ok(7));
        vm.expectRevert(VoucherOnce.AlreadyUsed.selector);
        v.redeem(a, 100, 7, 2_000, _ok(7));
        v.redeem(a, 100, 3, 2_000, _ok(3));
        assertEq(v.pointsOf(a), 200, unicode"번호가 다르면 순서와 상관없이 된다");
    }

    function test_Redeem_TwinIsRejected() public {
        bytes memory twin = _twin(_ok(7));
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, twin);
        v.redeem(a, 100, 7, 2_000, _ok(7));
        vm.expectRevert(VoucherOnce.AlreadyUsed.selector);
        v.redeem(a, 100, 7, 2_000, twin);
    }

    function test_Redeem_FieldsAreBound() public {
        bytes memory sig = _ok(7);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(thief, 100, 7, 2_000, sig);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 101, 7, 2_000, sig);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 8, 2_000, sig);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 3_000, sig);
    }

    function test_Redeem_OtherChainOrContract() public {
        bytes memory sig = _sig(block.chainid + 1, address(v), a, 100, 7, 2_000);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, sig);
        sig = _sig(block.chainid, address(0xBEEF), a, 100, 7, 2_000);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, sig);
        sig = _ok(7);
        vm.chainId(999); // 체인이 갈라진 뒤에는 옛 체인의 서명이 통하지 않는다
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, sig);
    }

    function test_Redeem_DeadlineInclusive() public {
        bytes memory sig = _ok(7);
        vmx.warp(2_001);
        vm.expectRevert(VoucherOnce.Expired.selector);
        v.redeem(a, 100, 7, 2_000, sig);
        vmx.warp(2_000);
        v.redeem(a, 100, 7, 2_000, sig);
        assertEq(v.pointsOf(a), 100, unicode"정각은 유효");
    }

    function test_Redeem_LengthIsExact() public {
        bytes memory sig = _ok(7);
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, abi.encodePacked(sig, uint8(0)));
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        v.redeem(a, 100, 7, 2_000, "");
    }

    function test_ZeroIssuer_NeverSigns() public {
        VoucherOnce z = new VoucherOnce(address(0));
        vm.expectRevert(VoucherOnce.BadSignature.selector);
        z.redeem(a, 100, 7, 2_000, new bytes(65));
    }

    function test_Cancel_BlocksUnused() public {
        vm.expectRevert(VoucherOnce.NotIssuer.selector);
        vm.prank(a);
        v.cancel(7);
        vm.prank(vm.addr(KEY));
        v.cancel(7);
        vm.expectRevert(VoucherOnce.AlreadyUsed.selector);
        v.redeem(a, 100, 7, 2_000, _ok(7));
    }
}
