// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/FlashLender.sol";

contract Borrower is IFlashBorrower {
    enum Mode {
        Good,
        NoFee,
        SideDeposit,
        SideWithdraw,
        Nested,
        WrongAnswer
    }

    FlashLender internal l;
    Mode public mode;
    bytes32 public seen;

    constructor(FlashLender l_) payable {
        l = l_;
    }

    function set(Mode m) external {
        mode = m;
    }

    function stakeFirst(uint256 n) external {
        l.deposit{value: n}();
    }

    function cashOut() external {
        l.withdraw(l.depositOf(address(this)));
    }

    function onFlashLoan(address initiator, uint256 amount, uint256 fee, bytes calldata data)
        external
        payable
        returns (bytes32)
    {
        seen = keccak256(abi.encode(initiator, amount, msg.value, fee, data));
        if (mode == Mode.SideDeposit) {
            l.deposit{value: amount + fee}();
            return l.MAGIC();
        }
        if (mode == Mode.SideWithdraw) l.withdraw(1);
        if (mode == Mode.Nested) l.flash(this, 1, "");
        (bool ok,) = address(l).call{value: mode == Mode.NoFee ? amount : amount + fee}("");
        require(ok);
        return mode == Mode.WrongAnswer ? bytes32(0) : l.MAGIC();
    }

    receive() external payable {}
}

contract FlashLenderTest is UnitTest {
    FlashLender internal l;
    Borrower internal b;
    address internal lp = who("lp");

    function setUp() public {
        l = new FlashLender();
        vm.deal(address(this), 1 ether);
        b = new Borrower{value: 1 ether}(l);
        vm.deal(lp, 100 ether);
    }

    function _pool() internal {
        vm.prank(lp);
        l.deposit{value: 100 ether}();
    }

    function test_Fee_RoundsUp() public view {
        assertEq(l.feeFor(10_000), 9, unicode"정확히 9");
        assertEq(l.feeFor(1), 1, unicode"아주 작아도 1");
        assertEq(l.feeFor(10_001), 10, unicode"올림");
    }

    function test_DepositWithdraw_Basics() public {
        _pool();
        assertEq(l.totalDeposits(), 100 ether, unicode"예치 합");
        vm.prank(lp);
        l.withdraw(40 ether);
        assertEq(lp.balance, 40 ether, unicode"찾은 돈");
        vm.expectRevert(FlashLender.TooMuch.selector);
        vm.prank(lp);
        l.withdraw(61 ether);
    }

    function test_Flash_LendsAllAndEarnsFee() public {
        _pool();
        vm.prank(who("user"));
        l.flash(b, 100 ether, "memo");
        uint256 fee = 0.09 ether;
        assertEq(
            b.seen(),
            keccak256(abi.encode(who("user"), uint256(100 ether), uint256(100 ether), fee, bytes("memo"))),
            unicode"콜백에 넘긴 값"
        );
        assertEq(address(l).balance, 100.09 ether, unicode"원금과 수수료");
        assertEq(l.feesEarned(), fee, unicode"번 수수료");
        assertFalse(l.locked(), unicode"잠금이 풀린다");
        l.flash(b, 1 ether, "");
    }

    function test_Flash_MustReturnFee() public {
        _pool();
        b.set(Borrower.Mode.NoFee);
        vm.expectRevert(FlashLender.NotRepaid.selector);
        l.flash(b, 10 ether, "");
        assertEq(address(l).balance, 100 ether, unicode"없던 일이 된다");
    }

    function test_Flash_DepositIsNotRepayment() public {
        _pool();
        b.set(Borrower.Mode.SideDeposit);
        vm.expectRevert(FlashLender.Locked.selector);
        l.flash(b, 100 ether, "");
        assertEq(l.depositOf(address(b)), 0, unicode"예금이 생기지 않는다");
        assertEq(l.totalDeposits(), 100 ether, unicode"예치 합은 그대로");
    }

    function test_Flash_NoWithdrawInside() public {
        _pool();
        b.stakeFirst(0.5 ether);
        b.set(Borrower.Mode.SideWithdraw);
        vm.expectRevert(FlashLender.Locked.selector);
        l.flash(b, 10 ether, "");
        b.cashOut();
        assertEq(address(b).balance, 1 ether, unicode"대출이 끝나면 찾을 수 있다");
    }

    function test_Flash_NoNestedLoan() public {
        _pool();
        b.set(Borrower.Mode.Nested);
        vm.expectRevert(FlashLender.Locked.selector);
        l.flash(b, 10 ether, "");
    }

    function test_Flash_ReceiverMustConsent() public {
        _pool();
        b.set(Borrower.Mode.WrongAnswer);
        vm.expectRevert(FlashLender.BadCallback.selector);
        l.flash(b, 10 ether, "");
    }

    function test_Flash_AmountRange() public {
        _pool();
        vm.expectRevert(FlashLender.BadAmount.selector);
        l.flash(b, 0, "");
        vm.expectRevert(FlashLender.BadAmount.selector);
        l.flash(b, 100 ether + 1, "");
    }
}
