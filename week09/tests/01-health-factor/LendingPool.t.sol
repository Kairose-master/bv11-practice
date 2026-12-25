// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {LendingPool} from "../src/LendingPool.sol";

contract LendingPoolTest is MiniTest {
    event Liquidated(address indexed account, address indexed liquidator, uint256 repaid, uint256 seized);

    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week09.alice"))));
    address internal constant LIQ = address(uint160(uint256(keccak256("bv11.week09.liquidator"))));

    LendingPool internal pool;

    // README 예시: 담보 10 개, 가격 1,000. 청산 기준 80% 라서 8,000 까지 빌릴 수 있다.
    function setUp() public {
        pool = new LendingPool(1_000e18);
        pool.faucet(ALICE, 10e18, 0);
        pool.faucet(LIQ, 0, 100_000e18);
    }

    function _borrow(uint256 amount) internal {
        vm.prank(ALICE);
        pool.borrow(amount);
    }

    function _liquidate(uint256 amount) internal returns (uint256) {
        vm.prank(LIQ);
        return pool.liquidate(ALICE, amount);
    }

    // ---------- 건강도 ----------

    function test_HealthFactor_NoDebtIsMax() public view {
        assertEq(pool.healthFactor(ALICE), type(uint256).max, unicode"부채가 없으면 최댓값");
    }

    function test_HealthFactor_Vectors() public {
        _borrow(4_000e18);
        assertEq(pool.healthFactor(ALICE), 2e18, unicode"10,000 × 80% ÷ 4,000 = 2.0");
        pool.setPrice(450e18);
        assertEq(pool.healthFactor(ALICE), 0.9e18, unicode"4,500 × 80% ÷ 4,000 = 0.9");
    }

    function test_HealthFactor_RoundsDown() public {
        _borrow(4_500e18);
        pool.setPrice(500e18);
        // 회차 퀴즈의 비율: 10,000 × 80% ÷ 9,000 을 절반 크기로 만든 것
        assertEq(pool.healthFactor(ALICE), 888_888_888_888_888_888, unicode"0.888... 을 내림한다");
    }

    // ---------- 빌리기 ----------

    function test_Borrow_UpToExactlyOne() public {
        _borrow(8_000e18);
        assertEq(pool.healthFactor(ALICE), 1e18, unicode"HF 가 정확히 1.0 이어도 빌릴 수 있다");
        assertEq(pool.debtOf(ALICE), 8_000e18, unicode"부채가 는다");
        assertEq(pool.cashOf(ALICE), 8_000e18, unicode"빌린 토큰을 받는다");
    }

    function test_Borrow_RevertsBelowOne() public {
        _borrow(4_000e18);
        // 5,000 을 더 빌리면 9,000 이 되어 HF 가 0.888...
        vm.expectRevert(abi.encodeWithSelector(LendingPool.Unhealthy.selector, uint256(888_888_888_888_888_888)));
        vm.prank(ALICE);
        pool.borrow(5_000e18);
        assertEq(pool.debtOf(ALICE), 4_000e18, unicode"거부되면 부채는 그대로");
    }

    function test_Borrow_RevertsOnZero() public {
        vm.expectRevert(LendingPool.ZeroAmount.selector);
        vm.prank(ALICE);
        pool.borrow(0);
    }

    // ---------- 청산할 수 있는가 ----------

    function test_Liquidate_RevertsAtExactlyOne() public {
        _borrow(8_000e18);
        assertEq(pool.maxRepay(ALICE), 0, unicode"HF 가 1.0 이면 갚을 수 있는 한도는 0");
        vm.expectRevert(abi.encodeWithSelector(LendingPool.NotLiquidatable.selector, uint256(1e18)));
        vm.prank(LIQ);
        pool.liquidate(ALICE, 1e18);
    }

    function test_Liquidate_AllowedJustBelowOne() public {
        _borrow(8_000e18);
        // 가격이 가장 작은 단위 하나만 내려도 HF 가 1.0 아래로 간다.
        pool.setPrice(1_000e18 - 1);
        assertEq(pool.healthFactor(ALICE), 1e18 - 1, unicode"1.0 보다 1 작다");
        assertEq(pool.maxRepay(ALICE), 4_000e18, unicode"부채의 절반");
        _liquidate(1e18);
        assertEq(pool.debtOf(ALICE), 7_999e18, unicode"갚은 만큼 부채가 준다");
    }

    function test_Liquidate_RevertsWithoutDebt() public {
        vm.expectRevert(abi.encodeWithSelector(LendingPool.NotLiquidatable.selector, type(uint256).max));
        vm.prank(LIQ);
        pool.liquidate(ALICE, 1);
    }

    // ---------- 한도와 보너스 ----------

    function test_Liquidate_ExactLimitMovesEverything() public {
        _borrow(8_000e18);
        pool.setPrice(840e18);
        // 4,000 × 1.05 ÷ 840 = 5
        uint256 seized = _liquidate(4_000e18);
        assertEq(seized, 5e18, unicode"보너스 5% 를 얹은 담보");
        assertEq(pool.debtOf(ALICE), 4_000e18, unicode"부채는 절반이 남는다");
        assertEq(pool.collateralOf(ALICE), 5e18, unicode"담보는 넘긴 만큼 준다");
        assertEq(pool.seizedOf(LIQ), 5e18, unicode"청산자가 담보를 받는다");
        assertEq(pool.cashOf(LIQ), 96_000e18, unicode"청산자가 갚은 만큼 낸다");
        assertEq(pool.cashOf(ALICE), 8_000e18, unicode"빌린 사람이 가진 현금은 그대로");
    }

    function test_Liquidate_RevertsAboveLimit() public {
        _borrow(8_000e18);
        pool.setPrice(900e18);
        vm.expectRevert(
            abi.encodeWithSelector(LendingPool.RepayTooLarge.selector, uint256(4_000e18 + 1), uint256(4_000e18))
        );
        vm.prank(LIQ);
        pool.liquidate(ALICE, 4_000e18 + 1);
    }

    function test_Liquidate_RoundsCollateralDown() public {
        _borrow(8_000e18);
        pool.setPrice(900e18);
        // 100 × 1.05 ÷ 900 = 0.11666...
        assertEq(_liquidate(100e18), 116_666_666_666_666_666, unicode"받는 담보는 내림한다");
    }

    function test_Liquidate_EmitsEvent() public {
        _borrow(8_000e18);
        pool.setPrice(840e18);
        vm.expectEmit(true, true, false, true, address(pool));
        emit Liquidated(ALICE, LIQ, 1_600e18, 2e18);
        _liquidate(1_600e18);
    }

    // ---------- 그 밖의 거부 ----------

    function test_Liquidate_RevertsOnZeroRepay() public {
        _borrow(8_000e18);
        pool.setPrice(900e18);
        vm.expectRevert(LendingPool.ZeroAmount.selector);
        vm.prank(LIQ);
        pool.liquidate(ALICE, 0);
    }

    function test_Liquidate_RevertsWithoutCash() public {
        _borrow(8_000e18);
        pool.setPrice(900e18);
        vm.expectRevert(abi.encodeWithSelector(LendingPool.InsufficientCash.selector, uint256(0), uint256(1e18)));
        pool.liquidate(ALICE, 1e18);
    }

    function test_Liquidate_RevertsWhenCollateralShort() public {
        _borrow(8_000e18);
        pool.setPrice(400e18);
        // 4,000 × 1.05 ÷ 400 = 10.5 인데 담보는 10 개뿐이다.
        vm.expectRevert(
            abi.encodeWithSelector(LendingPool.InsufficientCollateral.selector, uint256(10e18), uint256(10.5e18))
        );
        vm.prank(LIQ);
        pool.liquidate(ALICE, 4_000e18);
    }

    function testFuzz_Liquidate_ConservesCollateral(uint96 repaySeed, uint64 priceSeed) public {
        _borrow(8_000e18);
        // 가격 850 ~ 1,000 미만: HF 는 1.0 아래이고 담보는 충분하다.
        uint256 p = 850e18 + (uint256(priceSeed) % 150e18);
        pool.setPrice(p);
        uint256 repay = 1 + (uint256(repaySeed) % pool.maxRepay(ALICE));
        uint256 before = pool.healthFactor(ALICE);
        uint256 seized = _liquidate(repay);
        assertEq(pool.collateralOf(ALICE) + pool.seizedOf(LIQ), 10e18, unicode"담보는 옮겨질 뿐 늘거나 줄지 않는다");
        assertTrue(seized * p <= repay * 1.05e18, unicode"받은 담보의 가치는 갚은 값의 105% 이하");
        assertTrue(pool.healthFactor(ALICE) >= before, unicode"이 가격 범위에서는 청산하면 HF 가 나빠지지 않는다");
    }
}
