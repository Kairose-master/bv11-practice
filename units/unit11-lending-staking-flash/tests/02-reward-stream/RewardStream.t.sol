// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/RewardStream.sol";

contract RewardStreamTest is UnitTest {
    RewardStream internal r;
    address internal a = who("a");
    address internal b = who("b");

    // 초당 10, 100초
    function setUp() public {
        vmx.warp(1_000);
        r = new RewardStream();
    }

    function _start() internal {
        r.fund(10, 100);
    }

    function _at(uint256 t) internal {
        vmx.warp(1_000 + t);
    }

    function _stake(address x, uint256 n) internal {
        vm.prank(x);
        r.stake(n);
    }

    function _claim(address x) internal returns (uint256) {
        vm.prank(x);
        return r.claim();
    }

    function test_Single_GetsEverything() public {
        _start();
        _stake(a, 7);
        _at(20);
        // 200 x 1e18 / 7 을 내림하므로 1 이 모자랄 수 있다
        assertTrue(r.earned(a) == 199 || r.earned(a) == 200, unicode"혼자면 거의 전부");
    }

    function test_TwoPeople_ShareByTimeAndAmount() public {
        _start();
        _stake(a, 100);
        _at(10);
        _stake(b, 300);
        assertEq(r.earned(b), 0, unicode"늦게 온 사람은 과거를 받지 않는다");
        _at(20);
        assertEq(r.earned(a), 125, "100 + 25");
        assertEq(r.earned(b), 75, "75");
        assertEq(r.perShareNow(), 1.25e18, unicode"한 조각당");
    }

    function test_Claim_PaysOnce() public {
        _start();
        _stake(a, 100);
        _at(10);
        assertEq(_claim(a), 100, unicode"쌓인 만큼");
        assertEq(_claim(a), 0, unicode"바로 다시 받으면 0");
        assertEq(r.paidOut(a), 100, unicode"받은 기록");
        _at(15);
        assertEq(_claim(a), 50, unicode"새로 쌓인 만큼");
    }

    function test_AddingStake_DoesNotRewritePast() public {
        _start();
        _stake(a, 100);
        _stake(b, 100);
        _at(10);
        _stake(a, 800);
        assertEq(r.earned(a), 50, unicode"더 넣기 전의 몫");
        _at(20);
        assertEq(r.earned(a), 140, "50 + 90");
        assertEq(r.earned(b), 60, "50 + 10");
    }

    function test_Unstake_KeepsRewards() public {
        _start();
        _stake(a, 100);
        _at(10);
        vm.expectRevert(RewardStream.TooMuch.selector);
        vm.prank(a);
        r.unstake(101);
        vm.prank(a);
        r.unstake(100);
        _at(50);
        assertEq(r.earned(a), 100, unicode"뺀 뒤에는 늘지 않고, 쌓인 것은 남는다");
        assertEq(_claim(a), 100, unicode"받을 수 있다");
    }

    function test_Stops_AtEndTime() public {
        _start();
        _stake(a, 100);
        _at(500);
        assertEq(r.earned(a), 1_000, unicode"준비한 만큼만");
        _stake(b, 100);
        _at(600);
        assertEq(r.earned(b), 0, unicode"끝난 뒤에는 없다");
    }

    function test_EmptyTime_GoesToNobody() public {
        _start();
        _at(40);
        _stake(a, 100);
        _at(50);
        assertEq(r.earned(a), 100, unicode"비어 있던 40초의 보상은 받지 않는다");
    }

    function test_SecondPeriod_AddsUp() public {
        _start();
        vm.expectRevert(RewardStream.StillRunning.selector);
        r.fund(1, 1);
        _stake(a, 100);
        _at(150);
        r.fund(20, 100);
        _at(160);
        assertEq(r.earned(a), 1_200, unicode"첫 기간 1,000 + 200");
    }

    function test_Stake_RejectsZero() public {
        vm.expectRevert(RewardStream.ZeroAmount.selector);
        _stake(a, 0);
    }

    function testFuzz_NeverPaysMoreThanFunded(uint64 x, uint64 y, uint8 t1, uint8 t2) public {
        _start();
        _stake(a, uint256(x) + 1);
        _at(t1);
        _stake(b, uint256(y) + 1);
        _at(uint256(t1) + t2);
        assertTrue(_claim(a) + _claim(b) <= 1_000, unicode"준비한 보상 이하");
    }
}
