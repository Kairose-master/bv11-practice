// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Vault} from "../src/Vault.sol";

// 이 실습 금고에서 수신 중 한 번만 다시 출금을 요청한다.
contract Receiver {
    Vault immutable vault;
    bool public reject;
    bool public called;
    bool public nested;
    uint256 public observed;

    constructor(Vault target) {
        vault = target;
    }

    function setReject(bool value) external {
        reject = value;
    }

    receive() external payable {
        require(!reject);
        if (called) return;
        called = true;
        observed = vault.balanceOf(address(this));
        try vault.withdraw() {
            nested = true;
        } catch {}
    }
}

contract VaultTest is MiniTest {
    Vault vault;
    Receiver receiver;
    address constant ALICE = address(101);

    function setUp() public {
        vault = new Vault();
        receiver = new Receiver(vault);
        vm.deal(ALICE, 10 ether);
        vm.prank(ALICE);
        vault.deposit{value: 5 ether}();
        vm.deal(address(receiver), 1 ether);
        vm.prank(address(receiver));
        vault.deposit{value: 1 ether}();
    }

    function collect() internal {
        vm.prank(address(receiver));
        vault.withdraw();
    }

    function test_NormalWithdrawal() public {
        vm.prank(ALICE);
        vault.deposit{value: 2 ether}();
        vm.prank(ALICE);
        vault.withdraw();
        assertEq(ALICE.balance, 10 ether, "full payment");
        assertEq(vault.balanceOf(ALICE), 0, "clear credit");
        assertEq(address(vault).balance, 1 ether, "other deposit");
        vm.expectRevert(Vault.Empty.selector);
        vm.prank(ALICE);
        vault.withdraw();
    }

    function test_NoExcessPayment() public {
        collect();
        assertEq(address(receiver).balance, 1 ether, "paid more than deposited");
        assertEq(vault.balanceOf(address(receiver)), 0, "credit remains");
        assertEq(address(vault).balance, 5 ether, "reserve");
        assertEq(vault.balanceOf(ALICE), 5 ether, "other credit");
    }

    function test_CallbackStateOrGuard() public {
        collect();
        assertTrue(receiver.called(), "receiver must run");
        assertTrue(receiver.observed() == 0 || !receiver.nested(), "old credit usable");
        assertFalse(receiver.nested(), "second withdrawal succeeded");
    }

    function test_TransferFailure() public {
        receiver.setReject(true);
        vm.expectRevert(Vault.TransferFailed.selector);
        vm.prank(address(receiver));
        vault.withdraw();
        assertEq(vault.balanceOf(address(receiver)), 1 ether, "restore credit");
        assertEq(address(vault).balance, 6 ether, "restore funds");
        receiver.setReject(false);
        collect();
        assertEq(address(receiver).balance, 1 ether, "retry");
    }

    function test_OnlyOwner() public {
        vm.expectRevert(Vault.Unauthorized.selector);
        vm.prank(ALICE, address(this));
        vault.setPaused(true);
        vault.setPaused(true);
        vm.expectRevert(Vault.Unauthorized.selector);
        vm.prank(ALICE);
        vault.setPaused(false);
        assertTrue(vault.paused(), "unauthorized resume");
    }

    function test_PauseDepositsOnly() public {
        vault.setPaused(true);
        vm.expectRevert(Vault.Paused.selector);
        vm.prank(ALICE);
        vault.deposit{value: 1 ether}();
        vm.prank(ALICE);
        vault.withdraw();
        assertEq(ALICE.balance, 10 ether, "withdraw while paused");
        vault.setPaused(false);
        vm.prank(ALICE);
        vault.deposit{value: 1 ether}();
        assertEq(vault.balanceOf(ALICE), 1 ether, "resumed");
    }
}
