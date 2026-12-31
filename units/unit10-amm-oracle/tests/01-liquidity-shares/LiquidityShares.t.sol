// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/LiquidityShares.sol";

contract LiquiditySharesTest is UnitTest {
    LiquidityShares internal p;
    address internal a = who("a");
    address internal b = who("b");
    uint256 internal constant LATER = 2_000;

    function setUp() public {
        vmx.warp(1_000);
        p = new LiquidityShares();
        p.faucet(a, 1_000_000, 1_000_000);
        p.faucet(b, 1_000_000, 1_000_000);
    }

    function _add(address x, uint256 m0, uint256 m1) internal returns (uint256 u0, uint256 u1, uint256 s) {
        vm.prank(x);
        return p.add(m0, m1, 0, LATER);
    }

    function test_First_LocksMinimum() public {
        (uint256 u0, uint256 u1, uint256 s) = _add(a, 10_000, 40_000);
        assertEq(u0, 10_000, unicode"토큰 0");
        assertEq(u1, 40_000, unicode"토큰 1");
        assertEq(s, 19_000, "20,000 - 1,000");
        assertEq(p.totalShares(), 20_000, unicode"잠근 몫도 전체에 들어간다");
        assertEq(p.sharesOf(address(0)), 1_000, unicode"0 주소에 잠근다");
    }

    function test_First_TooSmall() public {
        vm.expectRevert(LiquidityShares.TooFewShares.selector);
        _add(a, 1_000, 1_000);
        vm.expectRevert(LiquidityShares.ZeroAmount.selector);
        _add(a, 0, 1_000);
    }

    function test_Add_UsesOnlyMatchingRatio() public {
        _add(a, 10_000, 40_000);
        (uint256 u0, uint256 u1, uint256 s) = _add(b, 1_000, 10_000);
        assertEq(u0, 1_000, unicode"토큰 0 은 전부");
        assertEq(u1, 4_000, unicode"토큰 1 은 비율만큼");
        assertEq(s, 2_000, unicode"몫");
        assertEq(p.balance1(b), 996_000, unicode"남는 토큰은 그대로");
        (u0, u1, s) = _add(b, 1_000, 2_000);
        assertEq(u0, 500, unicode"이번에는 토큰 0 이 남는다");
        assertEq(u1, 2_000, unicode"토큰 1 은 전부");
        assertEq(s, 1_000, unicode"몫");
    }

    function test_Add_MinSharesBoundary() public {
        _add(a, 10_000, 40_000);
        vm.expectRevert(LiquidityShares.TooFewShares.selector);
        vm.prank(b);
        p.add(1_000, 4_000, 2_001, LATER);
        vm.prank(b);
        (,, uint256 s) = p.add(1_000, 4_000, 2_000, LATER);
        assertEq(s, 2_000, unicode"같으면 된다");
    }

    function test_Deadline_IsInclusive() public {
        vmx.warp(LATER);
        _add(a, 10_000, 40_000);
        vmx.warp(LATER + 1);
        vm.expectRevert(LiquidityShares.Expired.selector);
        _add(a, 1_000, 4_000);
        vm.expectRevert(LiquidityShares.Expired.selector);
        vm.prank(a);
        p.remove(1, 0, 0, LATER);
    }

    function test_Remove_PaysShareOfBoth() public {
        _add(a, 10_000, 40_000);
        _add(b, 10_000, 40_000);
        vm.prank(b);
        (uint256 o0, uint256 o1) = p.remove(10_000, 5_000, 20_000, LATER);
        assertEq(o0, 5_000, unicode"토큰 0");
        assertEq(o1, 20_000, unicode"토큰 1");
        assertEq(p.totalShares(), 30_000, unicode"몫이 없어진다");
        vm.expectRevert(LiquidityShares.TooLittleOut.selector);
        vm.prank(b);
        p.remove(5_000, 2_500, 10_001, LATER);
        vm.expectRevert(LiquidityShares.TooLittleOut.selector);
        vm.prank(b);
        p.remove(5_000, 2_501, 10_000, LATER);
        vm.expectRevert(LiquidityShares.InsufficientBalance.selector);
        vm.prank(b);
        p.remove(10_001, 0, 0, LATER);
    }

    function test_Fees_BelongToShares() public {
        _add(a, 10_000, 40_000);
        vm.prank(b);
        p.swap0For1(10_000, 19_969);
        vm.prank(a);
        (uint256 o0, uint256 o1) = p.remove(19_000, 0, 0, LATER);
        assertEq(o0, 19_000, unicode"20,000 의 95%");
        assertEq(o1, 19_029, unicode"20,031 의 95%");
    }

    function test_Add_NeedsBalance() public {
        vm.expectRevert(LiquidityShares.InsufficientBalance.selector);
        _add(who("poor"), 10_000, 40_000);
    }

    function test_Impact() public view {
        assertEq(p.impactBps(1_000, 9_000), 1_000, "10%");
        assertEq(p.impactBps(10_000, 10_000), 5_000, "50%");
    }

    function testFuzz_AddRemove_NeverProfits(uint256 m0, uint256 m1) public {
        _add(a, 12_345, 67_891);
        m0 = 100 + m0 % 500_000;
        m1 = 100 + m1 % 500_000;
        (uint256 u0, uint256 u1, uint256 s) = _add(b, m0, m1);
        assertTrue(u0 <= m0 && u1 <= m1, unicode"최대치를 넘지 않는다");
        vm.prank(b);
        (uint256 o0, uint256 o1) = p.remove(s, 0, 0, LATER);
        assertTrue(o0 <= u0 && o1 <= u1, unicode"넣은 것보다 많이 나오지 않는다");
    }
}
