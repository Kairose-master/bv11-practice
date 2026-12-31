// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/StateStep.sol";

contract StateStepTest is UnitTest {
    address internal harin = who("harin");
    address internal doyun = who("doyun");
    address internal producer = who("producer");
    StateStep internal s;

    function setUp() public {
        s = new StateStep(producer);
        s.faucet(harin, 1_000_000);
    }

    function _tx() internal view returns (StateStep.Tx memory) {
        return StateStep.Tx(harin, doyun, 200_000, 0, 30_000, 10);
    }

    function _check(uint256 h, uint256 d, uint256 p, uint256 nonce) internal view {
        assertEq(s.balanceOf(harin), h, unicode"보낸 사람 잔액");
        assertEq(s.balanceOf(doyun), d, unicode"받는 사람 잔액");
        assertEq(s.balanceOf(producer), p, unicode"블록 생산자 잔액");
        assertEq(s.nonceOf(harin), nonce, unicode"논스");
    }

    function test_Required_UsesGasLimit() public view {
        assertEq(s.requiredBalance(_tx()), 500_000, "200,000 + 30,000 x 10");
    }

    function test_Apply_Success() public {
        assertTrue(s.apply_(_tx(), 21_000, false), unicode"성공");
        _check(590_000, 200_000, 210_000, 1);
    }

    function test_Apply_RevertStillCostsGasAndNonce() public {
        assertFalse(s.apply_(_tx(), 25_000, true), unicode"실패");
        _check(750_000, 0, 250_000, 1);
    }

    function test_Apply_OutOfGasTakesWholeLimit() public {
        assertFalse(s.apply_(_tx(), 30_001, false), unicode"가스 부족");
        _check(700_000, 0, 300_000, 1);
    }

    function test_Apply_ExactLimitSucceeds() public {
        assertTrue(s.apply_(_tx(), 30_000, false), unicode"한도와 같으면 성공");
        _check(500_000, 200_000, 300_000, 1);
    }

    function test_Apply_InvalidTxChangesNothing() public {
        StateStep.Tx memory t = _tx();
        t.nonce = 1;
        vm.expectRevert(StateStep.WrongNonce.selector);
        s.apply_(t, 21_000, false);
        t = _tx();
        t.gasLimit = 20_999;
        vm.expectRevert(StateStep.GasLimitTooLow.selector);
        s.apply_(t, 20_999, false);
        _check(1_000_000, 0, 0, 0);
    }

    function test_Apply_AffordChecksLimitNotUsage() public {
        StateStep.Tx memory t = _tx();
        t.value = 700_001; // 21,000 가스만 쓴다면 살 수 있는 금액이다
        vm.expectRevert(StateStep.CannotAfford.selector);
        s.apply_(t, 21_000, false);
        t.value = 700_000;
        assertTrue(s.apply_(t, 21_000, false), unicode"정확히 맞으면 된다");
    }

    function test_Apply_SameTxCannotRunTwice() public {
        s.apply_(_tx(), 25_000, true);
        vm.expectRevert(StateStep.WrongNonce.selector);
        s.apply_(_tx(), 25_000, true);
    }

    function test_Apply_SelfTransferConserves() public {
        StateStep.Tx memory t = _tx();
        t.to = harin;
        s.apply_(t, 21_000, false);
        _check(790_000, 0, 210_000, 1);
    }

    function testFuzz_Apply_ConservesTotal(uint256 value, uint256 gasNeeded, bool rev) public {
        StateStep.Tx memory t = _tx();
        t.value = value % 700_001;
        s.apply_(t, gasNeeded, rev);
        assertEq(s.balanceOf(harin) + s.balanceOf(doyun) + s.balanceOf(producer), 1_000_000, unicode"합은 그대로");
    }
}
