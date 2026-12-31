// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/CappedToken.sol";

contract CappedTokenTest is UnitTest {
    event Transfer(address indexed from, address indexed to, uint256 amount);

    CappedToken internal t;
    address internal a = who("a");
    address internal b = who("b");
    address internal s = who("spender");

    function setUp() public {
        t = new CappedToken(1_000);
    }

    function test_Mint_UpToCap() public {
        vm.expectEmit(true, true, false, true, address(t));
        emit Transfer(address(0), a, 1_000);
        t.mint(a, 1_000);
        assertEq(t.totalSupply(), 1_000, unicode"총량");
        vm.expectRevert(CappedToken.CapExceeded.selector);
        t.mint(a, 1);
        vm.expectRevert(CappedToken.CapExceeded.selector);
        t.mint(a, type(uint256).max);
    }

    function test_Mint_OnlyMinter() public {
        vm.expectRevert(CappedToken.NotMinter.selector);
        vm.prank(a);
        t.mint(a, 1);
    }

    function test_Transfer_MovesAndChecks() public {
        t.mint(a, 100);
        vmx.startPrank(a);
        assertTrue(t.transfer(b, 40), unicode"참을 돌려준다");
        vm.expectRevert(CappedToken.InsufficientBalance.selector);
        t.transfer(b, 61);
        vm.expectRevert(CappedToken.ZeroAddress.selector);
        t.transfer(address(0), 1);
        vmx.stopPrank();
        assertEq(t.balanceOf(b), 40, unicode"받은 양");
    }

    function test_TransferFrom_SpendsAllowance() public {
        t.mint(a, 100);
        vm.prank(a);
        t.approve(s, 50);
        vmx.startPrank(s);
        t.transferFrom(a, b, 30);
        assertEq(t.allowance(a, s), 20, unicode"남은 허용량");
        vm.expectRevert(CappedToken.InsufficientAllowance.selector);
        t.transferFrom(a, b, 21);
        vmx.stopPrank();
    }

    function test_TransferFrom_MaxAllowanceStays() public {
        t.mint(a, 100);
        vm.prank(a);
        t.approve(s, type(uint256).max);
        vm.prank(s);
        t.transferFrom(a, b, 30);
        assertEq(t.allowance(a, s), type(uint256).max, unicode"최댓값은 줄지 않는다");
    }

    function test_Burn_ReducesSupplyAndFreesCap() public {
        t.mint(a, 1_000);
        vm.expectEmit(true, true, false, true, address(t));
        emit Transfer(a, address(0), 400);
        vm.prank(a);
        t.burn(400);
        assertEq(t.totalSupply(), 600, unicode"총량이 준다");
        t.mint(b, 400);
        assertEq(t.totalSupply(), 1_000, unicode"소각한 만큼 다시 발행");
        vm.expectRevert(CappedToken.InsufficientBalance.selector);
        vm.prank(a);
        t.burn(601);
    }

    function test_BurnFrom_NeedsAllowance() public {
        t.mint(a, 100);
        vm.expectRevert(CappedToken.InsufficientAllowance.selector);
        vm.prank(s);
        t.burnFrom(a, 1);
        vm.prank(a);
        t.approve(s, 60);
        vm.prank(s);
        t.burnFrom(a, 60);
        assertEq(t.balanceOf(a), 40, unicode"남은 잔액");
        assertEq(t.allowance(a, s), 0, unicode"허용량을 썼다");
    }

    function testFuzz_SupplyEqualsBalances(uint256 x, uint256 y, uint256 z) public {
        t.mint(a, x % 1_001);
        uint256 have = t.balanceOf(a);
        vm.prank(a);
        t.transfer(b, y % (have + 1));
        have = t.balanceOf(b);
        vm.prank(b);
        t.burn(z % (have + 1));
        assertEq(t.balanceOf(a) + t.balanceOf(b), t.totalSupply(), unicode"잔액 합 = 총량");
    }
}
