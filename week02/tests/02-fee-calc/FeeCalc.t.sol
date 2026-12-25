// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {FeeCalc} from "../src/FeeCalc.sol";

contract FeeCalcTest is MiniTest {
    FeeCalc internal fc;

    uint256 internal constant GWEI = 1e9;

    function setUp() public {
        fc = new FeeCalc();
    }

    // ---------- priorityFeePerGas / effectiveGasPrice ----------

    function test_Effective_TipFitsUnderMaxFee() public view {
        // baseFee 20, maxFee 30, 팁 상한 2 (gwei). 20 + 2 = 22 가 30 안에 들어간다.
        assertEq(fc.priorityFeePerGas(20 * GWEI, 30 * GWEI, 2 * GWEI), 2 * GWEI, unicode"팁이 상한 안에 들어가면 요청한 팁 그대로");
        assertEq(fc.effectiveGasPrice(20 * GWEI, 30 * GWEI, 2 * GWEI), 22 * GWEI, unicode"실효 가격 = baseFee + 팁");
    }

    function test_Effective_TipCappedByMaxFee() public view {
        // baseFee 가 29 로 올랐다. 29 + 2 = 31 은 maxFee 30 을 넘으므로 팁이 1 로 깎인다.
        assertEq(fc.priorityFeePerGas(29 * GWEI, 30 * GWEI, 2 * GWEI), 1 * GWEI, unicode"팁은 maxFee - baseFee 를 넘을 수 없다");
        assertEq(fc.effectiveGasPrice(29 * GWEI, 30 * GWEI, 2 * GWEI), 30 * GWEI, unicode"실효 가격은 maxFee 를 넘지 않는다");
    }

    function test_Effective_MaxFeeEqualsBaseFee() public view {
        assertEq(fc.priorityFeePerGas(30 * GWEI, 30 * GWEI, 2 * GWEI), 0, unicode"maxFee 와 baseFee 가 같으면 팁은 0");
        assertEq(fc.effectiveGasPrice(30 * GWEI, 30 * GWEI, 2 * GWEI), 30 * GWEI, unicode"이때 실효 가격은 baseFee");
    }

    function test_Effective_ZeroTip() public view {
        assertEq(fc.effectiveGasPrice(20 * GWEI, 30 * GWEI, 0), 20 * GWEI, unicode"팁 상한이 0 이면 baseFee 만 낸다");
    }

    function test_Effective_RevertsWhenMaxFeeBelowBaseFee() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCalc.MaxFeeBelowBaseFee.selector, 30 * GWEI, 31 * GWEI));
        fc.effectiveGasPrice(31 * GWEI, 30 * GWEI, 2 * GWEI);
    }

    function test_Priority_RevertsWhenMaxFeeBelowBaseFee() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCalc.MaxFeeBelowBaseFee.selector, 30 * GWEI, 31 * GWEI));
        fc.priorityFeePerGas(31 * GWEI, 30 * GWEI, 0);
    }

    function test_Effective_RevertsWhenPriorityAboveMaxFee() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCalc.PriorityAboveMaxFee.selector, 31 * GWEI, 30 * GWEI));
        fc.effectiveGasPrice(10 * GWEI, 30 * GWEI, 31 * GWEI);
    }

    function test_Effective_NoOverflowNearMax() public view {
        // baseFee + 팁 상한을 먼저 더하면 넘친다. 상한을 먼저 깎으면 넘치지 않는다.
        uint256 m = type(uint256).max;
        assertEq(fc.effectiveGasPrice(1, m, m), m, unicode"baseFee + maxPriorityFee 가 넘쳐도 실효 가격은 maxFee");
        assertEq(fc.priorityFeePerGas(1, m, m), m - 1, unicode"팁은 maxFee - baseFee");
    }

    // ---------- txFee ----------

    function test_TxFee_SimpleTransferExample() public view {
        uint256 g = fc.TRANSFER_GAS();
        assertEq(g, 21_000, unicode"단순 전송 가스는 21,000");
        (uint256 total, uint256 burned, uint256 tip) = fc.txFee(g, g, 20 * GWEI, 30 * GWEI, 2 * GWEI);
        assertEq(burned, 420_000 * GWEI, unicode"소각분 = 21,000 × 20 gwei = 420,000 gwei");
        assertEq(tip, 42_000 * GWEI, unicode"팁 = 21,000 × 2 gwei = 42,000 gwei");
        assertEq(total, 462_000 * GWEI, unicode"합계 = 21,000 × 22 gwei = 462,000 gwei (0.000462 ETH)");
    }

    function test_TxFee_CappedTipSplit() public view {
        (uint256 total, uint256 burned, uint256 tip) = fc.txFee(21_000, 21_000, 29 * GWEI, 30 * GWEI, 2 * GWEI);
        assertEq(burned, 609_000 * GWEI, unicode"소각분은 baseFee 로만 계산한다");
        assertEq(tip, 21_000 * GWEI, unicode"팁은 깎인 1 gwei 로 계산한다");
        assertEq(total, 630_000 * GWEI, unicode"합계 = 21,000 × maxFee");
    }

    function test_TxFee_UnusedGasNotCharged() public view {
        // 한도를 50,000 으로 잡았지만 21,000 만 썼다.
        (uint256 total,,) = fc.txFee(21_000, 50_000, 20 * GWEI, 30 * GWEI, 2 * GWEI);
        assertEq(total, 462_000 * GWEI, unicode"수수료는 가스 한도가 아니라 실제 사용량으로 계산한다");
        uint256 reserved = fc.maxCharge(50_000, 30 * GWEI);
        assertEq(reserved, 1_500_000 * GWEI, unicode"미리 감당해야 하는 최대 금액 = 한도 × maxFee");
        assertEq(reserved - total, 1_038_000 * GWEI, unicode"쓰지 않은 몫은 계정에 남는다");
    }

    function test_TxFee_GasUsedEqualsLimit() public view {
        (uint256 total,,) = fc.txFee(50_000, 50_000, 20 * GWEI, 30 * GWEI, 2 * GWEI);
        assertEq(total, 1_100_000 * GWEI, unicode"사용량이 한도와 같아도 된다");
    }

    function test_TxFee_RevertsWhenGasUsedOverLimit() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCalc.GasUsedOverLimit.selector, 21_001, 21_000));
        fc.txFee(21_001, 21_000, 20 * GWEI, 30 * GWEI, 2 * GWEI);
    }

    function test_TxFee_RevertsWhenMaxFeeBelowBaseFee() public {
        vm.expectRevert(abi.encodeWithSelector(FeeCalc.MaxFeeBelowBaseFee.selector, 30 * GWEI, 31 * GWEI));
        fc.txFee(21_000, 21_000, 31 * GWEI, 30 * GWEI, 2 * GWEI);
    }

    function testFuzz_TxFee_Identities(uint32 gasUsed, uint64 baseFee, uint64 maxFee, uint64 maxPriorityFee) public view {
        if (maxFee < baseFee || maxPriorityFee > maxFee) return;
        uint256 eff = fc.effectiveGasPrice(baseFee, maxFee, maxPriorityFee);
        (uint256 total, uint256 burned, uint256 tip) = fc.txFee(gasUsed, gasUsed, baseFee, maxFee, maxPriorityFee);
        assertEq(total, burned + tip, unicode"합계 = 소각분 + 팁");
        assertEq(total, uint256(gasUsed) * eff, unicode"합계 = 사용 가스 × 실효 가격");
        assertEq(burned, uint256(gasUsed) * baseFee, unicode"소각분 = 사용 가스 × baseFee");
        assertTrue(eff <= maxFee, unicode"실효 가격은 maxFee 이하");
        assertTrue(eff - baseFee <= maxPriorityFee, unicode"팁은 요청한 상한 이하");
    }
}
