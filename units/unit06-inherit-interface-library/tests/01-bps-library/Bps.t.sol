// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/Bps.sol";
import "../src/SplitDesk.sol";

contract BpsTest is UnitTest {
    SplitDesk internal d;

    function _s(uint256 a, uint256 b, uint256 c) internal pure returns (uint256[] memory s) {
        s = new uint256[](3);
        (s[0], s[1], s[2]) = (a, b, c);
    }

    function setUp() public {
        d = new SplitDesk(30, _s(5_000, 3_000, 2_000));
    }

    function test_Down_Floors() public view {
        assertEq(d.tryDown(1_000, 30), 3, unicode"정확히 3");
        assertEq(d.tryDown(999, 30), 2, unicode"2.997 은 2");
        assertEq(d.tryDown(77, 10_000), 77, "100%");
    }

    function test_Up_CeilsOnlyWhenNeeded() public view {
        assertEq(d.tryUp(1_000, 30), 3, unicode"나누어떨어지면 그대로");
        assertEq(d.tryUp(1_001, 30), 4, unicode"3.003 은 4");
        assertEq(d.tryUp(1, 1), 1, unicode"아주 작아도 1");
        assertEq(d.tryUp(0, 30), 0, unicode"0 은 0");
    }

    function test_Bps_RejectsOver100Percent() public {
        d.tryDown(1, 10_000);
        vm.expectRevert(Bps.BpsTooLarge.selector);
        d.tryDown(1, 10_001);
        vm.expectRevert(Bps.BpsTooLarge.selector);
        d.tryUp(1, 10_001);
    }

    function test_Split_RemainderGoesFirst() public view {
        uint256[] memory p = d.trySplit(10, _s(3_333, 3_333, 3_334));
        assertEq(p[0], 4, unicode"남은 1 은 첫 몫");
        assertEq(p[1], 3, unicode"둘째");
        assertEq(p[2], 3, unicode"셋째");
    }

    function test_Split_SharesMustSumToOne() public {
        d.trySplit(100, _s(5_000, 3_000, 2_000));
        vm.expectRevert(Bps.SharesMismatch.selector);
        d.trySplit(100, _s(5_000, 3_000, 1_999));
        vm.expectRevert(Bps.SharesMismatch.selector);
        d.trySplit(0, _s(5_000, 5_000, 1));
    }

    function test_Quote_Example() public view {
        (uint256 fee, uint256[] memory p) = d.quote(1_001);
        assertEq(fee, 4, unicode"수수료");
        assertEq(p[0], 499, unicode"첫 몫");
        assertEq(p[1], 299, unicode"둘째 몫");
        assertEq(p[2], 199, unicode"셋째 몫");
    }

    function testFuzz_Quote_NothingLost(uint128 amount) public view {
        (uint256 fee, uint256[] memory p) = d.quote(amount);
        assertEq(fee + p[0] + p[1] + p[2], amount, unicode"합은 원래 금액");
    }
}
