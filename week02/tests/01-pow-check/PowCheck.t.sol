// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {PowCheck} from "../src/PowCheck.sol";

contract PowCheckTest is MiniTest {
    PowCheck internal pow;

    bytes32 internal constant PREV = keccak256("block 41");
    bytes32 internal constant ROOT = keccak256("txs of block 42");

    function setUp() public {
        pow = new PowCheck();
    }

    function _spec(bytes32 prevHash, bytes32 dataRoot, uint64 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encode(prevHash, dataRoot, nonce));
    }

    /// 작업량이 정확히 k 가 되는 목표값. 2의 거듭제곱이 아닌 k 에서는 floor((2^256 - 1) / k) 의 작업량이 k 다.
    function _targetForWork(uint256 k) internal pure returns (uint256) {
        return type(uint256).max / k;
    }

    function _repeat(uint256 target, uint256 n) internal pure returns (uint256[] memory a) {
        a = new uint256[](n);
        for (uint256 i = 0; i < n; i++) {
            a[i] = target;
        }
    }

    // ---------- blockHash ----------

    function test_BlockHash_MatchesSpec() public view {
        assertEq(
            pow.blockHash(PREV, ROOT, 0),
            _spec(PREV, ROOT, 0),
            unicode"blockHash 가 keccak256(abi.encode(prevHash, dataRoot, nonce)) 와 다르다"
        );
        assertEq(pow.blockHash(PREV, ROOT, 7), _spec(PREV, ROOT, 7), unicode"nonce 가 0 이 아닐 때도 공식과 같아야 한다");
    }

    function test_BlockHash_NonceChangesHash() public view {
        assertNotEq(pow.blockHash(PREV, ROOT, 1), pow.blockHash(PREV, ROOT, 2), unicode"nonce 만 바꿔도 해시가 달라져야 한다");
    }

    // ---------- meetsTarget ----------

    function test_MeetsTarget_BelowTarget() public view {
        assertTrue(pow.meetsTarget(bytes32(uint256(99)), 100), unicode"목표값보다 작은 해시는 통과");
        assertTrue(pow.meetsTarget(bytes32(0), 100), unicode"해시 0 은 0 보다 큰 목표값에서 통과");
    }

    function test_MeetsTarget_EqualIsInvalid() public view {
        assertFalse(pow.meetsTarget(bytes32(uint256(100)), 100), unicode"해시가 목표값과 같으면 실패(명세: 목표값보다 작아야 한다)");
        uint256 t = _targetForWork(10);
        assertFalse(pow.meetsTarget(bytes32(t), t), unicode"큰 목표값에서도 같으면 실패");
        assertTrue(pow.meetsTarget(bytes32(t - 1), t), unicode"목표값보다 1 작으면 통과");
    }

    function test_MeetsTarget_AboveIsInvalid() public view {
        assertFalse(pow.meetsTarget(bytes32(uint256(101)), 100), unicode"목표값보다 1 큰 해시는 실패");
        assertFalse(pow.meetsTarget(bytes32(type(uint256).max), 100), unicode"가장 큰 해시는 실패");
    }

    function test_MeetsTarget_ComparesAsNumber() public view {
        // 맨 앞 바이트가 0x01 이면 아주 큰 수다. 끝자리 몇 바이트만 보고 비교하면 틀린다.
        bytes32 big = bytes32(uint256(1) << 248);
        assertFalse(pow.meetsTarget(big, type(uint64).max), unicode"해시는 256비트 정수로 읽어 비교한다");
        assertTrue(pow.meetsTarget(big, (uint256(1) << 248) + 1), unicode"목표값이 1 크면 통과");
    }

    function test_MeetsTarget_ZeroTargetRejectsAll() public view {
        assertFalse(pow.meetsTarget(bytes32(0), 0), unicode"목표값 0 보다 작은 해시는 없다. 해시 0 도 실패");
        assertTrue(pow.meetsTarget(bytes32(0), 1), unicode"목표값 1 에서는 해시 0 만 통과");
        assertFalse(pow.meetsTarget(bytes32(uint256(1)), 1), unicode"목표값 1 에서 해시 1 은 실패");
    }

    // ---------- findNonce ----------

    function test_FindNonce_ReturnsFirstValidNonce() public view {
        uint256 target = uint256(1) << 252; // 대략 16번에 한 번 통과
        (uint64 nonce, bytes32 hash) = pow.findNonce(PREV, ROOT, target, 500);
        assertEq(hash, _spec(PREV, ROOT, nonce), unicode"돌려준 해시는 그 nonce 의 헤더 해시");
        assertTrue(uint256(hash) < target, unicode"돌려준 해시는 목표값보다 작다");
        for (uint64 i = 0; i < nonce; i++) {
            assertTrue(
                uint256(_spec(PREV, ROOT, i)) >= target,
                unicode"더 작은 nonce 가운데 통과하는 것이 있으면 안 된다(0부터 차례로 찾는다)"
            );
        }
    }

    function test_FindNonce_LowerTargetIsHarder() public view {
        // 낮은 목표값을 통과한 해시는 높은 목표값도 통과한다. 그래서 첫 성공 nonce 는 같거나 더 뒤에 나온다.
        (uint64 easy,) = pow.findNonce(PREV, ROOT, uint256(1) << 254, 500);
        (uint64 hard,) = pow.findNonce(PREV, ROOT, uint256(1) << 250, 5000);
        assertTrue(hard >= easy, unicode"목표값이 낮을수록 더 많이 시도해야 한다");
    }

    function test_FindNonce_RevertsWhenNotFound() public {
        vm.expectRevert(abi.encodeWithSelector(PowCheck.NonceNotFound.selector, 5));
        pow.findNonce(PREV, ROOT, 1, 5);
    }

    // ---------- workOf ----------

    function test_WorkOf_Vectors() public view {
        assertEq(pow.workOf(uint256(1) << 255), 2, unicode"절반이 통과하면 작업량 2");
        assertEq(pow.workOf(uint256(1) << 128), uint256(1) << 128, unicode"목표값 2^128 이면 작업량 2^128");
        assertEq(pow.workOf(2), uint256(1) << 255, unicode"목표값 2 면 해시 0, 1 만 통과 → 2^255");
        assertEq(pow.workOf(type(uint256).max), 1, unicode"목표값이 최댓값이면 작업량 1 (내림)");
    }

    function test_WorkOf_BookNumbers() public view {
        // 책 장 6 의 예: 목표값을 낮추자 블록 하나의 평균 시도 횟수가 10 에서 50 으로 늘었다.
        assertEq(pow.workOf(_targetForWork(10)), 10, unicode"평균 10번 시도하는 목표값의 작업량은 10");
        assertEq(pow.workOf(_targetForWork(50)), 50, unicode"평균 50번 시도하는 목표값의 작업량은 50");
    }

    function test_WorkOf_RevertsOnZeroTarget() public {
        vm.expectRevert(abi.encodeWithSelector(PowCheck.TargetTooLow.selector, 0));
        pow.workOf(0);
    }

    function test_WorkOf_RevertsOnTargetOne() public {
        // 목표값 1 의 작업량은 2^256 이라 uint256 에 담을 수 없다.
        vm.expectRevert(abi.encodeWithSelector(PowCheck.TargetTooLow.selector, 1));
        pow.workOf(1);
    }

    function test_WorkOf_LowerTargetMoreWork() public view {
        assertTrue(pow.workOf(1000) > pow.workOf(2000), unicode"목표값이 낮을수록 작업량이 크다");
    }

    function testFuzz_WorkOf_PowersOfTwo(uint8 k) public view {
        if (k == 0) return; // 목표값 1 은 따로 확인한다
        uint256 target = uint256(1) << k;
        assertEq(pow.workOf(target), uint256(1) << (256 - uint256(k)), unicode"목표값 2^k 의 작업량은 2^(256-k)");
    }

    // ---------- chainWork / shouldSwitch ----------

    function test_ChainWork_SumsEachBlock() public view {
        uint256[] memory t = new uint256[](3);
        t[0] = _targetForWork(10);
        t[1] = _targetForWork(50);
        t[2] = type(uint256).max;
        assertEq(pow.chainWork(t), 61, unicode"누적 작업량은 블록별 작업량의 합");
    }

    function test_ChainWork_EmptyIsZero() public view {
        assertEq(pow.chainWork(new uint256[](0)), 0, unicode"블록이 없으면 누적 작업량 0");
    }

    function test_ChainWork_RevertsOnBadBlockTarget() public {
        uint256[] memory t = new uint256[](2);
        t[0] = 100;
        t[1] = 0;
        vm.expectRevert(abi.encodeWithSelector(PowCheck.TargetTooLow.selector, 0));
        pow.chainWork(t);
    }

    function test_ShouldSwitch_HeavierWithFewerBlocks() public view {
        // 책 장 6 의 예: 갑 갈래 5블록(블록당 10) = 50, 을 갈래 3블록(블록당 50) = 150.
        uint256[] memory gap = _repeat(_targetForWork(10), 5);
        uint256[] memory eul = _repeat(_targetForWork(50), 3);
        assertEq(pow.chainWork(gap), 50, unicode"갑 갈래 누적 작업량");
        assertEq(pow.chainWork(eul), 150, unicode"을 갈래 누적 작업량");
        assertTrue(pow.shouldSwitch(gap, eul), unicode"블록 수가 적어도 누적 작업량이 크면 갈아탄다");
    }

    function test_ShouldSwitch_LongerButLighterStays() public view {
        uint256[] memory current = _repeat(_targetForWork(50), 3);
        uint256[] memory longer = _repeat(_targetForWork(10), 5);
        assertFalse(pow.shouldSwitch(current, longer), unicode"블록 수가 많아도 누적 작업량이 작으면 그대로");
    }

    function test_ShouldSwitch_TieKeepsCurrent() public view {
        uint256[] memory current = _repeat(_targetForWork(10), 5);
        uint256[] memory candidate = new uint256[](1);
        candidate[0] = _targetForWork(50);
        assertEq(pow.chainWork(candidate), pow.chainWork(current), unicode"두 갈래의 작업량이 같게 만든 예");
        assertFalse(pow.shouldSwitch(current, candidate), unicode"작업량이 같으면 먼저 따르던 갈래를 유지한다");
    }

    function test_ShouldSwitch_SameTargetMoreBlocksWins() public view {
        uint256[] memory current = _repeat(_targetForWork(10), 3);
        uint256[] memory candidate = _repeat(_targetForWork(10), 4);
        assertTrue(pow.shouldSwitch(current, candidate), unicode"목표값이 모두 같으면 블록이 많은 쪽이 무겁다");
    }
}
