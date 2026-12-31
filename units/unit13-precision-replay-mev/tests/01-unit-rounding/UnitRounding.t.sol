// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/UnitRounding.sol";

contract UnitRoundingTest is UnitTest {
    UnitRounding internal u = new UnitRounding(18, 6, 2_000.5e8);

    function test_Scale_UpIsExact() public view {
        assertEq(u.scale(1_500_000, 6, 18, false), 1.5e18, unicode"늘리기");
        assertEq(u.scale(1_500_000, 6, 18, true), 1.5e18, unicode"올림이어도 같다");
        assertEq(u.scale(7, 6, 6, true), 7, unicode"같은 자릿수");
    }

    function test_Scale_DownNeedsDirection() public view {
        assertEq(u.scale(1.0000009e18, 18, 6, false), 1_000_000, unicode"내림");
        assertEq(u.scale(1.0000009e18, 18, 6, true), 1_000_001, unicode"올림");
        assertEq(u.scale(2e18, 18, 6, true), 2_000_000, unicode"떨어지면 더하지 않는다");
    }

    function test_Value_WholeUnit() public view {
        assertEq(u.costToBuy(1e18), 2_000_500_000, "2,000.5");
        assertEq(u.proceedsFromSell(1e18), 2_000_500_000, unicode"떨어지면 같다");
    }

    function test_Value_FractionsKeepPrecision() public view {
        assertEq(u.proceedsFromSell(0.5e18), 1_000_250_000, unicode"반 개도 값이 있다");
        assertEq(u.costToBuy(0.001e18), 2_000_500, unicode"아주 작은 수량");
    }

    function test_Value_DustDirection() public view {
        assertEq(u.costToBuy(1), 1, unicode"먼지도 공짜로 살 수 없다");
        assertEq(u.proceedsFromSell(1), 0, unicode"먼지는 값을 받지 못한다");
        assertEq(u.costToBuy(0), 0, unicode"0 은 0");
    }

    function test_Value_OtherDecimals() public {
        UnitRounding w = new UnitRounding(8, 18, 3e8);
        assertEq(w.costToBuy(1e8), 3e18, unicode"8자리 물건, 18자리 돈");
        assertEq(w.proceedsFromSell(1), 3e10, unicode"가장 작은 단위");
    }

    function test_Pack_ChecksRange() public {
        assertEq(u.pack(type(uint128).max), type(uint128).max, unicode"경계");
        vm.expectRevert(UnitRounding.TooLarge.selector);
        u.pack(uint256(type(uint128).max) + 1);
    }

    function testFuzz_BuyThenSell_NeverProfits(uint96 n) public view {
        uint256 cost = u.costToBuy(n);
        uint256 back = u.proceedsFromSell(n);
        assertTrue(back <= cost, unicode"사고 바로 팔아 벌 수 없다");
        assertTrue(cost - back <= 1, unicode"차이는 1 이하");
    }
}
