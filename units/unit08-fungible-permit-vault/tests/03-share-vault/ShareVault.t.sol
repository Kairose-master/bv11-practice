// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/ShareVault.sol";
import "../src/Asset.sol";

contract ShareVaultTest is UnitTest {
    Asset internal t;
    ShareVault internal v;
    address internal a = who("a");
    address internal b = who("b");

    function setUp() public {
        t = new Asset();
        v = new ShareVault(t);
        address[2] memory p = [a, b];
        for (uint256 i = 0; i < 2; i++) {
            t.faucet(p[i], 1_000_000);
            vm.prank(p[i]);
            t.approve(address(v), type(uint256).max);
        }
    }

    function _deposit(address x, uint256 n) internal returns (uint256) {
        vm.prank(x);
        return v.deposit(n);
    }

    function test_FirstDeposit() public {
        assertEq(_deposit(a, 100), 100_000, "100 x 1,000 / 1");
        assertEq(v.totalAssets(), 100, unicode"자산이 들어왔다");
        assertEq(v.sharesOf(a), 100_000, unicode"몫");
        vm.prank(a);
        assertEq(v.redeem(100_000), 100, unicode"그대로 되찾는다");
    }

    function test_Yield_RaisesShareValue() public {
        _deposit(a, 1_000);
        t.faucet(address(v), 500);
        // A = 1,501, S = 1,001,000
        assertEq(_deposit(b, 1_000), 666_888, unicode"늘어난 자산 기준으로 적은 몫");
        assertEq(v.toAssets(v.sharesOf(a), false), 1_499, unicode"수익은 먼저 있던 사람에게");
    }

    function test_Mint_RoundsUp() public {
        _deposit(a, 1_000);
        t.faucet(address(v), 500);
        // 1,000 x 1,501 / 1,001,000 = 1.4995
        vm.prank(b);
        assertEq(v.mint(1_000), 2, unicode"낼 자산은 올림");
        assertEq(v.sharesOf(b), 1_000, unicode"정한 몫을 받는다");
    }

    function test_Withdraw_RoundsUp() public {
        _deposit(a, 1_000);
        t.faucet(address(v), 500);
        // 1 x 1,001,000 / 1,501 = 666.8
        vm.prank(a);
        assertEq(v.withdraw(1), 667, unicode"없앨 몫은 올림");
        assertEq(t.balanceOf(a), 999_001, unicode"정한 자산을 받는다");
    }

    function test_Exit_NeedsShares() public {
        uint256 s = _deposit(a, 100);
        vm.expectRevert(ShareVault.NotEnoughShares.selector);
        vm.prank(b);
        v.redeem(1);
        vm.expectRevert(ShareVault.NotEnoughShares.selector);
        vm.prank(a);
        v.redeem(s + 1);
        vm.expectRevert(ShareVault.NotEnoughShares.selector);
        vm.prank(b);
        v.withdraw(1);
    }

    function test_ZeroShares_AreRejected() public {
        vm.expectRevert(ShareVault.ZeroShares.selector);
        _deposit(a, 0);
        vm.expectRevert(ShareVault.ZeroShares.selector);
        vm.prank(a);
        v.mint(0);
    }

    function test_Inflation_AttackerLosesMoney() public {
        uint256 s = _deposit(a, 1);
        vm.prank(a);
        t.transfer(address(v), 10_000);
        uint256 victim = _deposit(b, 10_000);
        assertTrue(victim > 0, unicode"피해자의 몫이 0 이 되지 않는다");
        vm.prank(a);
        uint256 back = v.redeem(s);
        assertTrue(back < 10_001, unicode"쓴 돈보다 적게 되찾는다");
        assertTrue(v.toAssets(victim, false) >= 9_900, unicode"피해자는 거의 그대로");
    }

    function testFuzz_RoundTripNeverProfits(uint96 seedA, uint96 gift, uint96 n) public {
        t.faucet(a, seedA);
        t.faucet(b, uint256(n) + 1);
        _deposit(a, uint256(seedA) + 1);
        t.faucet(address(v), gift);
        uint256 shares = v.toShares(n, false);
        if (shares == 0) return;
        uint256 before = t.balanceOf(b);
        _deposit(b, n);
        vm.prank(b);
        v.redeem(shares);
        assertTrue(t.balanceOf(b) <= before, unicode"들어갔다 나오는 것만으로 이득이 없다");
    }
}
