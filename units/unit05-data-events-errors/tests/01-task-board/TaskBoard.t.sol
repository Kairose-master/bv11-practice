// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/TaskBoard.sol";

contract TaskBoardTest is UnitTest {
    event Created(uint256 indexed id, address indexed creator, string title);
    event Moved(uint256 indexed id, address indexed by, TaskBoard.Status status);

    TaskBoard internal b;
    address internal lead = who("lead");
    address internal dev = who("dev");
    address internal other = who("other");

    function setUp() public {
        b = new TaskBoard();
    }

    function _create() internal returns (uint256) {
        vm.prank(lead);
        return b.create(unicode"문서 쓰기");
    }

    function _status(uint256 id) internal view returns (uint256) {
        (,, TaskBoard.Status s,) = b.tasks(id);
        return uint256(s);
    }

    function _worker(uint256 id) internal view returns (address w) {
        (, w,,) = b.tasks(id);
    }

    function test_Create_NumbersFromOne() public {
        assertEq(_create(), 1, unicode"첫 번호는 1");
        assertEq(_create(), 2, unicode"다음은 2");
        (address c,,, string memory title) = b.tasks(1);
        assertEq(c, lead, unicode"만든 사람");
        assertEq(title, unicode"문서 쓰기", unicode"제목");
        assertEq(_status(3), 0, unicode"없는 번호는 None");
    }

    function test_Create_EmitsAndRejectsEmpty() public {
        vm.expectEmit(true, true, false, true, address(b));
        emit Created(1, lead, unicode"문서 쓰기");
        _create();
        vm.expectRevert(TaskBoard.EmptyTitle.selector);
        b.create("");
    }

    function test_Take_ThenFinish() public {
        _create();
        vm.prank(dev);
        b.take(1);
        assertEq(_worker(1), dev, unicode"담당자");
        vm.expectEmit(true, true, false, true, address(b));
        emit Moved(1, dev, TaskBoard.Status.Done);
        vm.prank(dev);
        b.finish(1);
        assertEq(_status(1), 3, "Done");
        assertEq(b.doneCount(dev), 1, unicode"끝낸 수");
    }

    function test_Take_OnlyOpen() public {
        _create();
        vm.prank(dev);
        b.take(1);
        vm.expectRevert(abi.encodeWithSelector(TaskBoard.WrongStatus.selector, TaskBoard.Status.Taken));
        vm.prank(other);
        b.take(1);
        assertEq(_worker(1), dev, unicode"담당자는 그대로");
    }

    function test_Drop_ReopensAndClearsWorker() public {
        _create();
        vm.prank(dev);
        b.take(1);
        vm.expectEmit(true, true, false, true, address(b));
        emit Moved(1, dev, TaskBoard.Status.Open);
        vm.prank(dev);
        b.drop(1);
        assertEq(_worker(1), address(0), unicode"담당자를 비운다");
        vm.prank(other);
        b.take(1);
        assertEq(_worker(1), other, unicode"다시 맡을 수 있다");
    }

    function test_FinishAndDrop_OnlyWorker() public {
        _create();
        vm.prank(dev);
        b.take(1);
        vm.expectRevert(TaskBoard.NotYourTask.selector);
        vm.prank(lead);
        b.finish(1);
        vm.expectRevert(TaskBoard.NotYourTask.selector);
        vm.prank(other);
        b.drop(1);
    }

    function test_Cancel_OnlyCreatorWhileOpen() public {
        _create();
        vm.expectRevert(TaskBoard.NotYourTask.selector);
        vm.prank(dev);
        b.cancel(1);
        vm.prank(lead);
        b.cancel(1);
        assertEq(_status(1), 4, "Canceled");
        vm.expectRevert(abi.encodeWithSelector(TaskBoard.WrongStatus.selector, TaskBoard.Status.Canceled));
        vm.prank(dev);
        b.take(1);
    }

    function test_Cancel_NotAfterTaken() public {
        _create();
        vm.prank(dev);
        b.take(1);
        vm.expectRevert(abi.encodeWithSelector(TaskBoard.WrongStatus.selector, TaskBoard.Status.Taken));
        vm.prank(lead);
        b.cancel(1);
    }

    function test_MissingTask() public {
        vm.expectRevert(TaskBoard.NoSuchTask.selector);
        b.take(0);
        vm.expectRevert(TaskBoard.NoSuchTask.selector);
        b.finish(7);
    }
}
