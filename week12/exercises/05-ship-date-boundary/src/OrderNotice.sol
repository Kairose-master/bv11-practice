// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Eta, EtaKind, IShipDate} from "./ShipDate.sol";

enum Notice {
    ShowDate, // 예정일을 보여 준다
    Late, // 예정일이 지났다고 알린다
    WaitForDate, // 예정일이 나오면 알려 준다고 안내한다
    TryAgain // 잠시 뒤 다시 확인하라고 안내한다
}

/// @title OrderNotice — 주문 화면의 안내 정책 (12주차 05)
/// @notice ICarrier 를 import 하지 않는다. 생성자와 함수 이름, 반환 타입은 고치지 않는다.
contract OrderNotice {
    IShipDate public immutable source;

    constructor(IShipDate source_) {
        source = source_;
    }

    /// TODO: 조회 결과를 안내 종류로 바꾼다. 보여 줄 날짜가 없으면 date 는 0.
    function noticeOf(uint256 orderId) external view returns (Notice notice, uint256 date) {
        revert("TODO: noticeOf");
    }
}
