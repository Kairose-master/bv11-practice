// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/CheckpointVote.sol";

contract CheckpointVoteTest is UnitTest {
    event Slashed(address indexed validator, uint256 stake);

    CheckpointVote internal c;
    address internal a = who("va"); // 지분 40
    address internal b = who("vb"); // 지분 30
    address internal d = who("vd"); // 지분 20

    function setUp() public {
        address[] memory v = new address[](3);
        uint256[] memory s = new uint256[](3);
        (v[0], v[1], v[2]) = (a, b, d);
        (s[0], s[1], s[2]) = (40, 30, 20);
        c = new CheckpointVote(v, s);
    }

    function _vote(address by, uint64 source, uint64 target, bytes32 root) internal {
        vm.prank(by);
        c.vote(source, target, root);
    }

    function test_LinkId_BindsAllThree() public view {
        assertEq(c.linkId(1, 2, "r"), keccak256(abi.encode(uint64(1), uint64(2), bytes32("r"))), unicode"공식");
    }

    function test_Vote_JustifiesAtExactlyTwoThirds() public {
        _vote(a, 0, 1, "r1");
        assertFalse(c.isJustified(1), unicode"40 은 모자란다");
        _vote(d, 0, 1, "r1");
        assertTrue(c.isJustified(1), unicode"60 이면 정당화");
        assertEq(c.rootOf(1), "r1", unicode"정당화된 블록");
    }

    function test_Vote_CountsStakeNotHeads() public {
        _vote(b, 0, 1, "r1");
        _vote(d, 0, 1, "r1");
        assertEq(c.tally(c.linkId(0, 1, "r1")), 50, unicode"지분 합");
        assertFalse(c.isJustified(1), unicode"셋 가운데 둘이지만 지분은 50");
    }

    function test_Vote_DifferentRootsDoNotAddUp() public {
        _vote(a, 0, 1, "r1");
        _vote(b, 0, 1, "r2");
        assertFalse(c.isJustified(1), unicode"갈린 표는 합치지 않는다");
    }

    function test_Finalize_NeedsConsecutiveLink() public {
        _vote(a, 0, 1, "r1");
        _vote(b, 0, 1, "r1");
        assertEq(c.lastFinalized(), 0, unicode"1 은 아직 확정 전");
        _vote(a, 1, 2, "r2");
        _vote(b, 1, 2, "r2");
        assertEq(c.lastFinalized(), 1, unicode"이어진 연결이 정당화되면 앞이 확정");
        _vote(a, 2, 5, "r5");
        _vote(b, 2, 5, "r5");
        assertTrue(c.isJustified(5), unicode"건너뛴 연결도 정당화는 된다");
        assertEq(c.lastFinalized(), 1, unicode"건너뛰면 확정하지 않는다");
    }

    function test_Vote_SourceMustBeJustified() public {
        vm.expectRevert(CheckpointVote.SourceNotJustified.selector);
        _vote(a, 1, 2, "r2");
        vm.expectRevert(CheckpointVote.BadLink.selector);
        _vote(a, 0, 0, "r0");
    }

    function test_Vote_SameVoteTwiceIsRejected() public {
        _vote(a, 0, 1, "r1");
        vm.expectRevert(CheckpointVote.AlreadyVoted.selector);
        _vote(a, 0, 1, "r1");
        assertEq(c.stakeOf(a), 40, unicode"같은 표를 다시 낸 것은 벌하지 않는다");
    }

    function test_Vote_DoubleVoteIsSlashed() public {
        _vote(a, 0, 1, "r1");
        vm.expectEmit(true, false, false, true, address(c));
        emit Slashed(a, 40);
        _vote(a, 0, 1, "r2");
        assertEq(c.stakeOf(a), 0, unicode"지분을 잃는다");
        assertEq(c.tally(c.linkId(0, 1, "r2")), 0, unicode"두 번째 표는 세지 않는다");
        vm.expectRevert(CheckpointVote.NoStake.selector);
        _vote(a, 0, 2, "r3");
    }

    function test_Vote_OutsiderHasNoStake() public {
        vm.expectRevert(CheckpointVote.NoStake.selector);
        _vote(who("x"), 0, 1, "r1");
    }
}
