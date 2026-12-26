// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Eta, EtaKind, IShipDate} from "./ShipDate.sol";
import {ICarrier} from "./ICarrier.sol";

/// @title CarrierAdapter — 운송사의 말을 주문의 말로 옮기는 곳 (12주차 05)
/// @notice 운송사의 코드 값은 이 파일 밖으로 나가지 않는다. 생성자와 함수 이름, 반환 타입은 고치지 않는다.
contract CarrierAdapter is IShipDate {
    ICarrier public immutable carrier;

    constructor(ICarrier carrier_) {
        carrier = carrier_;
    }

    /// TODO: 운송사에 넘길 참조 번호.
    function refOf(uint256 orderId) public pure returns (bytes32) {
        revert("TODO: refOf");
    }

    /// TODO: 운송사에 묻고 답을 Eta 로 옮긴다. 되돌리지 않는다.
    function etaOf(uint256 orderId) external view returns (Eta memory) {
        revert("TODO: etaOf");
    }
}
