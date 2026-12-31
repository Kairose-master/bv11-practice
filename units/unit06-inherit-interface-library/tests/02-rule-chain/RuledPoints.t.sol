// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/RuledPoints.sol";

contract RuledPointsTest is UnitTest {
    RuledPoints internal p;
    address internal a = who("a");
    address internal b = who("b");

    function setUp() public {
        p = new RuledPoints(100);
        p.faucet(a, 150);
    }

    function _move(address from, address to, uint256 n) internal {
        vm.prank(from);
        p.move(to, n);
    }

    function test_Move_ChangesBalances() public {
        _move(a, b, 100);
        assertEq(p.pointsOf(a), 50, unicode"준 사람");
        assertEq(p.pointsOf(b), 100, unicode"받은 사람");
        assertEq(p.lastMover(), a, unicode"마지막 사람");
    }

    function test_Trace_FollowsLinearOrder() public {
        _move(a, b, 1);
        assertEq(p.traceLength(), 4, unicode"네 단계가 한 번씩");
        assertEq(bytes32(p.trace(0)), "R", unicode"처음");
        assertEq(bytes32(p.trace(1)), "B", unicode"오른쪽 부모가 먼저");
        assertEq(bytes32(p.trace(2)), "C", unicode"그다음 왼쪽 부모");
        assertEq(bytes32(p.trace(3)), "P", unicode"공통 조상");
    }

    function test_Cap_StillRunsBehindBlock() public {
        vm.expectRevert(CapRule.OverMax.selector);
        _move(a, b, 101);
    }

    function test_Balance_StillRunsLast() public {
        vm.expectRevert(PointsBase.NotEnough.selector);
        _move(b, a, 1);
    }

    function test_Block_BothDirections() public {
        p.setBlocked(b, true);
        vm.expectRevert(abi.encodeWithSelector(BlockRule.Blocked.selector, b));
        _move(a, b, 1);
        vm.expectRevert(abi.encodeWithSelector(BlockRule.Blocked.selector, b));
        _move(b, a, 0);
    }

    function test_Block_IsCheckedBeforeCap() public {
        p.setBlocked(a, true);
        vm.expectRevert(abi.encodeWithSelector(BlockRule.Blocked.selector, a));
        _move(a, b, 101);
    }

    function test_Move_ToSelfKeepsBalance() public {
        _move(a, a, 60);
        assertEq(p.pointsOf(a), 150, unicode"그대로");
    }
}
