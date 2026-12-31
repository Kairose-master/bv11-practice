// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/SessionWallet.sol";

contract Shop {
    uint256 public sold;
    bool public closed;
    SessionWallet internal w;
    bool public drained;

    function setClosed(bool v) external {
        closed = v;
    }

    function setWallet(SessionWallet w_) external {
        w = w_;
    }

    function buy(uint256 item) external payable returns (uint256) {
        require(!closed);
        sold += item;
        return item * 2;
    }

    function donate() external payable {}

    // 가게가 스스로 세션 키가 되어 도중에 다시 부른다
    function pull() external payable {
        if (msg.value > 0 && address(w) != address(0)) {
            try w.execute(address(this), 60, abi.encodeCall(this.pull, ())) {
                drained = true;
            } catch {}
        }
    }

    function start() external {
        w.execute(address(this), 60, abi.encodeCall(this.pull, ()));
    }

    receive() external payable {}
}

contract SessionWalletTest is UnitTest {
    SessionWallet internal w;
    Shop internal shop;
    address internal bot = who("bot");

    function setUp() public {
        vmx.warp(1_000);
        w = new SessionWallet();
        vm.deal(address(w), 1_000);
        shop = new Shop();
    }

    function _grant() internal {
        w.grant(bot, address(shop), Shop.buy.selector, 100, 1 days);
    }

    function _buy(uint256 value) internal returns (bytes memory) {
        vm.prank(bot);
        return w.execute(address(shop), value, abi.encodeCall(Shop.buy, (3)));
    }

    function test_Execute_CallsAndReturns() public {
        _grant();
        bytes memory r = _buy(40);
        assertEq(abi.decode(r, (uint256)), 6, unicode"결과를 돌려준다");
        assertEq(address(shop).balance, 40, unicode"ETH 가 간다");
        assertEq(shop.sold(), 3, unicode"인자가 간다");
        assertEq(w.remaining(bot), 60, unicode"남은 금액");
    }

    function test_Cap_IsCumulative() public {
        _grant();
        _buy(60);
        vm.expectRevert(SessionWallet.OverCap.selector);
        _buy(41);
        _buy(40);
        assertEq(w.remaining(bot), 0, unicode"다 썼다");
        _buy(0);
    }

    function test_Expiry_Boundary() public {
        _grant();
        vmx.warp(1_000 + 1 days - 1);
        _buy(1);
        vmx.warp(1_000 + 1 days);
        vm.expectRevert(SessionWallet.SessionExpired.selector);
        _buy(1);
        assertEq(w.remaining(bot), 0, unicode"만료되면 0");
    }

    function test_Scope_TargetAndSelector() public {
        _grant();
        Shop other = new Shop();
        vmx.startPrank(bot);
        vm.expectRevert(SessionWallet.WrongTarget.selector);
        w.execute(address(other), 1, abi.encodeCall(Shop.buy, (1)));
        vm.expectRevert(SessionWallet.WrongSelector.selector);
        w.execute(address(shop), 1, abi.encodeCall(Shop.donate, ()));
        vm.expectRevert(SessionWallet.WrongSelector.selector);
        w.execute(address(shop), 1, "");
        vm.expectRevert(SessionWallet.WrongSelector.selector);
        w.execute(address(shop), 1, hex"d96a09");
        vmx.stopPrank();
    }

    function test_Revoke_IsImmediate() public {
        _grant();
        vm.expectRevert(SessionWallet.NotOwner.selector);
        vm.prank(bot);
        w.revoke(bot);
        w.revoke(bot);
        vm.expectRevert(SessionWallet.NoSession.selector);
        _buy(1);
    }

    function test_Grant_Rules() public {
        vm.expectRevert(SessionWallet.NotOwner.selector);
        vm.prank(bot);
        w.grant(bot, address(shop), Shop.buy.selector, 1, 1);
        vm.expectRevert(SessionWallet.BadTarget.selector);
        w.grant(bot, address(w), SessionWallet.grant.selector, 0, 1);
        vm.expectRevert(SessionWallet.BadTarget.selector);
        w.grant(address(0), address(shop), Shop.buy.selector, 1, 1);
        vm.expectRevert(SessionWallet.BadDuration.selector);
        w.grant(bot, address(shop), Shop.buy.selector, 1, 7 days + 1);
        vm.expectRevert(SessionWallet.BadDuration.selector);
        w.grant(bot, address(shop), Shop.buy.selector, 1, 0);
        w.grant(bot, address(shop), Shop.buy.selector, 1, 7 days);
    }

    function test_Grant_AgainStartsFresh() public {
        _grant();
        _buy(100);
        w.grant(bot, address(shop), Shop.buy.selector, 30, 1 days);
        assertEq(w.remaining(bot), 30, unicode"새 세션");
    }

    function test_FailedCall_DoesNotSpend() public {
        _grant();
        shop.setClosed(true);
        vm.expectRevert(SessionWallet.CallFailed.selector);
        _buy(50);
        assertEq(w.remaining(bot), 100, unicode"쓴 금액이 돌아온다");
    }

    function test_Reentry_CannotPassCap() public {
        shop.setWallet(w);
        w.grant(address(shop), address(shop), Shop.pull.selector, 100, 1 days);
        shop.start();
        assertFalse(shop.drained(), unicode"도중에 다시 불러도 한도 안");
        assertEq(address(shop).balance, 60, unicode"한 번만 나갔다");
    }
}
