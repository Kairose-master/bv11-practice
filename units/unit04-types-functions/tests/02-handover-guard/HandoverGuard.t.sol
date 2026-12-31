// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/HandoverGuard.sol";

contract HandoverGuardTest is UnitTest {
    HandoverGuard internal g;
    address internal next = who("next");
    address internal duty = who("duty");
    address internal other = who("other");

    function setUp() public {
        g = new HandoverGuard();
    }

    function test_Propose_DoesNotMoveOwnership() public {
        g.propose(next);
        assertEq(g.owner(), address(this), unicode"아직 그대로");
        assertEq(g.pendingOwner(), next, unicode"후보");
    }

    function test_Accept_MovesAndClears() public {
        g.propose(next);
        vm.prank(next);
        g.accept();
        assertEq(g.owner(), next, unicode"새 소유자");
        assertEq(g.pendingOwner(), address(0), unicode"후보는 비운다");
        vm.expectRevert(HandoverGuard.NotPending.selector);
        vm.prank(next);
        g.accept();
    }

    function test_Accept_OnlyLatestCandidate() public {
        g.propose(other);
        g.propose(next);
        vm.expectRevert(HandoverGuard.NotPending.selector);
        vm.prank(other);
        g.accept();
    }

    function test_Cancel_RemovesCandidate() public {
        g.propose(next);
        g.cancel();
        vm.expectRevert(HandoverGuard.NotPending.selector);
        vm.prank(next);
        g.accept();
    }

    function test_Propose_RejectsZero() public {
        vm.expectRevert(HandoverGuard.ZeroAddress.selector);
        g.propose(address(0));
    }

    function test_AdminFunctions_OnlyOwner() public {
        vmx.startPrank(other);
        vm.expectRevert(HandoverGuard.NotOwner.selector);
        g.propose(other);
        vm.expectRevert(HandoverGuard.NotOwner.selector);
        g.cancel();
        vm.expectRevert(HandoverGuard.NotOwner.selector);
        g.setGuardian(other);
        vm.expectRevert(HandoverGuard.NotOwner.selector);
        g.unpause();
        vm.expectRevert(HandoverGuard.NotAllowed.selector);
        g.pause();
        vmx.stopPrank();
    }

    function test_Guardian_PausesButCannotReopen() public {
        g.setGuardian(duty);
        vm.prank(duty);
        g.pause();
        assertTrue(g.paused(), unicode"당번이 멈춘다");
        vm.expectRevert(HandoverGuard.NotOwner.selector);
        vm.prank(duty);
        g.unpause();
        g.unpause();
        assertFalse(g.paused(), unicode"소유자가 연다");
    }

    function test_Work_OnlyWhileOpen() public {
        vm.prank(other);
        g.work();
        g.pause();
        vm.expectRevert(HandoverGuard.Paused.selector);
        g.work();
        g.unpause();
        g.work();
        assertEq(g.workCount(), 2, unicode"열려 있을 때만 센다");
    }

    function test_Handover_WorksWhilePaused() public {
        g.pause();
        g.propose(next);
        vm.prank(next);
        g.accept();
        assertEq(g.owner(), next, unicode"멈춘 동안에도 넘길 수 있다");
    }
}
