// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SlotMath — 스토리지 슬롯 계산 (3주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         이 컨트랙트에는 상태 변수가 없다. 다른 컨트랙트의 슬롯 위치를 "계산"만 한다.
contract SlotMath {
    error BadElementSize(uint256 elemBytes);

    /// TODO: README 의 계약 X 에서 각 상태 변수의 (기준) 슬롯 번호.
    function layoutX() external pure returns (uint256 a, uint256 b, uint256 c, uint256 m, uint256 d, uint256 e) {
        revert("TODO: layoutX");
    }

    /// TODO: README 의 계약 Y 에서 각 상태 변수의 (기준) 슬롯 번호.
    function layoutY() external pure returns (uint256 a, uint256 b, uint256 c, uint256 m, uint256 d, uint256 e) {
        revert("TODO: layoutY");
    }

    /// TODO: 계약 Y 에서 C 가 자기 슬롯 안에서 시작하는 바이트 위치(하위 바이트부터 0).
    function cByteOffsetInY() external pure returns (uint256) {
        revert("TODO: cByteOffsetInY");
    }

    /// TODO: 연속으로 선언된 uint128 두 개(low 가 먼저 선언됨)가 들어간 슬롯 하나의 값.
    function packTwo(uint128 low, uint128 high) external pure returns (bytes32) {
        revert("TODO: packTwo");
    }

    /// TODO: 슬롯 값에서 먼저 선언된 uint128 을 꺼낸다.
    function lowHalf(bytes32 word) external pure returns (uint128) {
        revert("TODO: lowHalf");
    }

    /// TODO: 슬롯 값에서 나중에 선언된 uint128 을 꺼낸다.
    function highHalf(bytes32 word) external pure returns (uint128) {
        revert("TODO: highHalf");
    }

    /// TODO: mapping(uint256 => ...) 이 baseSlot 에 있을 때 key 의 값이 놓인 슬롯.
    function mappingSlot(uint256 key, uint256 baseSlot) external pure returns (bytes32) {
        revert("TODO: mappingSlot");
    }

    /// TODO: mapping(address => ...) 이 baseSlot 에 있을 때 key 의 값이 놓인 슬롯.
    function mappingSlotAddr(address key, uint256 baseSlot) external pure returns (bytes32) {
        revert("TODO: mappingSlotAddr");
    }

    /// TODO: 동적 배열이 baseSlot 에 있을 때 원소 저장 영역이 시작하는 슬롯.
    function arrayDataStart(uint256 baseSlot) public pure returns (bytes32) {
        revert("TODO: arrayDataStart");
    }

    /// TODO: 원소 하나가 슬롯 하나를 쓰는 동적 배열(uint256[] 등)에서 index 번째 원소의 슬롯.
    function arrayElementSlot(uint256 baseSlot, uint256 index) external pure returns (bytes32) {
        revert("TODO: arrayElementSlot");
    }

    /// TODO: 원소 크기가 elemBytes 바이트인 동적 배열에서 index 번째 원소의 슬롯과 슬롯 안 바이트 위치.
    function packedElement(uint256 baseSlot, uint256 index, uint256 elemBytes)
        external
        pure
        returns (bytes32 slot, uint256 byteOffset)
    {
        revert("TODO: packedElement");
    }
}
