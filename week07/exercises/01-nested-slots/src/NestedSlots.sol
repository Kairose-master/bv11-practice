// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title NestedSlots — 중첩 매핑·구조체·배열 슬롯 계산 (7주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         이 컨트랙트에는 상태 변수가 없다. 다른 컨트랙트의 슬롯 위치를 "계산"만 한다.
contract NestedSlots {
    error BadField(uint256 fieldIndex);
    error BadRange(uint256 byteOffset, uint256 sizeBytes);

    /// TODO: mapping(address => mapping(address => uint256)) 이 baseSlot 에 있을 때 m[outer][inner] 의 슬롯.
    function nestedSlot(address outer, address inner, uint256 baseSlot) external pure returns (bytes32) {
        revert("TODO: nestedSlot");
    }

    /// TODO: mapping(uint256 => mapping(address => uint256)) 이 baseSlot 에 있을 때 m[id][account] 의 슬롯.
    function nestedSlotById(uint256 id, address account, uint256 baseSlot) external pure returns (bytes32) {
        revert("TODO: nestedSlotById");
    }

    /// TODO: README 의 구조체 Position 에서 fieldIndex 번째 필드의 위치.
    ///       slotOffset 은 구조체 첫 슬롯에서 몇 번째 슬롯인지, byteOffset 은 그 슬롯 안에서 시작하는 바이트(하위부터 0),
    ///       sizeBytes 는 필드 크기다. fieldIndex 가 4 보다 크면 BadField.
    function positionField(uint256 fieldIndex)
        public
        pure
        returns (uint256 slotOffset, uint256 byteOffset, uint256 sizeBytes)
    {
        revert("TODO: positionField");
    }

    /// TODO: mapping(address => Position) 이 baseSlot 에 있을 때
    ///       m[key] 의 fieldIndex 번째 필드가 놓인 슬롯과 슬롯 안 위치.
    function mappingStructField(address key, uint256 baseSlot, uint256 fieldIndex)
        external
        pure
        returns (bytes32 slot, uint256 byteOffset, uint256 sizeBytes)
    {
        revert("TODO: mappingStructField");
    }

    /// TODO: Position[] 이 baseSlot 에 있을 때
    ///       index 번째 원소의 fieldIndex 번째 필드가 놓인 슬롯과 슬롯 안 위치.
    function structArrayField(uint256 baseSlot, uint256 index, uint256 fieldIndex)
        external
        pure
        returns (bytes32 slot, uint256 byteOffset, uint256 sizeBytes)
    {
        revert("TODO: structArrayField");
    }

    /// TODO: mapping(uint256 => uint256[]) 이 baseSlot 에 있을 때 m[key] 의 길이가 놓인 슬롯.
    function mappingArrayLengthSlot(uint256 key, uint256 baseSlot) public pure returns (bytes32) {
        revert("TODO: mappingArrayLengthSlot");
    }

    /// TODO: 같은 매핑에서 m[key][index] 가 놓인 슬롯.
    function mappingArrayElementSlot(uint256 key, uint256 baseSlot, uint256 index) external pure returns (bytes32) {
        revert("TODO: mappingArrayElementSlot");
    }

    /// TODO: 슬롯 값 word 에서 byteOffset 바이트부터 sizeBytes 바이트를 정수로 꺼낸다(하위 바이트가 0).
    ///       sizeBytes 가 0 이거나 byteOffset + sizeBytes 가 32 를 넘으면 BadRange.
    function extract(bytes32 word, uint256 byteOffset, uint256 sizeBytes) external pure returns (uint256) {
        revert("TODO: extract");
    }
}
