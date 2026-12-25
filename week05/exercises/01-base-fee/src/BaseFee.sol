// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title BaseFee — 다음 블록 기본 수수료 (5주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         기본 수수료 단위는 가스 1 당 wei 다.
contract BaseFee {
    uint256 public constant ELASTICITY_MULTIPLIER = 2;
    uint256 public constant BASE_FEE_MAX_CHANGE_DENOMINATOR = 8;

    error ZeroGasTarget(uint256 gasLimit);
    error GasUsedOverLimit(uint256 gasUsed, uint256 gasLimit);

    /// TODO: 블록의 목표 가스. 가스 한도를 ELASTICITY_MULTIPLIER 로 나눈 값이다.
    function gasTarget(uint256 gasLimit) public pure returns (uint256) {
        revert("TODO: gasTarget");
    }

    /// TODO: 직전 블록의 기본 수수료, 사용 가스, 가스 한도로 다음 블록의 기본 수수료를 계산한다.
    function nextBaseFee(uint256 parentBaseFee, uint256 parentGasUsed, uint256 parentGasLimit)
        public
        pure
        returns (uint256)
    {
        revert("TODO: nextBaseFee");
    }

    /// TODO: 가스 한도가 같은 블록이 gasUsed 순서대로 이어질 때, 마지막 블록 다음의 기본 수수료.
    ///       gasUsed 가 비어 있으면 baseFee 를 그대로 돌려준다.
    function afterBlocks(uint256 baseFee, uint256 gasLimit, uint256[] calldata gasUsed)
        external
        pure
        returns (uint256)
    {
        revert("TODO: afterBlocks");
    }
}
