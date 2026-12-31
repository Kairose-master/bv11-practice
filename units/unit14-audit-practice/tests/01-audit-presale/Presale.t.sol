// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/Presale.sol";

contract Refunder {
    Presale internal p;
    uint256 internal rounds;

    constructor(Presale p_) payable {
        p = p_;
        p.buy{value: msg.value}();
    }

    function go() external {
        p.refund();
    }

    receive() external payable {
        if (rounds++ < 3) {
            try p.refund() {} catch {}
        }
    }
}

contract ClosedTreasury {
    bool public open;

    function setOpen(bool v) external {
        open = v;
    }

    receive() external payable {
        require(open);
    }
}

contract PresaleTest is UnitTest {
    Presale internal p;
    address internal treasury = who("treasury");
    address internal a = who("a");
    address internal b = who("b");

    // 최소 5 ETH, 최대 10 ETH, 1,000초, 1 ETH 에 200 개
    function setUp() public {
        vmx.warp(1_000);
        p = new Presale(treasury, 5 ether, 10 ether, 1_000, 200);
        vm.deal(a, 100 ether);
        vm.deal(b, 100 ether);
    }

    function _buy(address x, uint256 n) internal {
        vm.prank(x);
        p.buy{value: n}();
    }

    function _end() internal {
        vmx.warp(2_000);
    }

    // ---------- 원래 되던 기능 ----------

    function test_Keep_NormalSale() public {
        _buy(a, 6 ether);
        vm.expectRevert(Presale.NotClosed.selector);
        p.finalize();
        _end();
        vm.expectRevert(Presale.Closed.selector);
        _buy(a, 1 ether);
        p.finalize();
        assertEq(treasury.balance, 6 ether, unicode"모금액");
        vm.prank(a);
        p.claim();
        assertEq(p.tokensOf(a), 1_200, unicode"토큰");
        vm.expectRevert(Presale.AlreadyFinalized.selector);
        p.finalize();
    }

    function test_Keep_NormalRefund() public {
        _buy(a, 1 ether);
        _buy(b, 2 ether);
        _end();
        vm.expectRevert(Presale.SoftCapNotMet.selector);
        p.finalize();
        vm.prank(a);
        p.refund();
        vm.prank(b);
        p.refund();
        assertEq(a.balance + b.balance, 200 ether, unicode"모두 돌려받는다");
        vm.expectRevert(Presale.NothingToRefund.selector);
        vm.prank(a);
        p.refund();
    }

    function test_Keep_NoRefundAfterSuccess() public {
        _buy(a, 5 ether);
        _end();
        vm.expectRevert(Presale.SoftCapMet.selector);
        vm.prank(a);
        p.refund();
    }

    function test_Keep_OwnerChangesTreasury() public {
        p.setTreasury(b);
        assertEq(p.treasury(), b, unicode"소유자는 바꿀 수 있다");
        vm.expectRevert(Presale.ZeroAddress.selector);
        p.setTreasury(address(0));
    }

    // ---------- 명세와의 어긋남 ----------

    function test_Finding_TreasuryAuthority() public {
        vm.expectRevert(Presale.NotOwner.selector);
        vm.prank(b);
        p.setTreasury(b);
        assertEq(p.treasury(), treasury, unicode"그대로");
    }

    function test_Finding_HardCapBoundary() public {
        _buy(a, 9 ether);
        vm.expectRevert(Presale.CapExceeded.selector);
        _buy(b, 1 ether + 1);
        _buy(b, 1 ether);
        assertEq(p.raised(), 10 ether, unicode"정확히 최대까지");
    }

    function test_Finding_SmallPayments() public {
        assertEq(p.tokensFor(0.5 ether), 100, unicode"반 개");
        assertEq(p.tokensFor(1.999 ether), 399, unicode"내림");
        _buy(a, 0.5 ether);
        _buy(b, 5 ether);
        _end();
        p.finalize();
        vm.prank(a);
        p.claim();
        assertEq(p.tokensOf(a), 100, unicode"적게 낸 사람도 받는다");
    }

    function test_Finding_TreasuryRejects() public {
        ClosedTreasury t = new ClosedTreasury();
        p.setTreasury(address(t));
        _buy(a, 6 ether);
        _end();
        vm.expectRevert(Presale.SendFailed.selector);
        p.finalize();
        assertFalse(p.finalized(), unicode"마감되지 않은 채로 남는다");
        t.setOpen(true);
        p.finalize();
        assertEq(address(t).balance, 6 ether, unicode"다시 부르면 된다");
    }

    function test_Finding_ClaimOnce() public {
        _buy(a, 6 ether);
        _end();
        p.finalize();
        vm.prank(a);
        p.claim();
        vm.expectRevert(Presale.NothingToClaim.selector);
        vm.prank(a);
        p.claim();
        assertEq(p.tokensOf(a), 1_200, unicode"한 번만");
    }

    function test_Finding_RefundReentry() public {
        vm.deal(address(this), 1 ether);
        _buy(a, 3 ether);
        Refunder r = new Refunder{value: 1 ether}(p);
        _end();
        r.go();
        assertEq(address(r).balance, 1 ether, unicode"낸 만큼만 돌려받는다");
        vm.prank(a);
        p.refund();
        assertEq(a.balance, 100 ether, unicode"다른 사람의 돈은 남아 있다");
    }
}
