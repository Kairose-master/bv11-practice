// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/SpendPolicy.sol";

contract SpendPolicyTest is UnitTest {
    SpendPolicy internal p;
    address internal bot = who("bot");
    address internal shop = who("shop");
    bytes32 internal constant API = "api";
    uint256 internal constant DAY = 100 days; // 자정

    function setUp() public {
        vmx.warp(DAY);
        p = new SpendPolicy(bot);
        p.setRule(API, 60, 100, 30);
        p.setPayee(API, shop, true);
    }

    function _record(uint256 n) internal {
        vm.prank(bot);
        p.record(API, shop, n);
    }

    function _denied(SpendPolicy.Reason why) internal {
        vm.expectRevert(abi.encodeWithSelector(SpendPolicy.Denied.selector, why));
    }

    function _decide(bytes32 c, address to, uint256 n) internal view returns (uint256, uint256) {
        (SpendPolicy.Answer a, SpendPolicy.Reason r) = p.decide(c, to, n);
        return (uint256(a), uint256(r));
    }

    function _expect(bytes32 c, address to, uint256 n, uint256 a, uint256 r) internal view {
        (uint256 x, uint256 y) = _decide(c, to, n);
        assertEq(x, a, unicode"답");
        assertEq(y, r, unicode"까닭");
    }

    function test_Decide_FollowsOrder() public {
        _record(30);
        _record(20); // 지난 24시간 50
        _expect(API, shop, 20, 0, 0);
        _expect(API, shop, 40, 1, 5);
        _expect(API, shop, 55, 2, 4);
        _expect(API, shop, 70, 2, 3);
        _expect(API, who("x"), 70, 2, 2);
        _expect("none", shop, 1, 2, 1);
    }

    function test_Decide_Boundaries() public {
        _expect(API, shop, 30, 0, 0);
        _expect(API, shop, 31, 1, 5);
        _expect(API, shop, 60, 1, 5);
        _expect(API, shop, 61, 2, 3);
        _record(30);
        _record(30);
        _record(20);
        _expect(API, shop, 20, 0, 0);
        _expect(API, shop, 21, 2, 4);
    }

    function test_Window_DoesNotResetAtMidnight() public {
        vmx.warp(DAY + 23 hours + 59 minutes);
        _record(30);
        _record(30);
        _record(30);
        vmx.warp(DAY + 24 hours + 1 minutes);
        assertEq(p.spentLastDay(API), 90, unicode"자정이 지나도 남는다");
        _denied(SpendPolicy.Reason.OverPerDay);
        _record(11);
    }

    function test_Window_ExpiresHourByHour() public {
        _record(30);
        vmx.warp(DAY + 5 hours);
        _record(20);
        vmx.warp(DAY + 23 hours + 59 minutes);
        assertEq(p.spentLastDay(API), 50, unicode"앞 23칸까지");
        vmx.warp(DAY + 24 hours);
        assertEq(p.spentLastDay(API), 20, unicode"첫 칸이 빠진다");
        vmx.warp(DAY + 29 hours);
        assertEq(p.spentLastDay(API), 0, unicode"모두 빠진다");
    }

    function test_Slot_IsReusedCleanly() public {
        _record(30);
        vmx.warp(DAY + 24 hours);
        _record(10); // 같은 칸을 다시 쓴다
        assertEq(p.spentLastDay(API), 10, unicode"옛 값에 더하지 않는다");
        vmx.warp(DAY + 10 days);
        _record(5);
        assertEq(p.spentLastDay(API), 5, unicode"오래 쉰 뒤에도 맞는다");
    }

    function test_Ask_NeedsExactApprovalOnce() public {
        vm.expectRevert(SpendPolicy.ApprovalNeeded.selector);
        _record(40);
        p.approveOnce(API, shop, 40);
        vm.expectRevert(SpendPolicy.ApprovalNeeded.selector);
        _record(41);
        _record(40);
        assertEq(p.spentLastDay(API), 40, unicode"적혔다");
        vm.expectRevert(SpendPolicy.ApprovalNeeded.selector);
        _record(40);
    }

    function test_Approval_DoesNotOpenDenied() public {
        p.approveOnce(API, shop, 70);
        _denied(SpendPolicy.Reason.OverPerTx);
        _record(70);
        p.setPayee(API, shop, false);
        p.approveOnce(API, shop, 40);
        _denied(SpendPolicy.Reason.UnknownPayee);
        _record(40);
    }

    function test_Roles() public {
        vm.expectRevert(SpendPolicy.NotAgent.selector);
        p.record(API, shop, 1);
        vm.expectRevert(SpendPolicy.NotOwner.selector);
        vm.prank(bot);
        p.approveOnce(API, shop, 40);
    }

    function test_Categories_AreSeparate() public {
        p.setRule("gas", 50, 50, 50);
        p.setPayee("gas", shop, true);
        _record(30);
        assertEq(p.spentLastDay("gas"), 0, unicode"다른 분류는 따로");
        vm.prank(bot);
        p.record("gas", shop, 50);
        assertEq(p.spentLastDay(API), 30, unicode"서로 섞이지 않는다");
    }

    function testFuzz_NeverOverDailyLimit(uint256 seed) public {
        for (uint256 i = 0; i < 30; i++) {
            seed = uint256(keccak256(abi.encode(seed)));
            vmx.warp(block.timestamp + seed % 3 hours);
            uint256 n = 1 + (seed >> 128) % 30;
            (uint256 a,) = _decide(API, shop, n);
            if (a == 0) _record(n);
            assertTrue(p.spentLastDay(API) <= 100, unicode"언제나 한도 안");
        }
    }
}
