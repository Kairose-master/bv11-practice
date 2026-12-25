// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Cpamm} from "../src/Cpamm.sol";

contract CpammTest is MiniTest {
    event Swap(address indexed trader, bool zeroForOne, uint256 amountIn, uint256 amountOut);

    address internal constant LP = address(uint160(uint256(keccak256("bv11.week08.lp"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week08.bob"))));
    address internal constant CAROL = address(uint160(uint256(keccak256("bv11.week08.carol"))));

    // README 예시의 풀: 토큰 0 이 10,000 개, 토큰 1 이 20,000,000 개
    uint256 internal constant R0 = 10_000;
    uint256 internal constant R1 = 20_000_000;

    Cpamm internal amm;

    function setUp() public {
        amm = new Cpamm();
    }

    // ---------- 도우미 ----------

    function _pool(uint256 amount0, uint256 amount1) internal {
        amm.faucet(LP, amount0, amount1);
        vm.prank(LP);
        amm.addLiquidity(amount0, amount1);
    }

    function _swap(address who, bool zeroForOne, uint256 amountIn, uint256 minAmountOut) internal returns (uint256) {
        vm.prank(who);
        return amm.swap(zeroForOne, amountIn, minAmountOut);
    }

    function _checkTotals(uint256 total0, uint256 total1) internal view {
        assertEq(
            amm.reserve0() + amm.balance0(LP) + amm.balance0(BOB) + amm.balance0(CAROL),
            total0,
            unicode"토큰 0: 풀과 잔액의 합은 발행한 양 그대로"
        );
        assertEq(
            amm.reserve1() + amm.balance1(LP) + amm.balance1(BOB) + amm.balance1(CAROL),
            total1,
            unicode"토큰 1: 풀과 잔액의 합은 발행한 양 그대로"
        );
    }

    // ---------- getAmountOut ----------

    function test_GetAmountOut_Vectors() public view {
        assertEq(amm.getAmountOut(1_000, R0, R1), 1_813_221, unicode"README 예시 1");
        assertEq(amm.getAmountOut(1_000, 1_000, 1_000), 499, unicode"README 예시 2");
        assertEq(amm.getAmountOut(2_000_000, R1, R0), 906, unicode"README 예시 3 (반대 방향)");
    }

    function test_GetAmountOut_FeeTakenFromInput() public view {
        assertEq(amm.FEE_NUMERATOR(), 997, unicode"수수료 분자");
        assertEq(amm.FEE_DENOMINATOR(), 1000, unicode"수수료 분모");
        // 1,000 을 넣으면 수수료 없는 풀에 997 을 넣은 것과 같다.
        uint256 noFeeWith997 = (uint256(997) * R1) / (R0 + 997);
        assertEq(amm.getAmountOut(1_000, R0, R1), noFeeWith997, unicode"수수료는 넣는 양에서 먼저 뗀다");
    }

    function test_GetAmountOut_SmallInputKeepsPrecision() public view {
        // 1 × 997 / 1000 을 먼저 계산하면 0 이 된다. 곱셈을 모두 한 뒤에 한 번만 나눈다.
        assertEq(amm.getAmountOut(1, R0, R1), 1_993, unicode"넣는 양이 1 이어도 받는 양이 있다");
    }

    function test_GetAmountOut_PriceImpact() public view {
        uint256 one = amm.getAmountOut(1_000, R0, R1);
        uint256 two = amm.getAmountOut(2_000, R0, R1);
        assertTrue(two > one, unicode"더 넣으면 더 받는다");
        assertTrue(two < 2 * one, unicode"두 배를 넣어도 두 배를 받지는 못한다 (가격 영향)");
        assertTrue(amm.getAmountOut(1e30, R0, R1) < R1, unicode"아무리 많이 넣어도 풀을 다 비우지는 못한다");
    }

    function test_GetAmountOut_Reverts() public {
        vm.expectRevert(Cpamm.ZeroAmount.selector);
        amm.getAmountOut(0, R0, R1);
        vm.expectRevert(Cpamm.NoLiquidity.selector);
        amm.getAmountOut(1_000, 0, R1);
        vm.expectRevert(Cpamm.NoLiquidity.selector);
        amm.getAmountOut(1_000, R0, 0);
    }

    // ---------- addLiquidity ----------

    function test_AddLiquidity_MovesBalancesToReserves() public {
        amm.faucet(LP, 15_000, R1);
        vm.prank(LP);
        amm.addLiquidity(R0, R1);
        assertEq(amm.reserve0(), R0, unicode"풀의 토큰 0");
        assertEq(amm.reserve1(), R1, unicode"풀의 토큰 1");
        assertEq(amm.balance0(LP), 5_000, unicode"넣고 남은 토큰 0");
        assertEq(amm.balance1(LP), 0, unicode"넣고 남은 토큰 1");
    }

    function test_AddLiquidity_Reverts() public {
        amm.faucet(LP, 100, 100);
        vm.prank(LP);
        vm.expectRevert(Cpamm.ZeroAmount.selector);
        amm.addLiquidity(0, 100);
        vm.prank(LP);
        vm.expectRevert(Cpamm.ZeroAmount.selector);
        amm.addLiquidity(100, 0);
        vm.prank(LP);
        vm.expectRevert(abi.encodeWithSelector(Cpamm.InsufficientBalance.selector, 100, 101));
        amm.addLiquidity(101, 100);
        vm.prank(LP);
        vm.expectRevert(abi.encodeWithSelector(Cpamm.InsufficientBalance.selector, 100, 101));
        amm.addLiquidity(100, 101);
    }

    // ---------- swap ----------

    function test_Swap_ZeroForOne() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        uint256 out = _swap(BOB, true, 1_000, 0);
        assertEq(out, 1_813_221, unicode"받은 양");
        assertEq(amm.balance0(BOB), 0, unicode"넣은 토큰 0 이 빠진다");
        assertEq(amm.balance1(BOB), 1_813_221, unicode"토큰 1 을 받는다");
        assertEq(amm.reserve0(), 11_000, unicode"넣은 양 전부가 풀에 들어간다");
        assertEq(amm.reserve1(), 18_186_779, unicode"내준 만큼 풀에서 빠진다");
    }

    function test_Swap_OneForZero() public {
        _pool(R0, R1);
        amm.faucet(BOB, 0, 2_000_000);
        uint256 out = _swap(BOB, false, 2_000_000, 0);
        assertEq(out, 906, unicode"받은 양");
        assertEq(amm.balance1(BOB), 0, unicode"넣은 토큰 1 이 빠진다");
        assertEq(amm.balance0(BOB), 906, unicode"토큰 0 을 받는다");
        assertEq(amm.reserve0(), 9_094, unicode"내준 만큼 풀에서 빠진다");
        assertEq(amm.reserve1(), 22_000_000, unicode"넣은 양 전부가 풀에 들어간다");
    }

    function test_Swap_EmitsEvent() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        vm.expectEmit(true, true, true, true, address(amm));
        emit Swap(BOB, true, 1_000, 1_813_221);
        _swap(BOB, true, 1_000, 0);
    }

    function test_Swap_KGrowsByFee() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        _swap(BOB, true, 1_000, 0);
        // 10,000 × 20,000,000 = 200,000,000,000 이 11,000 × 18,186,779 = 200,054,569,000 이 된다.
        assertEq(amm.reserve0() * amm.reserve1(), 200_054_569_000, unicode"수수료만큼 k 가 커진다");
        assertTrue(amm.reserve0() * amm.reserve1() >= R0 * R1, unicode"k 는 줄지 않는다");
    }

    // ---------- 최소 수령량 ----------

    function test_Swap_MinEqualToOutSucceeds() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        uint256 out = _swap(BOB, true, 1_000, 1_813_221);
        assertEq(out, 1_813_221, unicode"받는 양이 최소 수령량과 같으면 체결된다");
        assertEq(amm.balance1(BOB), 1_813_221, unicode"토큰 1 을 받는다");
    }

    function test_Swap_RevertsBelowMin() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        vm.prank(BOB);
        vm.expectRevert(abi.encodeWithSelector(Cpamm.SlippageExceeded.selector, 1_813_221, 1_813_222));
        amm.swap(true, 1_000, 1_813_222);
        assertEq(amm.balance0(BOB), 1_000, unicode"거부되면 잔액은 그대로");
        assertEq(amm.reserve0(), R0, unicode"거부되면 풀도 그대로");
        assertEq(amm.reserve1(), R1, unicode"거부되면 풀도 그대로");
    }

    function test_Swap_SandwichedTradeReverts() public {
        _pool(R0, R1);
        amm.faucet(BOB, 1_000, 0);
        amm.faucet(CAROL, 1_000, 0);
        // BOB 은 풀이 (10,000, 20,000,000) 일 때 1,813,221 을 받을 것으로 보고 그 값을 최소 수령량으로 냈다.
        // CAROL 의 같은 방향 거래가 먼저 들어가면 가격이 움직여 BOB 의 거래는 거부된다.
        _swap(CAROL, true, 1_000, 0);
        vm.prank(BOB);
        vm.expectRevert(abi.encodeWithSelector(Cpamm.SlippageExceeded.selector, 1_511_396, 1_813_221));
        amm.swap(true, 1_000, 1_813_221);
        assertEq(amm.balance0(BOB), 1_000, unicode"거부된 거래는 잔액을 건드리지 않는다");
    }

    // ---------- 그 밖의 사전조건 ----------

    function test_Swap_RevertsOnInsufficientBalance() public {
        _pool(R0, R1);
        amm.faucet(BOB, 500, 0);
        vm.prank(BOB);
        vm.expectRevert(abi.encodeWithSelector(Cpamm.InsufficientBalance.selector, 500, 1_000));
        amm.swap(true, 1_000, 0);
    }

    function test_Swap_RevertsWithoutLiquidityOrAmount() public {
        amm.faucet(BOB, 1_000, 1_000);
        vm.prank(BOB);
        vm.expectRevert(Cpamm.NoLiquidity.selector);
        amm.swap(true, 1_000, 0);
        _pool(R0, R1);
        vm.prank(BOB);
        vm.expectRevert(Cpamm.ZeroAmount.selector);
        amm.swap(true, 0, 0);
    }

    // ---------- 여러 번 거래한 뒤 ----------

    function test_Conservation_AfterManySwaps() public {
        _pool(R0, R1);
        amm.faucet(BOB, 5_000, 3_000_000);
        amm.faucet(CAROL, 2_000, 1_000_000);
        _swap(BOB, true, 1_000, 0);
        _swap(CAROL, false, 500_000, 0);
        _swap(BOB, false, 40_000, 0);
        _swap(CAROL, true, 7, 0);
        _checkTotals(17_000, 24_000_000);
        assertTrue(amm.reserve0() * amm.reserve1() >= R0 * R1, unicode"k 는 줄지 않는다");
    }

    function testFuzz_Swap_KNeverDecreases(uint64 a, uint64 b, uint64 c, bool zeroForOne) public {
        uint256 r0 = 1e18 + (uint256(a) % 1e18);
        uint256 r1 = 1e18 + (uint256(b) % 1e18);
        uint256 amountIn = 10 + (uint256(c) % 1e18);
        _pool(r0, r1);
        if (zeroForOne) {
            amm.faucet(BOB, amountIn, 0);
        } else {
            amm.faucet(BOB, 0, amountIn);
        }
        uint256 out = _swap(BOB, zeroForOne, amountIn, 0);
        assertTrue(out > 0, unicode"받는 양이 있다");
        assertTrue(amm.reserve0() * amm.reserve1() >= r0 * r1, unicode"k 는 줄지 않는다");
        if (zeroForOne) {
            assertTrue(out < r1, unicode"풀을 다 비우지 못한다");
            _checkTotals(r0 + amountIn, r1);
        } else {
            assertTrue(out < r0, unicode"풀을 다 비우지 못한다");
            _checkTotals(r0, r1 + amountIn);
        }
    }
}
