// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/ActionJournal.sol";

contract ActionJournalTest is UnitTest {
    ActionJournal internal j;
    address internal bot = who("bot");
    address internal rev = who("reviewer");

    function setUp() public {
        vmx.warp(1_000);
        j = new ActionJournal(bot, rev, 3);
    }

    function _append(bytes32 kind, bytes32 payload) internal returns (uint256) {
        vm.prank(bot);
        return j.append(kind, payload);
    }

    function _three() internal returns (ActionJournal.Entry[] memory e) {
        e = new ActionJournal.Entry[](3);
        for (uint256 i = 0; i < 3; i++) {
            vmx.warp(1_000 + i * 10);
            _append("swap", bytes32(i + 1));
            e[i] = ActionJournal.Entry("swap", bytes32(i + 1), 1_000 + i * 10);
        }
    }

    function _slice(ActionJournal.Entry[] memory e, uint256 a, uint256 n)
        internal
        pure
        returns (ActionJournal.Entry[] memory out)
    {
        out = new ActionJournal.Entry[](n);
        for (uint256 i = 0; i < n; i++) out[i] = e[a + i];
    }

    function _review(ActionJournal.Entry[] memory e, bool ok) internal {
        vm.prank(rev);
        j.review(e, ok);
    }

    function test_Append_ChainsByFormula() public {
        assertEq(_append("read", "a"), 1, unicode"첫 번호");
        vmx.warp(1_050);
        assertEq(_append("swap", "b"), 2, unicode"다음 번호");
        bytes32 h0 = keccak256(abi.encode(block.chainid, address(j)));
        bytes32 h1 = keccak256(abi.encode(h0, uint256(1), bytes32("read"), bytes32("a"), uint256(1_000)));
        bytes32 h2 = keccak256(abi.encode(h1, uint256(2), bytes32("swap"), bytes32("b"), uint256(1_050)));
        assertEq(j.hashAt(1), h1, unicode"첫 기록");
        assertEq(j.hashAt(2), h2, unicode"앞 기록과 이어진다");
    }

    function test_Append_Rules() public {
        vm.expectRevert(ActionJournal.NotAgent.selector);
        vm.prank(rev);
        j.append("x", "a");
        vm.expectRevert(ActionJournal.EmptyPayload.selector);
        _append("x", 0);
    }

    function test_Verify_WholeAndPart() public {
        ActionJournal.Entry[] memory e = _three();
        assertTrue(j.verify(1, e), unicode"전체");
        assertTrue(j.verify(2, _slice(e, 1, 2)), unicode"뒤의 둘");
        assertTrue(j.verify(2, _slice(e, 1, 1)), unicode"가운데 하나");
        assertFalse(j.verify(1, _slice(e, 1, 2)), unicode"자리가 다르다");
    }

    function test_Verify_DetectsTampering() public {
        ActionJournal.Entry[] memory e = _three();
        e[1].payloadHash = "other";
        assertFalse(j.verify(1, e), unicode"내용");
        e = _copyOriginal();
        e[0].at += 1;
        assertFalse(j.verify(1, e), unicode"시각");
        e = _copyOriginal();
        e[2].kind = "read";
        assertFalse(j.verify(1, e), unicode"종류");
        e = _copyOriginal();
        (e[0], e[1]) = (e[1], e[0]);
        assertFalse(j.verify(1, e), unicode"순서");
    }

    function _copyOriginal() internal pure returns (ActionJournal.Entry[] memory e) {
        e = new ActionJournal.Entry[](3);
        for (uint256 i = 0; i < 3; i++) {
            e[i] = ActionJournal.Entry("swap", bytes32(i + 1), 1_000 + i * 10);
        }
    }

    function test_Verify_Range() public {
        ActionJournal.Entry[] memory e = _three();
        vm.expectRevert(ActionJournal.BadRange.selector);
        j.verify(0, e);
        vm.expectRevert(ActionJournal.BadRange.selector);
        j.verify(2, e);
        vm.expectRevert(ActionJournal.BadRange.selector);
        j.verify(4, _slice(e, 0, 1));
        vm.expectRevert(ActionJournal.BadRange.selector);
        j.verify(1, _slice(e, 0, 0));
    }

    function test_Review_FromFirstUnreviewed() public {
        ActionJournal.Entry[] memory e = _three();
        vm.expectRevert(ActionJournal.Mismatch.selector);
        _review(_slice(e, 1, 2), true); // 첫 기록을 건너뛸 수 없다
        _review(_slice(e, 0, 1), true);
        assertEq(j.reviewed(), 1, unicode"나눠서 검토");
        _review(_slice(e, 1, 2), true);
        assertEq(j.reviewed(), 3, unicode"모두 검토");
    }

    function test_Review_NeedsRealEntries() public {
        ActionJournal.Entry[] memory e = _three();
        e[2].payloadHash = "pretty";
        vm.expectRevert(ActionJournal.Mismatch.selector);
        _review(e, true);
        vm.expectRevert(ActionJournal.NotReviewer.selector);
        vm.prank(bot);
        j.review(e, true);
    }

    function test_Backlog_StopsAgent() public {
        ActionJournal.Entry[] memory e = _three();
        vm.expectRevert(ActionJournal.ReviewOverdue.selector);
        _append("swap", "d");
        _review(_slice(e, 0, 1), true);
        assertEq(_append("swap", "d"), 4, unicode"검토한 만큼 더 적는다");
        vm.expectRevert(ActionJournal.ReviewOverdue.selector);
        _append("swap", "e");
    }

    function test_BadReview_Halts() public {
        ActionJournal.Entry[] memory e = _three();
        _review(e, false);
        vm.expectRevert(ActionJournal.JournalHalted.selector);
        _append("swap", "d");
        vm.expectRevert(ActionJournal.NotReviewer.selector);
        vm.prank(bot);
        j.resume();
        vm.prank(rev);
        j.resume();
        assertEq(_append("swap", "d"), 4, unicode"다시 이어진다");
    }

    function test_Review_OkDoesNotUnhalt() public {
        ActionJournal.Entry[] memory e = _three();
        _review(_slice(e, 0, 1), false);
        _review(_slice(e, 1, 2), true);
        assertTrue(j.halted(), unicode"resume 으로만 풀린다");
    }
}
