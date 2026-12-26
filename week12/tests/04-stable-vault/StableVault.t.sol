// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {StableVault} from "../src/StableVault.sol";

contract StableVaultTest is MiniTest {
    address internal constant HAYUN = address(uint160(uint256(keccak256("bv11.week12.hayun"))));
    address internal constant LIQ = address(uint160(uint256(keccak256("bv11.week12.liquidator"))));

    StableVault internal v;

    // 담보 10 개, 가격 300 → 3,000 달러어치. 150% 라서 2,000 까지 찍을 수 있다.
    function setUp() public {
        v = new StableVault(300e18);
        v.faucet(HAYUN, 10e18);
        v.faucet(LIQ, 1_000e18);
    }

    function _mint(address who, uint256 amount) internal {
        vm.prank(who);
        v.mint(amount);
    }

    function _liquidate() internal returns (uint256) {
        vm.prank(LIQ);
        return v.liquidate(HAYUN);
    }

    function _checkSupply() internal view {
        assertEq(v.totalStable(), v.debtOf(HAYUN) + v.debtOf(LIQ), unicode"발행량 = 부채 합");
        assertEq(v.totalStable(), v.stableOf(HAYUN) + v.stableOf(LIQ), unicode"발행량 = 보유 합");
    }

    function test_Ratio_NoDebtIsMax() public view {
        assertEq(v.ratioBps(HAYUN), type(uint256).max, unicode"부채가 없으면 최댓값");
    }

    function test_Ratio_FollowsPriceAndRoundsDown() public {
        _mint(HAYUN, 1_000e18);
        assertEq(v.ratioBps(HAYUN), 30_000, unicode"3,000 ÷ 1,000 = 300%");
        v.setPrice(133_333333333333333333);
        assertEq(v.ratioBps(HAYUN), 13_333, unicode"내림한다");
    }

    function test_Mint_UpToExactMinimum() public {
        _mint(HAYUN, 2_000e18);
        assertEq(v.ratioBps(HAYUN), 15_000, unicode"정확히 150%");
        assertEq(v.stableOf(HAYUN), 2_000e18, unicode"찍은 만큼 받는다");
        _checkSupply();
    }

    function test_Mint_ChecksRatioAfterMinting() public {
        _mint(HAYUN, 1_500e18);
        vm.expectRevert(abi.encodeWithSelector(StableVault.BelowMinRatio.selector, uint256(12_000)));
        _mint(HAYUN, 1_000e18);
        assertEq(v.debtOf(HAYUN), 1_500e18, unicode"거부되면 부채는 그대로");
    }

    function test_Mint_RejectsZero() public {
        vm.expectRevert(StableVault.ZeroAmount.selector);
        _mint(HAYUN, 0);
    }

    function test_Burn_ReducesDebtAndSupply() public {
        _mint(HAYUN, 2_000e18);
        vm.prank(HAYUN);
        v.burn(500e18);
        assertEq(v.debtOf(HAYUN), 1_500e18, unicode"부채가 준다");
        assertEq(v.totalStable(), 1_500e18, unicode"갚은 코인은 없어진다");
        _checkSupply();
    }

    function test_Burn_Limits() public {
        _mint(HAYUN, 1_000e18);
        vm.expectRevert(abi.encodeWithSelector(StableVault.RepayTooLarge.selector, uint256(1_001e18), uint256(1_000e18)));
        vm.prank(HAYUN);
        v.burn(1_001e18);
        vm.prank(HAYUN);
        v.send(LIQ, 600e18);
        vm.expectRevert(abi.encodeWithSelector(StableVault.InsufficientStable.selector, uint256(400e18), uint256(401e18)));
        vm.prank(HAYUN);
        v.burn(401e18);
        vm.expectRevert(StableVault.ZeroAmount.selector);
        vm.prank(HAYUN);
        v.burn(0);
    }

    function test_Withdraw_KeepsMinimum() public {
        _mint(HAYUN, 1_000e18);
        // 1,500 달러어치 = 5 개까지만 뺄 수 있다
        vm.prank(HAYUN);
        v.withdraw(5e18);
        assertEq(v.collateralOf(HAYUN), 5e18, unicode"금고에 남은 담보");
        assertEq(v.walletOf(HAYUN), 5e18, unicode"되찾은 담보");
        vm.expectRevert(abi.encodeWithSelector(StableVault.BelowMinRatio.selector, uint256(12_000)));
        vm.prank(HAYUN);
        v.withdraw(1e18);
    }

    function test_Withdraw_AllWhenNoDebt() public {
        vm.expectRevert(abi.encodeWithSelector(StableVault.InsufficientCollateral.selector, uint256(10e18), uint256(11e18)));
        vm.prank(HAYUN);
        v.withdraw(11e18);
        vm.prank(HAYUN);
        v.withdraw(10e18);
        assertEq(v.walletOf(HAYUN), 10e18, unicode"부채가 없으면 전부 찾는다");
    }

    function test_Liquidate_NotAtExactMinimum() public {
        _mint(HAYUN, 2_000e18);
        _mint(LIQ, 5_000e18);
        vm.expectRevert(abi.encodeWithSelector(StableVault.NotLiquidatable.selector, uint256(15_000)));
        _liquidate();
    }

    function test_Liquidate_NotWithoutDebt() public {
        vm.expectRevert(abi.encodeWithSelector(StableVault.NotLiquidatable.selector, type(uint256).max));
        _liquidate();
    }

    function test_Liquidate_PaysDebtWithBonus() public {
        _mint(HAYUN, 2_000e18);
        _mint(LIQ, 5_000e18);
        v.setPrice(275e18); // 2,750 달러어치, 137.5%
        uint256 seized = _liquidate();
        // 2,000 × 1.1 ÷ 275 = 8
        assertEq(seized, 8e18, unicode"부채 가치에 10% 를 얹은 담보");
        assertEq(v.walletOf(LIQ), 8e18, unicode"청산자가 받는다");
        assertEq(v.collateralOf(HAYUN), 2e18, unicode"나머지 담보는 주인 몫");
        assertEq(v.debtOf(HAYUN), 0, unicode"부채가 정리된다");
        assertEq(v.stableOf(LIQ), 3_000e18, unicode"청산자가 대신 갚았다");
        assertEq(v.stableOf(HAYUN), 2_000e18, unicode"찍어 간 코인은 그대로 갖는다");
        _checkSupply();
    }

    function test_Liquidate_CapsAtCollateral() public {
        _mint(HAYUN, 2_000e18);
        _mint(LIQ, 5_000e18);
        v.setPrice(200e18); // 2,000 달러어치. 보너스까지는 모자란다
        assertEq(_liquidate(), 10e18, unicode"가진 담보까지만 가져간다");
        assertEq(v.collateralOf(HAYUN), 0, unicode"남은 담보 없음");
    }

    function test_Liquidate_NeedsStable() public {
        _mint(HAYUN, 2_000e18);
        _mint(LIQ, 1_999e18);
        v.setPrice(250e18);
        vm.expectRevert(abi.encodeWithSelector(StableVault.InsufficientStable.selector, uint256(1_999e18), uint256(2_000e18)));
        _liquidate();
        assertEq(v.debtOf(HAYUN), 2_000e18, unicode"실패하면 그대로다");
    }

    function test_Shortfall_WhenPriceFallsTooFast() public {
        _mint(HAYUN, 2_000e18);
        assertEq(v.shortfall(HAYUN), 0, unicode"150% 에서는 모자라지 않는다");
        v.setPrice(200e18);
        assertEq(v.shortfall(HAYUN), 0, unicode"담보와 부채가 같으면 0");
        v.setPrice(150e18);
        assertEq(v.shortfall(HAYUN), 500e18, unicode"담보 1,500, 부채 2,000");
    }

    function testFuzz_SupplyMatchesDebt(uint256 a, uint256 b) public {
        a = a % 2_000e18 + 1;
        b = b % a + 1;
        _mint(HAYUN, a);
        vm.prank(HAYUN);
        v.burn(b);
        _checkSupply();
        assertEq(v.debtOf(HAYUN), a - b, unicode"찍은 만큼에서 갚은 만큼 뺀다");
    }
}
