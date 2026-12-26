// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice 주문 쪽이 소유하는 조회 계약. 고치지 않는다.
///         운송사의 이름, 상태 코드, 참조 번호는 여기에 나오지 않는다.
enum EtaKind {
    Ready, // 예정일이 있다. date 는 0 이 아니다
    NotYet, // 아직 예정일이 나오지 않았다. date 는 0
    Unavailable // 지금은 알 수 없다. date 는 0
}

struct Eta {
    EtaKind kind;
    uint256 date;
}

interface IShipDate {
    /// 되돌리지 않는다. 알 수 없으면 Unavailable 로 답한다.
    function etaOf(uint256 orderId) external view returns (Eta memory);
}
