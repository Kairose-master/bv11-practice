// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/SharedLock.sol";

contract Intruder {
    enum Try {
        None,
        Withdraw,
        Move,
        Deposit,
        Price,
        Refuse
    }

    SharedLock internal s;
    Try public plan;
    bool public broke;
    address public friend = address(0xF1);

    constructor(SharedLock s_) payable {
        s = s_;
    }

    function join() external {
        s.deposit{value: address(this).balance}();
    }

    function go(Try p, uint256 shares) external {
        plan = p;
        s.withdraw(shares);
    }

    receive() external payable {
        if (plan == Try.Withdraw) {
            try s.withdraw(1) {
                broke = true;
            } catch {}
        } else if (plan == Try.Move) {
            try s.move(friend, 1) {
                broke = true;
            } catch {}
        } else if (plan == Try.Deposit) {
            try s.deposit{value: 1}() {
                broke = true;
            } catch {}
        } else if (plan == Try.Price) {
            try s.price() {
                broke = true;
            } catch {}
        } else if (plan == Try.Refuse) {
            revert();
        }
    }
}

contract SharedLockTest is UnitTest {
    SharedLock internal s;
    Intruder internal x;
    address internal a = who("a");
    address internal b = who("b");

    function setUp() public {
        s = new SharedLock();
        vm.deal(address(this), 1_000);
        x = new Intruder{value: 100}(s);
        vm.deal(a, 1_000);
        vm.deal(b, 1_000);
    }

    function _deposit(address by, uint256 n) internal returns (uint256) {
        vm.prank(by);
        return s.deposit{value: n}();
    }

    function _attack(Intruder.Try t) internal {
        _deposit(a, 900);
        x.join();
        x.go(t, 50);
        assertFalse(x.broke(), unicode"받는 도중에는 아무것도 할 수 없다");
        assertEq(address(x).balance, 50, unicode"정한 만큼만 받는다");
        assertEq(s.sharesOf(address(x)), 50, unicode"남은 몫");
        assertEq(s.sharesOf(address(0xF1)), 0, unicode"옮겨진 몫은 없다");
        assertFalse(s.locked(), unicode"끝나면 풀린다");
    }

    function test_Deposit_SharesFollowValue() public {
        assertEq(_deposit(a, 100), 100, unicode"처음은 1:1");
        vm.deal(address(s), 200);
        assertEq(_deposit(b, 100), 50, unicode"값이 두 배가 됐으므로 절반");
        assertEq(s.price(), 2e18, unicode"가격은 그대로");
        vm.expectRevert(SharedLock.ZeroAmount.selector);
        _deposit(a, 0);
    }

    function test_Withdraw_PaysAndUnlocks() public {
        _deposit(a, 100);
        vm.prank(a);
        assertEq(s.withdraw(40), 40, unicode"금액");
        vm.prank(a);
        s.withdraw(60);
        assertEq(a.balance, 1_000, unicode"모두 찾았다");
        assertEq(s.price(), 1e18, unicode"비면 1");
    }

    function test_Withdraw_NeedsShares() public {
        _deposit(a, 100);
        vm.expectRevert(SharedLock.NotEnough.selector);
        vm.prank(a);
        s.withdraw(101);
        vm.expectRevert(SharedLock.NotEnough.selector);
        vm.prank(b);
        s.withdraw(0);
    }

    function test_Move_Works() public {
        _deposit(a, 100);
        vm.prank(a);
        s.move(b, 30);
        assertEq(s.sharesOf(b), 30, unicode"옮겨졌다");
        vm.expectRevert(SharedLock.NotEnough.selector);
        vm.prank(a);
        s.move(b, 71);
    }

    function test_Attack_WithdrawAgain() public {
        _attack(Intruder.Try.Withdraw);
    }

    function test_Attack_MoveSideDoor() public {
        _attack(Intruder.Try.Move);
    }

    function test_Attack_DepositInside() public {
        _attack(Intruder.Try.Deposit);
    }

    function test_Attack_ReadPriceInside() public {
        _attack(Intruder.Try.Price);
    }

    function test_FailedSend_KeepsShares() public {
        x.join();
        vm.expectRevert(SharedLock.SendFailed.selector);
        x.go(Intruder.Try.Refuse, 50);
        assertEq(s.sharesOf(address(x)), 100, unicode"몫은 그대로");
        assertFalse(s.locked(), unicode"잠금도 되돌려진다");
        x.go(Intruder.Try.None, 100);
        assertEq(address(x).balance, 100, unicode"나중에 찾을 수 있다");
    }
}
