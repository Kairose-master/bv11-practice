// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {PriceWindow} from "../src/PriceWindow.sol";

interface Clock {
    function warp(uint256 newTimestamp) external;
}

contract PriceWindowTest is MiniTest {
    uint256 internal constant T0 = 1_700_000_000;
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week12.bob"))));

    PriceWindow internal w;

    function setUp() public {
        _at(0);
        w = new PriceWindow();
    }

    function _at(uint256 offset) internal {
        Clock(address(vm)).warp(T0 + offset);
    }

    function _rec(uint256 offset, uint256 price) internal {
        _at(offset);
        w.record(price);
    }

    function test_Record_OnlyFeeder() public {
        vm.expectRevert(abi.encodeWithSelector(PriceWindow.NotFeeder.selector, BOB));
        vm.prank(BOB);
        w.record(100);
    }

    function test_Record_RejectsZero() public {
        vm.expectRevert(PriceWindow.ZeroPrice.selector);
        w.record(0);
    }

    function test_Record_SameTimeKeepsLast() public {
        _rec(0, 100);
        _rec(0, 200);
        assertEq(w.count(), 1, unicode"같은 시각의 기록은 하나다");
        assertEq(w.spot(), 200, unicode"마지막 값이 남는다");
        _at(10);
        assertEq(w.twap(10), 200, unicode"앞의 값은 평균에 들어가지 않는다");
    }

    function test_Spot_IsLastRecord() public {
        _rec(0, 100);
        _rec(50, 130);
        _at(99);
        assertEq(w.spot(), 130, unicode"마지막으로 적힌 가격");
    }

    function test_EmptyReverts() public {
        vm.expectRevert(PriceWindow.NoData.selector);
        w.spot();
        vm.expectRevert(PriceWindow.NoData.selector);
        w.twap(10);
        vm.expectRevert(PriceWindow.NoData.selector);
        w.safePrice(10, 10);
    }

    function test_Twap_WeightsByTime() public {
        _rec(0, 100);
        _rec(90, 200);
        _at(100);
        // 100 이 90초, 200 이 10초
        assertEq(w.twap(100), 110, unicode"오래 이어진 값이 더 무겁다");
    }

    function test_Twap_PriceBeforeWindowStillCounts() public {
        _rec(0, 100);
        _rec(150, 300);
        _at(200);
        // 구간 [100, 200]: 100 이 50초, 300 이 50초. 첫 기록은 구간 밖에 있지만 값은 이어진다.
        assertEq(w.twap(100), 200, unicode"구간 전에 적힌 값도 다음 기록까지 이어진다");
    }

    function test_Twap_NoRecordInsideWindow() public {
        _rec(0, 77);
        _at(1_000);
        assertEq(w.twap(10), 77, unicode"구간 안에 기록이 없으면 이어진 값");
    }

    function test_Twap_ShortSpikeBarelyMoves() public {
        _rec(0, 100);
        _rec(588, 1_000);
        _at(600);
        assertEq(w.spot(), 1_000, unicode"현물 가격은 10배");
        assertEq(w.twap(600), 118, unicode"12초짜리 튐은 600초 평균을 18% 움직인다");
        assertEq(w.twap(12), 1_000, unicode"구간이 짧으면 그대로 속는다");
    }

    function test_Twap_RoundsDown() public {
        _rec(0, 10);
        _rec(2, 11);
        _at(3);
        assertEq(w.twap(3), 10, unicode"31 / 3 을 내림한다");
    }

    function test_Twap_NeedsEnoughHistory() public {
        _rec(0, 100);
        _at(60);
        assertEq(w.twap(60), 100, unicode"첫 기록부터 지금까지는 된다");
        vm.expectRevert(abi.encodeWithSelector(PriceWindow.NotEnoughHistory.selector, uint256(60), uint256(61)));
        w.twap(61);
    }

    function test_Twap_RejectsZeroWindow() public {
        _rec(0, 100);
        vm.expectRevert(PriceWindow.ZeroWindow.selector);
        w.twap(0);
    }

    function test_SafePrice_StaleBoundary() public {
        _rec(0, 100);
        _rec(100, 200);
        _at(160);
        assertEq(w.safePrice(160, 60), 137, unicode"나이가 한도와 같으면 쓴다");
        _at(161);
        vm.expectRevert(abi.encodeWithSelector(PriceWindow.StalePrice.selector, uint256(61), uint256(60)));
        w.safePrice(160, 60);
    }

    function testFuzz_Twap_StaysBetweenPrices(uint256 a, uint256 b, uint256 cut) public {
        a = a % 1e30 + 1;
        b = b % 1e30 + 1;
        cut = cut % 99 + 1;
        _rec(0, a);
        _rec(cut, b);
        _at(100);
        assertEq(w.twap(100), (a * cut + b * (100 - cut)) / 100, unicode"시간으로 가중한 평균");
    }
}
