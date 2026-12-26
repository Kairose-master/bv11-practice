// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {MarketLedger} from "../src/MarketLedger.sol";

contract MarketLedgerTest is MiniTest {
    event CouponMoved(address indexed from, address indexed to, uint256 amount);
    event SeatMoved(address indexed from, address indexed to, uint256 indexed seat);

    address internal constant SEOYUN = address(uint160(uint256(keccak256("bv11.week12.seoyun"))));
    address internal constant DOHYUN = address(uint160(uint256(keccak256("bv11.week12.dohyun"))));

    MarketLedger internal m;

    function setUp() public {
        m = new MarketLedger();
    }

    function _coupons() internal {
        m.issueCoupon(SEOYUN, 30);
        m.issueCoupon(DOHYUN, 30);
    }

    function test_IssueCoupon_WritesRowAndSupply() public {
        vm.expectEmit(true, true, false, true, address(m));
        emit CouponMoved(address(0), SEOYUN, 30);
        m.issueCoupon(SEOYUN, 30);
        m.issueCoupon(SEOYUN, 5);
        assertEq(m.couponOf(SEOYUN), 35, unicode"받는 줄에 더해진다");
        assertEq(m.couponSupply(), 35, unicode"발행량도 같이 는다");
    }

    function test_IssueCoupon_OnlyIssuer() public {
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.NotIssuer.selector, SEOYUN));
        vm.prank(SEOYUN);
        m.issueCoupon(SEOYUN, 1);
    }

    function test_IssueCoupon_RejectsZeroAddress() public {
        vm.expectRevert(MarketLedger.ZeroAddress.selector);
        m.issueCoupon(address(0), 1);
    }

    function test_SendCoupon_MovesBetweenRows() public {
        _coupons();
        vm.expectEmit(true, true, false, true, address(m));
        emit CouponMoved(SEOYUN, DOHYUN, 30);
        vm.prank(SEOYUN);
        m.sendCoupon(DOHYUN, 30);
        assertEq(m.couponOf(SEOYUN), 0, unicode"가진 만큼 전부 보낼 수 있다");
        assertEq(m.couponOf(DOHYUN), 60, unicode"받는 줄이 는다");
        assertEq(m.couponSupply(), 60, unicode"보내기는 발행량을 바꾸지 않는다");
    }

    function test_SendCoupon_SwapLeavesSameLedger() public {
        _coupons();
        vm.prank(SEOYUN);
        m.sendCoupon(DOHYUN, 10);
        vm.prank(DOHYUN);
        m.sendCoupon(SEOYUN, 10);
        assertEq(m.couponOf(SEOYUN), 30, unicode"같은 수량을 맞바꾸면 그대로다");
        assertEq(m.couponOf(DOHYUN), 30, unicode"같은 수량을 맞바꾸면 그대로다");
    }

    function test_SendCoupon_ToSelfKeepsBalance() public {
        _coupons();
        vm.prank(SEOYUN);
        m.sendCoupon(SEOYUN, 10);
        assertEq(m.couponOf(SEOYUN), 30, unicode"자기에게 보내도 늘지 않는다");
    }

    function test_SendCoupon_RevertsWhenShort() public {
        _coupons();
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.NotEnoughCoupons.selector, uint256(30), uint256(31)));
        vm.prank(SEOYUN);
        m.sendCoupon(DOHYUN, 31);
    }

    function test_SendCoupon_RejectsZeroAddress() public {
        _coupons();
        vm.expectRevert(MarketLedger.ZeroAddress.selector);
        vm.prank(SEOYUN);
        m.sendCoupon(address(0), 1);
    }

    function test_IssueSeat_WritesOwner() public {
        vm.expectEmit(true, true, true, true, address(m));
        emit SeatMoved(address(0), SEOYUN, 7);
        m.issueSeat(SEOYUN, 7);
        assertEq(m.seatOwner(7), SEOYUN, unicode"7번의 주인");
        assertEq(m.seatOwner(12), address(0), unicode"다른 번호는 그대로다");
    }

    function test_IssueSeat_OnlyIssuer() public {
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.NotIssuer.selector, SEOYUN));
        vm.prank(SEOYUN);
        m.issueSeat(SEOYUN, 7);
    }

    function test_IssueSeat_RejectsTakenSeat() public {
        m.issueSeat(SEOYUN, 7);
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.SeatTaken.selector, uint256(7)));
        m.issueSeat(DOHYUN, 7);
        assertEq(m.seatOwner(7), SEOYUN, unicode"주인이 바뀌지 않는다");
    }

    function test_SendSeat_SwapChangesLedger() public {
        m.issueSeat(SEOYUN, 7);
        m.issueSeat(DOHYUN, 12);
        vm.expectEmit(true, true, true, true, address(m));
        emit SeatMoved(SEOYUN, DOHYUN, 7);
        vm.prank(SEOYUN);
        m.sendSeat(DOHYUN, 7);
        vm.prank(DOHYUN);
        m.sendSeat(SEOYUN, 12);
        assertEq(m.seatOwner(7), DOHYUN, unicode"맞바꾸면 앉는 자리가 바뀐다");
        assertEq(m.seatOwner(12), SEOYUN, unicode"맞바꾸면 앉는 자리가 바뀐다");
    }

    function test_SendSeat_OnlySeatOwner() public {
        m.issueSeat(SEOYUN, 7);
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.NotSeatOwner.selector, DOHYUN, uint256(7)));
        vm.prank(DOHYUN);
        m.sendSeat(DOHYUN, 7);
        // 발행자도 남의 좌석은 옮길 수 없다
        vm.expectRevert(abi.encodeWithSelector(MarketLedger.NotSeatOwner.selector, address(this), uint256(7)));
        m.sendSeat(DOHYUN, 7);
    }

    function test_SendSeat_RejectsZeroAddress() public {
        m.issueSeat(SEOYUN, 7);
        vm.expectRevert(MarketLedger.ZeroAddress.selector);
        vm.prank(SEOYUN);
        m.sendSeat(address(0), 7);
    }
}
