// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {AgentWallet} from "../src/AgentWallet.sol";

interface Clock {
    function warp(uint256 timestamp) external;
}

contract AgentWalletTest is MiniTest {
    AgentWallet w;
    address constant BOT = address(11);
    address constant A = address(12);
    address constant B = address(13);

    function setUp() public {
        w = new AgentWallet(BOT, 100);
        w.setAllowed(A, true);
        w.setAllowed(B, true);
    }

    function ask(address to, uint256 amount) internal returns (uint256) {
        vm.prank(BOT);
        return w.request(to, amount);
    }

    function run(uint256 id) internal {
        vm.prank(BOT);
        w.execute(id);
    }

    function deny(address who) internal {
        vm.expectRevert(AgentWallet.Denied.selector);
        vm.prank(who);
    }

    function test_Roles() public {
        assertEq(w.owner(), address(this), "owner");
        assertEq(w.agent(), BOT, "agent");
        assertEq(w.limit(), 100, "limit");
        vm.expectRevert(AgentWallet.Denied.selector);
        new AgentWallet(address(this), 100);
        vm.expectRevert(AgentWallet.Denied.selector);
        new AgentWallet(address(0), 100);
        deny(BOT);
        w.setAllowed(A, false);
        deny(address(this));
        w.setAllowed(address(0), true);
        deny(address(this));
        w.request(A, 1);
        deny(B);
        w.request(A, 1);
    }

    function test_InvalidRequest() public {
        deny(BOT);
        w.request(A, 0);
        deny(BOT);
        w.request(address(99), 101);
        deny(BOT);
        w.request(address(99), 1);
    }

    function test_DailyTotal() public {
        assertEq(ask(A, 60), 0, "first");
        assertEq(ask(B, 40), 0, "exact limit");
        assertEq(ask(B, 1), 1, "over limit");
        assertEq(w.paid(A), 60, "A");
        assertEq(w.paid(B), 40, "B");
        assertEq(w.spent(block.timestamp / 1 days), 100, "total");
    }

    function test_Midnight() public {
        Clock(address(vm)).warp(2 days - 1);
        ask(A, 100);
        Clock(address(vm)).warp(2 days);
        assertEq(ask(A, 100), 0, "fresh limit");
        assertEq(w.spent(1), 100, "yesterday");
        assertEq(w.spent(2), 100, "today");
        assertEq(w.paid(A), 200, "both days");
    }

    function test_ApprovalOnlyByOwner() public {
        uint256 id = ask(A, 101);
        deny(BOT);
        w.approve(id);
        deny(B);
        w.approve(id);
    }

    function test_Unknown() public {
        deny(address(this));
        w.approve(1);
        deny(BOT);
        w.execute(1);
    }

    function test_BoundToRequest() public {
        uint256 id = ask(A, 110);
        assertEq(id, 1, "first id");
        assertEq(ask(A, 110), 2, "distinct id");
        assertEq(ask(B, 120), 3, "third id");
        deny(BOT);
        w.execute(id);
        w.approve(id);
        assertEq(w.paid(A), 0, "approval alone");
        deny(BOT);
        w.execute(2);
        deny(BOT);
        w.execute(3);
        deny(address(this));
        w.execute(id);
        run(id);
        assertEq(w.paid(A), 110, "approved amount");
        assertEq(w.paid(B), 0, "other recipient");
        assertEq(ask(B, 100), 0, "automatic budget intact");
    }

    function test_Once() public {
        uint256 id = ask(A, 101);
        w.approve(id);
        deny(address(this));
        w.approve(id);
        run(id);
        deny(BOT);
        w.execute(id);
        deny(address(this));
        w.approve(id);
    }

    function test_RecheckRecipient() public {
        uint256 id = ask(B, 123);
        (address to, uint256 amount, bool approved, bool done) = w.requests(id);
        assertEq(to, B, "recipient");
        assertEq(amount, 123, "amount");
        assertFalse(approved || done, "pending");
        w.approve(id);
        (,, approved, done) = w.requests(id);
        assertTrue(approved && !done, "ready");
        w.setAllowed(B, false);
        deny(BOT);
        w.execute(id);
        assertEq(w.paid(B), 0, "blocked");
        w.setAllowed(B, true);
        run(id);
        (,, approved, done) = w.requests(id);
        assertTrue(!approved && done, "consumed");
        assertEq(w.paid(B), 123, "retry");
    }
}
