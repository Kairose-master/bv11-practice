// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Eta, EtaKind, IShipDate} from "../src/ShipDate.sol";
import {ICarrier} from "../src/ICarrier.sol";
import {Notice, OrderNotice} from "../src/OrderNotice.sol";
import {CarrierAdapter} from "../src/CarrierAdapter.sol";

interface Clock {
    function warp(uint256 newTimestamp) external;
}

/// 정책 테스트용 대역. 운송사를 모른다.
contract FixedDate is IShipDate {
    Eta internal eta;

    function set(EtaKind kind, uint256 date) external {
        eta = Eta(kind, date);
    }

    function etaOf(uint256) external view returns (Eta memory) {
        return eta;
    }
}

/// 연동 테스트용 가짜 운송사
contract FakeCarrier is ICarrier {
    mapping(bytes32 => uint256[2]) internal rows;
    bool internal down;

    function set(uint256 orderId, uint256 code, uint256 eta) external {
        rows[keccak256(abi.encode("order", orderId))] = [code, eta];
    }

    function stop() external {
        down = true;
    }

    function track(bytes32 ref) external view returns (uint256, uint256) {
        require(!down, "carrier down");
        return (rows[ref][0], rows[ref][1]);
    }
}

contract ShipDateBoundaryTest is MiniTest {
    uint256 internal constant TODAY = 1_700_000_000;

    FixedDate internal fixedDate;
    OrderNotice internal notice;
    FakeCarrier internal carrier;
    CarrierAdapter internal adapter;

    function setUp() public {
        Clock(address(vm)).warp(TODAY);
        fixedDate = new FixedDate();
        notice = new OrderNotice(fixedDate);
        carrier = new FakeCarrier();
        adapter = new CarrierAdapter(carrier);
    }

    function _notice(Notice want, uint256 wantDate, OrderNotice target, string memory why) internal view {
        (Notice got, uint256 date) = target.noticeOf(7);
        assertEq(uint256(got), uint256(want), why);
        assertEq(date, wantDate, why);
    }

    function _eta(uint256 orderId, EtaKind want, uint256 wantDate, string memory why) internal view {
        Eta memory got = adapter.etaOf(orderId);
        assertEq(uint256(got.kind), uint256(want), why);
        assertEq(got.date, wantDate, why);
    }

    // ---------- 정책: 대역만 쓴다 ----------

    function test_Policy_ShowsDate() public {
        fixedDate.set(EtaKind.Ready, TODAY + 1 days);
        _notice(Notice.ShowDate, TODAY + 1 days, notice, unicode"앞날의 예정일");
    }

    function test_Policy_LateBoundary() public {
        fixedDate.set(EtaKind.Ready, TODAY);
        _notice(Notice.ShowDate, TODAY, notice, unicode"예정 시각과 같으면 아직 늦지 않았다");
        fixedDate.set(EtaKind.Ready, TODAY - 1);
        _notice(Notice.Late, TODAY - 1, notice, unicode"1초라도 지나면 늦었다고 알린다");
    }

    function test_Policy_SeparatesWaitingFromOutage() public {
        fixedDate.set(EtaKind.NotYet, 0);
        _notice(Notice.WaitForDate, 0, notice, unicode"미정은 기다리는 상태다");
        fixedDate.set(EtaKind.Unavailable, 0);
        _notice(Notice.TryAgain, 0, notice, unicode"알 수 없음은 다시 확인할 상태다");
    }

    // ---------- 연동: 가짜 운송사의 답을 옮긴다 ----------

    function test_Adapter_RefFormat() public view {
        assertEq(adapter.refOf(7), keccak256(abi.encode("order", uint256(7))), unicode"참조 번호 공식");
    }

    function test_Adapter_Ready() public {
        carrier.set(7, 1, TODAY + 5);
        _eta(7, EtaKind.Ready, TODAY + 5, unicode"배정된 날짜를 옮긴다");
    }

    function test_Adapter_AcceptedIsNotYet() public {
        carrier.set(7, 0, 12345);
        _eta(7, EtaKind.NotYet, 0, unicode"접수만 된 주문의 날짜 칸은 버린다");
    }

    function test_Adapter_MissingDateIsNotNormal() public {
        carrier.set(7, 1, 0);
        _eta(7, EtaKind.Unavailable, 0, unicode"배정됐다면서 날짜가 없으면 깨진 응답이다");
    }

    function test_Adapter_UnknownCodeIsUnavailable() public {
        carrier.set(7, 9, TODAY + 5);
        _eta(7, EtaKind.Unavailable, 0, unicode"모르는 코드는 추측하지 않는다");
        carrier.set(7, 2, TODAY + 5);
        _eta(7, EtaKind.Unavailable, 0, unicode"모르는 코드는 추측하지 않는다");
    }

    function test_Adapter_OutageDoesNotRevert() public {
        carrier.stop();
        _eta(7, EtaKind.Unavailable, 0, unicode"운송사가 멈춰도 되돌리지 않는다");
    }

    // ---------- 조립 ----------

    function test_Wired_EndToEnd() public {
        OrderNotice wired = new OrderNotice(adapter);
        carrier.set(7, 1, TODAY + 9);
        _notice(Notice.ShowDate, TODAY + 9, wired, unicode"날짜가 화면까지 간다");
        carrier.set(7, 0, 0);
        _notice(Notice.WaitForDate, 0, wired, unicode"미정");
        carrier.stop();
        _notice(Notice.TryAgain, 0, wired, unicode"운송사 중단");
    }
}
