// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title FeeCalc — EIP-1559 수수료 계산 (2주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         금액 단위는 모두 wei, 가스 가격은 가스 1 당 wei 다.
contract FeeCalc {
    uint256 public constant TRANSFER_GAS = 21_000;

    error MaxFeeBelowBaseFee(uint256 maxFee, uint256 baseFee);
    error PriorityAboveMaxFee(uint256 maxPriorityFee, uint256 maxFee);
    error GasUsedOverLimit(uint256 gasUsed, uint256 gasLimit);

    /// TODO: 블록 제안자에게 가는 가스 1 당 팁. 상한과 거부 조건은 README 를 따른다.
    function priorityFeePerGas(uint256 baseFee, uint256 maxFee, uint256 maxPriorityFee) public pure returns (uint256) {
        revert("TODO: priorityFeePerGas");
    }

    /// TODO: 실제로 내는 가스 1 당 가격 = baseFee + 팁.
    function effectiveGasPrice(uint256 baseFee, uint256 maxFee, uint256 maxPriorityFee) public pure returns (uint256) {
        revert("TODO: effectiveGasPrice");
    }

    /// TODO: 거래 하나의 수수료를 소각분(burned)과 팁(tip)으로 나눠 계산한다. total = burned + tip.
    function txFee(uint256 gasUsed, uint256 gasLimit, uint256 baseFee, uint256 maxFee, uint256 maxPriorityFee)
        external
        pure
        returns (uint256 total, uint256 burned, uint256 tip)
    {
        revert("TODO: txFee");
    }

    /// TODO: 거래를 보내기 전에 계정이 감당할 수 있어야 하는 최대 수수료.
    function maxCharge(uint256 gasLimit, uint256 maxFee) external pure returns (uint256) {
        revert("TODO: maxCharge");
    }
}
