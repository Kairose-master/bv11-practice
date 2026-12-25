// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Escrow} from "../src/Escrow.sol";

interface Clock {
    function warp(uint256 timestamp) external;
}

contract Recipient {
    bool public reject;

    function setReject(bool value) external {
        reject = value;
    }

    receive() external payable {
        require(!reject);
    }
}

contract EscrowTest is MiniTest {
    Escrow e;
    address buyer;
    address seller;
    uint256 constant DUE = 1000;
    uint256 constant PRICE = 3 ether;

    function setUp() public {
        Clock(address(vm)).warp(DUE - 1);
        buyer = address(new Recipient());
        seller = address(new Recipient());
        vm.deal(buyer, PRICE);
        vm.prank(buyer);
        e = new Escrow{value: PRICE}(seller, DUE);
    }

    function atDeadline() internal {
        Clock(address(vm)).warp(DUE);
    }

    function check(Escrow.State expected, address who, uint256 owed) internal view {
        assertEq(uint256(e.state()), uint256(expected), "state");
        assertEq(e.payee(), who, "payee");
        assertEq(e.unpaid(), owed, "unpaid");
        assertTrue(address(e).balance >= e.unpaid(), "underfunded");
        assertEq(address(e).balance, owed, "escrow funds");
        assertEq(buyer.balance, who == buyer ? PRICE - owed : 0, "buyer funds");
        assertEq(seller.balance, who == seller ? PRICE - owed : 0, "seller funds");
    }

    function deny(address caller, function() external action) internal {
        Escrow.State beforeState = e.state();
        address beforePayee = e.payee();
        uint256 beforeDebt = e.unpaid();
        vm.expectRevert(Escrow.Denied.selector);
        vm.prank(caller);
        action();
        check(beforeState, beforePayee, beforeDebt);
    }

    function release() internal {
        vm.prank(buyer);
        e.release();
        check(Escrow.State.Released, seller, PRICE);
    }

    function refund() internal {
        vm.prank(buyer);
        e.refund();
        check(Escrow.State.Refunded, buyer, PRICE);
    }

    function collect(address who) internal {
        vm.prank(who);
        e.withdraw();
        check(Escrow.State.Paid, who, 0);
    }

    function test_ReleaseBeforeDeadline() public {
        check(Escrow.State.Held, address(0), PRICE);
        release();
        atDeadline();
        collect(seller);
    }

    function test_DeadlineBelongsToRefund() public {
        deny(buyer, e.refund);
        atDeadline();
        deny(buyer, e.release);
        refund();
        collect(buyer);
    }

    function test_HeldAndBuyerOnly() public {
        deny(buyer, e.withdraw);
        deny(seller, e.withdraw);
        deny(seller, e.release);
        deny(address(this), e.release);
        atDeadline();
        deny(seller, e.refund);
        deny(address(this), e.refund);
        Clock(address(vm)).warp(DUE + 1);
        deny(buyer, e.release);
        refund();
    }

    function test_ReleasedIsFinalDecision() public {
        release();
        deny(buyer, e.release);
        deny(buyer, e.withdraw);
        deny(address(this), e.withdraw);
        atDeadline();
        deny(buyer, e.refund);
    }

    function test_RefundedIsFinalDecision() public {
        atDeadline();
        refund();
        deny(buyer, e.refund);
        deny(buyer, e.release);
        deny(seller, e.withdraw);
        deny(address(this), e.withdraw);
    }

    function test_PaidSeller() public {
        release();
        collect(seller);
        deny(seller, e.withdraw);
        deny(buyer, e.withdraw);
        deny(buyer, e.release);
        atDeadline();
        deny(buyer, e.refund);
    }

    function test_PaidBuyer() public {
        atDeadline();
        refund();
        collect(buyer);
        deny(buyer, e.withdraw);
        deny(seller, e.withdraw);
        deny(buyer, e.refund);
        deny(buyer, e.release);
    }

    function retry(address who, Escrow.State expected) internal {
        Recipient(payable(who)).setReject(true);
        vm.expectRevert(Escrow.TransferFailed.selector);
        vm.prank(who);
        e.withdraw();
        check(expected, who, PRICE);
        Recipient(payable(who)).setReject(false);
        collect(who);
    }

    function test_SellerRetry() public {
        release();
        retry(seller, Escrow.State.Released);
    }

    function test_BuyerRetry() public {
        atDeadline();
        refund();
        retry(buyer, Escrow.State.Refunded);
    }

    function test_SurplusIsNotDebt() public {
        release();
        vm.deal(address(e), PRICE + 1);
        vm.prank(seller);
        e.withdraw();
        assertEq(seller.balance, PRICE, "only deposit");
        assertEq(address(e).balance, 1, "surplus");
        assertEq(e.unpaid(), 0, "no debt");
    }
}
