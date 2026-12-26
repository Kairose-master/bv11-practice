// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice 바깥 운송사의 모양. 우리가 바꿀 수 없다. 고치지 않는다.
///         code 0 = 접수됨(예정일 없음), 1 = 예정일 배정됨, 그 밖 = 운송사 안쪽 사정
///         서비스가 멈추면 호출이 되돌려진다.
interface ICarrier {
    function track(bytes32 ref) external view returns (uint256 code, uint256 eta);
}
