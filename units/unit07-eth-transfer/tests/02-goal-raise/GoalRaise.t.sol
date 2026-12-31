// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/GoalRaise.sol";

contract Rejoiner {
    GoalRaise internal r;
    uint256 public again;

    constructor(GoalRaise r_) payable {
        r = r_;
        r.pledge{value: msg.value}();
    }

    function go() external {
        r.refund();
    }

    receive() external payable {
        try r.refund() {
            again++;
        } catch {}
    }
}

contract GoalRaiseTest is UnitTest {
    GoalRaise internal r;
    address internal maker = who("maker");
    address internal a = who("a");
    address internal b = who("b");

    function setUp() public {
        vmx.warp(1_000);
        vm.prank(maker);
        r = new GoalRaise(100, 500); // 기한 1,500
        vm.deal(a, 1_000);
        vm.deal(b, 1_000);
    }

    function _pledge(address x, uint256 n) internal {
        vm.prank(x);
        r.pledge{value: n}();
    }

    function test_Pledge_AddsUp() public {
        _pledge(a, 30);
        _pledge(a, 20);
        assertEq(r.pledgeOf(a), 50, unicode"낸 돈");
        assertEq(r.raised(), 50, unicode"합");
        vm.expectRevert(GoalRaise.ZeroAmount.selector);
        _pledge(a, 0);
    }

    function test_Deadline_SplitsTheTwoWorlds() public {
        vmx.warp(1_499);
        _pledge(a, 10);
        vm.expectRevert(GoalRaise.NotEnded.selector);
        vm.prank(a);
        r.refund();
        vmx.warp(1_500);
        vm.expectRevert(GoalRaise.Ended.selector);
        _pledge(a, 10);
        vm.expectRevert(GoalRaise.Ended.selector);
        vm.prank(a);
        r.unpledge(1);
        vm.prank(a);
        r.refund();
        assertEq(a.balance, 1_000, unicode"정각부터 환불");
    }

    function test_Unpledge_ReturnsMoney() public {
        _pledge(a, 50);
        vm.prank(a);
        r.unpledge(20);
        assertEq(r.raised(), 30, unicode"합이 준다");
        assertEq(a.balance, 970, unicode"돌려받는다");
        vm.expectRevert(GoalRaise.TooMuch.selector);
        vm.prank(a);
        r.unpledge(31);
    }

    function test_Collect_WhenGoalExactlyMet() public {
        _pledge(a, 60);
        _pledge(b, 40);
        vm.expectRevert(GoalRaise.NotEnded.selector);
        vm.prank(maker);
        r.collect();
        vmx.warp(1_500);
        vm.prank(maker);
        r.collect();
        assertEq(maker.balance, 100, unicode"전부 받는다");
        vm.expectRevert(GoalRaise.AlreadyCollected.selector);
        vm.prank(maker);
        r.collect();
    }

    function test_Collect_OnlyCreatorAndOnlySuccess() public {
        _pledge(a, 99);
        vmx.warp(1_500);
        vm.expectRevert(GoalRaise.NotCreator.selector);
        r.collect();
        vm.expectRevert(GoalRaise.GoalNotMet.selector);
        vm.prank(maker);
        r.collect();
    }

    function test_Refund_EachPersonOnce() public {
        _pledge(a, 60);
        _pledge(b, 30);
        vmx.warp(1_500);
        vm.prank(a);
        r.refund();
        assertEq(a.balance, 1_000, unicode"낸 돈 전부");
        assertEq(r.raised(), 90, unicode"기록은 남는다");
        vm.expectRevert(GoalRaise.NothingToRefund.selector);
        vm.prank(a);
        r.refund();
        vm.prank(b);
        r.refund();
        assertEq(b.balance, 1_000, unicode"다른 사람도 받는다");
    }

    function test_Refund_NotAfterSuccess() public {
        _pledge(a, 100);
        vmx.warp(1_500);
        vm.expectRevert(GoalRaise.GoalMet.selector);
        vm.prank(a);
        r.refund();
    }

    function test_ForcedEther_DoesNotMeetGoal() public {
        _pledge(a, 60);
        vm.deal(address(r), 100); // 코드를 거치지 않고 들어온 40
        vmx.warp(1_500);
        vm.expectRevert(GoalRaise.GoalNotMet.selector);
        vm.prank(maker);
        r.collect();
        vm.prank(a);
        r.refund();
        assertEq(a.balance, 1_000, unicode"낸 사람은 환불받는다");
    }

    function test_Refund_ReentryPaysOnce() public {
        _pledge(a, 50);
        vm.deal(address(this), 20);
        Rejoiner j = new Rejoiner{value: 20}(r);
        vmx.warp(1_500);
        j.go();
        assertEq(address(j).balance, 20, unicode"한 번만");
        assertEq(j.again(), 0, unicode"다시 부르기는 실패");
    }
}
