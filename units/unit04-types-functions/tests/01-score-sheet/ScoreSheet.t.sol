// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/ScoreSheet.sol";

contract ScoreSheetTest is UnitTest {
    ScoreSheet internal s = new ScoreSheet();
    address internal a = who("a");
    address internal b = who("b");
    address internal c = who("c");

    function _score(address x) internal view returns (uint256 v) {
        (, v) = s.entries(x);
    }

    function test_Record_StoresAndCounts() public {
        s.record(a, 100);
        s.record(b, 0);
        assertEq(_score(a), 100, unicode"100 점");
        assertEq(s.count(), 2, unicode"0 점도 센다");
        assertEq(s.total(), 100, unicode"합");
    }

    function test_Record_RejectsBeforeNarrowing() public {
        vm.expectRevert(ScoreSheet.ScoreOutOfRange.selector);
        s.record(a, 306); // uint8 로 바꾸면 50
        vm.expectRevert(ScoreSheet.ScoreOutOfRange.selector);
        s.record(a, 101);
        assertEq(s.count(), 0, unicode"아무것도 적히지 않는다");
    }

    function test_Record_ReplacesOldScore() public {
        s.record(a, 80);
        s.record(a, 0);
        s.record(a, 60);
        assertEq(s.total(), 60, unicode"마지막 점수만 합에 남는다");
        assertEq(s.count(), 1, unicode"한 사람");
    }

    function test_Adjust_ClampsBothEnds() public {
        s.record(a, 95);
        s.record(b, 5);
        assertEq(s.adjust(a, 10), 100, unicode"위쪽 경계");
        assertEq(s.adjust(b, -10), 0, unicode"아래쪽 경계");
        assertEq(s.total(), 100, unicode"합도 맞춘다");
        assertEq(s.adjust(a, -30), 70, unicode"가운데 값");
        assertEq(_score(a), 70, unicode"저장된 값");
    }

    function test_Adjust_Requirements() public {
        vm.expectRevert(ScoreSheet.NotRecorded.selector);
        s.adjust(a, 1);
        s.record(a, 50);
        vm.expectRevert(ScoreSheet.DeltaOutOfRange.selector);
        s.adjust(a, 101);
        vm.expectRevert(ScoreSheet.DeltaOutOfRange.selector);
        s.adjust(a, type(int256).min);
    }

    function test_Average_KeepsTwoDecimals() public {
        s.record(a, 90);
        s.record(b, 85);
        s.record(c, 85);
        assertEq(s.averageX100(), 8_666, "86.66");
    }

    function test_Average_NeedsScore() public {
        vm.expectRevert(ScoreSheet.NoScores.selector);
        s.averageX100();
    }

    function test_Letter_Boundaries() public {
        assertEq(bytes32(s.letter(90)), "A", "90");
        assertEq(bytes32(s.letter(89)), "B", "89");
        assertEq(bytes32(s.letter(80)), "B", "80");
        assertEq(bytes32(s.letter(70)), "C", "70");
        assertEq(bytes32(s.letter(69)), "F", "69");
        vm.expectRevert(ScoreSheet.ScoreOutOfRange.selector);
        s.letter(101);
    }

    function testFuzz_TotalMatchesScores(uint8 x, uint8 y, int8 d) public {
        s.record(a, x % 101);
        s.record(b, y % 101);
        s.adjust(a, int256(d) % 101);
        assertEq(s.total(), _score(a) + _score(b), unicode"합은 점수들의 합");
    }
}
