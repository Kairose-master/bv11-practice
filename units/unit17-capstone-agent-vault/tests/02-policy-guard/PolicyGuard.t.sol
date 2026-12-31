// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/PolicyGuard.sol";

contract PolicyGuardTest is UnitTest {
    PolicyGuard internal g;
    address internal owner = who("owner");
    address internal guardian = who("guardian");
    address internal desk = who("desk");
    address internal bot = who("bot");
    address internal venue = who("venue");
    uint256 internal constant CAP = 86_400; // 1초에 1 씩 찬다

    function setUp() public {
        vmx.warp(1_000_000);
        g = new PolicyGuard(owner, guardian, CAP);
        g.setDesk(desk);
        vmx.startPrank(owner);
        g.setVenueCap(venue, 50_000);
        g.setAgent(bot, 2_000_000);
        vmx.stopPrank();
    }

    function _use(uint256 n) internal {
        vm.prank(desk);
        g.consume(bot, venue, n);
    }

    function test_Bucket_DrainsAndRefills() public {
        assertEq(g.available(), CAP, unicode"처음에는 가득");
        _use(50_000);
        assertEq(g.available(), 36_400, unicode"쓴 만큼 준다");
        vmx.warp(1_000_000 + 1_000);
        assertEq(g.available(), 37_400, unicode"시간만큼 찬다");
        _use(37_400);
        assertEq(g.available(), 0, unicode"바닥까지");
        vm.expectRevert(abi.encodeWithSelector(PolicyGuard.OverBudget.selector, uint256(0)));
        _use(1);
    }

    function test_Bucket_NeverOverflowsCapacity() public {
        _use(10);
        vmx.warp(1_000_000 + 10 days);
        assertEq(g.available(), CAP, unicode"최대치에서 멈춘다");
        _use(50_000);
        assertEq(g.available(), 36_400, unicode"쌓아 두지 못한다");
    }

    function test_Bucket_SmallUsesKeepRefill() public {
        _use(50_000);
        for (uint256 i = 1; i <= 10; i++) {
            vmx.warp(1_000_000 + i * 100);
            _use(1);
        }
        assertEq(g.available(), 36_400 + 1_000 - 10, unicode"자주 써도 차오른 양이 남는다");
    }

    function test_Consume_PerMoveAndVenue() public {
        vm.expectRevert(PolicyGuard.OverPerMove.selector);
        _use(50_001);
        vm.expectRevert(PolicyGuard.VenueBlocked.selector);
        vm.prank(desk);
        g.consume(bot, who("other"), 1);
        vm.expectRevert(PolicyGuard.NotDesk.selector);
        g.consume(bot, venue, 1);
        vm.prank(owner);
        g.setVenueCap(venue, 0);
        vm.expectRevert(PolicyGuard.VenueBlocked.selector);
        _use(1);
    }

    function test_Consume_AgentExpiry() public {
        vmx.warp(1_999_999);
        _use(1);
        vmx.warp(2_000_000);
        vm.expectRevert(PolicyGuard.AgentExpired.selector);
        _use(1);
        vm.expectRevert(PolicyGuard.AgentExpired.selector);
        vm.prank(desk);
        g.consume(who("stranger"), venue, 1);
    }

    function test_Halt_GuardianStopsOwnerResumes() public {
        vm.expectRevert(PolicyGuard.NotAllowed.selector);
        vm.prank(bot);
        g.halt();
        vm.prank(guardian);
        g.halt();
        vm.expectRevert(PolicyGuard.Halted.selector);
        _use(1);
        vm.expectRevert(PolicyGuard.NotAllowed.selector);
        vm.prank(guardian);
        g.resume();
        vm.prank(owner);
        g.resume();
        _use(1);
        vm.prank(owner);
        g.halt();
        assertTrue(g.halted(), unicode"주인도 멈춘다");
    }

    function test_SetCapacity_KeepsWhatWasUsed() public {
        _use(50_000);
        vmx.warp(1_000_000 + 600);
        vm.prank(owner);
        g.setCapacity(CAP * 2);
        assertEq(g.available(), 37_000, unicode"옛 속도로 찬 만큼만");
        vmx.warp(1_000_000 + 1_600);
        assertEq(g.available(), 39_000, unicode"이제 두 배 속도");
        vm.prank(owner);
        g.setCapacity(100);
        assertEq(g.available(), 100, unicode"새 최대치로 자른다");
        vm.expectRevert(PolicyGuard.NotAllowed.selector);
        vm.prank(guardian);
        g.setCapacity(CAP);
    }

    function testFuzz_SpendIsBoundedByRate(uint256 seed) public {
        uint256 spent;
        for (uint256 i = 0; i < 25; i++) {
            seed = uint256(keccak256(abi.encode(seed)));
            vmx.warp(block.timestamp + seed % 5_000);
            uint256 left = g.available();
            uint256 n = (seed >> 64) % 50_001;
            if (n > left) n = left;
            _use(n);
            spent += n;
        }
        assertTrue(spent <= CAP + (block.timestamp - 1_000_000), unicode"처음의 물통 + 차오른 양");
    }
}
