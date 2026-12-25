// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {ClubVault} from "../src/ClubVault.sol";

contract ClubVaultAttackTest is MiniTest {
    address internal constant OPERATOR = address(0x0900);
    address internal constant ALICE = address(0xA11CE);
    address internal constant MALLORY = address(0xBAD);

    ClubVault internal vault;

    // 사고 직전의 금고: 운영비 10 ETH, 앨리스가 맡긴 5 ETH
    function setUp() public {
        vault = new ClubVault(OPERATOR);
        vm.deal(address(this), 10 ether);
        vault.fundReserve{value: 10 ether}();
        vm.deal(ALICE, 5 ether);
        vm.prank(ALICE);
        vault.deposit{value: 5 ether}();
    }

    function test_BeforeIncident() public view {
        assertEq(vault.reserve(), 10 ether, "reserve");
        assertEq(vault.balanceOf(ALICE), 5 ether, "alice");
        assertEq(MALLORY.balance, 0, "mallory");
    }
    // TODO: MALLORY 로만 호출해 사고를 재현하고, 공격이 끝난 뒤의 상태를 확인한다.
}
