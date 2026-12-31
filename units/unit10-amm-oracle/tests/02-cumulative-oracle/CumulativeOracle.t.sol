// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/CumulativePool.sol";
import "../src/TwapReader.sol";

contract CumulativeOracleTest is UnitTest {
    CumulativePool internal p;
    TwapReader internal r;

    // 0초(= 1,000)에 가격 100 으로 시작
    function setUp() public {
        vmx.warp(1_000);
        p = new CumulativePool(1_000, 100_000);
        r = new TwapReader(p, 100, 300);
    }

    function _at(uint256 t) internal {
        vmx.warp(1_000 + t);
    }

    function test_Current_CountsTimeWithoutTrades() public {
        _at(50);
        assertEq(p.currentCumulative(), 100e18 * 50, unicode"거래가 없어도 흐른다");
    }

    function test_Sync_UsesOldPriceForElapsed() public {
        _at(90);
        p.sync(1_000, 200_000);
        assertEq(p.cumulative(), 100e18 * 90, unicode"바뀌기 전 가격");
        assertEq(p.lastSync(), 1_090, unicode"갱신 시각");
        assertEq(p.reserve1(), 200_000, unicode"새 더미");
        _at(100);
        assertEq(p.currentCumulative(), 11_000e18, "9,000 + 2,000");
    }

    function test_Update_TimeWeighted() public {
        _at(90);
        p.sync(1_000, 200_000);
        _at(100);
        r.update();
        assertEq(r.average(), 110e18, "110");
        assertEq(r.quote(5), 550, unicode"다섯 개의 값");
    }

    function test_Update_IgnoresSameBlockSpike() public {
        _at(50);
        p.sync(10, 10_000_000);
        p.sync(1_000, 100_000);
        _at(100);
        r.update();
        assertEq(r.average(), 100e18, unicode"같은 블록에서 되돌린 가격은 남지 않는다");
    }

    function test_Update_LongerThanPeriod() public {
        _at(200);
        r.update();
        assertEq(r.average(), 100e18, unicode"실제로 지난 시간으로 나눈다");
        assertEq(r.lastTime(), 1_200, unicode"찍은 시각");
        p.sync(1_000, 300_000);
        _at(300);
        r.update();
        assertEq(r.average(), 300e18, unicode"새 구간만 본다");
    }

    function test_Update_PeriodBoundary() public {
        _at(99);
        vm.expectRevert(TwapReader.TooEarly.selector);
        r.update();
        _at(100);
        r.update();
        vm.expectRevert(TwapReader.TooEarly.selector);
        r.update();
    }

    function test_Quote_NeedsFreshAverage() public {
        vm.expectRevert(TwapReader.NotReady.selector);
        r.quote(1);
        _at(100);
        r.update();
        _at(400);
        assertEq(r.quote(1), 100, unicode"한도와 같으면 쓴다");
        _at(401);
        vm.expectRevert(TwapReader.Stale.selector);
        r.quote(1);
    }

    function test_Sync_RejectsZero() public {
        vm.expectRevert(CumulativePool.ZeroReserve.selector);
        p.sync(0, 1);
        vm.expectRevert(CumulativePool.ZeroReserve.selector);
        p.sync(1, 0);
    }

    function testFuzz_AverageStaysInRange(uint16 x, uint16 y, uint8 t) public {
        uint256 lo = uint256(x) + 1;
        uint256 hi = uint256(y) + 1;
        p.sync(1, lo);
        r = new TwapReader(p, 100, 300);
        _at(uint256(t) % 100);
        p.sync(1, hi);
        _at(100);
        r.update();
        if (lo > hi) (lo, hi) = (hi, lo);
        assertTrue(r.average() >= lo * 1e18 && r.average() <= hi * 1e18, unicode"두 가격 사이");
    }
}
