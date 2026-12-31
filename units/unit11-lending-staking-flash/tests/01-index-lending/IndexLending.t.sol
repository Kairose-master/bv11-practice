// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/IndexLending.sol";

contract IndexLendingTest is UnitTest {
    IndexLending internal p;
    address internal a = who("a");
    address internal b = who("b");
    address internal liq = who("liq");

    // 현금 1,000, 담보 가격 2
    function setUp() public {
        vmx.warp(1_000);
        p = new IndexLending(1_000e18, 2e18);
        p.faucet(a, 1_000e18);
        p.faucet(b, 1_000e18);
    }

    function _borrow(address x, uint256 n) internal {
        vm.prank(x);
        p.borrow(n);
    }

    function _year() internal {
        vmx.warp(block.timestamp + 365 days);
    }

    function test_Rate_FollowsKink() public {
        assertEq(p.rateBps(), 200, unicode"빌린 돈이 없으면 2%");
        _borrow(a, 400e18);
        assertEq(p.rateBps(), 600, unicode"40% 면 6%");
        _borrow(a, 400e18);
        assertEq(p.rateBps(), 1_000, unicode"80% 면 10%");
        _borrow(a, 100e18);
        assertEq(p.rateBps(), 5_500, unicode"90% 면 55%");
        _borrow(a, 100e18);
        assertEq(p.rateBps(), 10_000, unicode"100% 면 100%");
    }

    function test_Accrue_GrowsEveryonesDebt() public {
        _borrow(a, 500e18);
        _borrow(b, 300e18);
        _year();
        p.accrue();
        assertEq(p.index(), 1.1e18, "10%");
        assertEq(p.debtOf(a), 550e18, "a");
        assertEq(p.debtOf(b), 330e18, "b");
        p.accrue();
        assertEq(p.index(), 1.1e18, unicode"같은 시각에는 한 번만");
    }

    function test_Borrow_NewDebtStartsToday() public {
        _borrow(a, 500e18);
        _year(); // 50% 이용률이면 7%
        _borrow(b, 107e18);
        assertEq(p.index(), 1.07e18, unicode"빌려주기 전에 반영한다");
        assertEq(p.debtOf(b), 107e18, unicode"새로 빌린 사람은 과거의 이자를 내지 않는다");
        assertEq(p.scaledOf(b), 100e18, unicode"조정된 부채");
        assertEq(p.debtOf(a), 535e18, unicode"먼저 빌린 사람");
    }

    function test_Borrow_Limits() public {
        p.setPrice(1e18); // 담보 가치 1,000 → 750 까지
        _borrow(a, 750e18);
        vm.expectRevert(IndexLending.Unhealthy.selector);
        _borrow(a, 1);
        vm.expectRevert(IndexLending.NotEnoughCash.selector);
        _borrow(b, 250e18 + 1);
        assertEq(p.cash(), 250e18, unicode"실패하면 그대로");
    }

    function test_Repay_CapsAtDebtAndClears() public {
        _borrow(a, 800e18);
        _year();
        vmx.startPrank(a);
        assertEq(p.repay(88e18), 88e18, unicode"일부");
        assertEq(p.debtOf(a), 792e18, unicode"880 에서 88 을 뺀다");
        assertEq(p.repay(type(uint256).max), 792e18, unicode"부채만큼만 받는다");
        vmx.stopPrank();
        assertEq(p.debtOf(a), 0, unicode"부채 없음");
        assertEq(p.totalScaled(), 0, unicode"먼지가 남지 않는다");
        assertEq(p.cash(), 1_080e18, unicode"이자가 현금이 된다");
    }

    function test_Liquidate_ByInterestAlone() public {
        IndexLending q = new IndexLending(1_000e18, 1e18);
        q.faucet(a, 1_000e18);
        vm.prank(a);
        q.borrow(750e18);
        vm.expectRevert(IndexLending.Healthy.selector);
        q.liquidate(a, 1e18);
        _year(); // 이용률 75% → 9.5% → 821.25
        vm.prank(liq);
        assertEq(q.liquidate(a, 109.5e18), 114.975e18, unicode"5% 보너스");
        assertEq(q.debtOf(a), 711.75e18, unicode"부채가 준다");
        assertEq(q.collateralOf(a), 885.025e18, unicode"담보가 준다");
        assertEq(q.seizedOf(liq), 114.975e18, unicode"청산자가 받는다");
    }

    function test_Liquidate_BoundaryAndLimits() public {
        _borrow(a, 800e18);
        p.setPrice(1e18); // 800 = 1,000 의 80%
        vm.expectRevert(IndexLending.Healthy.selector);
        p.liquidate(a, 1e18);
        p.setPrice(0.8e18);
        vm.expectRevert(IndexLending.TooMuch.selector);
        p.liquidate(a, 800e18 + 1);
        vm.expectRevert(IndexLending.TooMuch.selector);
        p.liquidate(a, 800e18); // 1,050 개가 필요하지만 1,000 개뿐
        assertEq(p.liquidate(a, 400e18), 525e18, "400 x 1.05 / 0.8");
    }

    function test_Debt_RoundsUp() public {
        _borrow(a, 3);
        _borrow(b, 500e18);
        vmx.warp(block.timestamp + 1 days);
        p.accrue();
        assertEq(p.debtOf(a), 4, unicode"아주 작은 이자도 올림");
    }

    function testFuzz_TotalCoversEach(uint64 x, uint64 y, uint24 dt) public {
        _borrow(a, x);
        vmx.warp(block.timestamp + dt);
        _borrow(b, y);
        assertEq(p.totalScaled(), p.scaledOf(a) + p.scaledOf(b), unicode"조정된 부채의 합");
        assertTrue(p.debtOf(a) >= x, unicode"부채는 줄지 않는다");
        assertTrue(p.debtOf(b) >= y && p.debtOf(b) <= uint256(y) + 2, unicode"방금 빌린 만큼");
    }
}
