// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title BlobFee — 초과 블롭 가스와 블롭 수수료 (9주차 03)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류와 이벤트 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract BlobFee {
    /// 블롭 하나가 쓰는 블롭 가스 (2^17)
    uint256 public constant GAS_PER_BLOB = 131_072;
    /// 블록당 목표 3 블롭
    uint256 public constant TARGET_BLOB_GAS = 393_216;
    /// 블록당 최대 6 블롭
    uint256 public constant MAX_BLOB_GAS = 786_432;
    /// 블롭 가스 1 단위의 최저 가격 (wei)
    uint256 public constant MIN_BLOB_BASE_FEE = 1;
    /// 값이 클수록 가격이 천천히 움직인다
    uint256 public constant UPDATE_FRACTION = 3_338_477;

    error NoBlobs();
    error TooManyBlobs(uint256 blobCount);

    /// TODO: 부모 블록의 초과량과 사용량으로 이번 블록의 초과 블롭 가스를 구한다.
    function nextExcess(uint256 parentExcess, uint256 parentUsed) public pure returns (uint256) {
        revert("TODO: nextExcess");
    }

    /// TODO: factor × e^(numerator / denominator) 의 정수 근사.
    function fakeExponential(uint256 factor, uint256 numerator, uint256 denominator) public pure returns (uint256) {
        revert("TODO: fakeExponential");
    }

    /// TODO: 초과 블롭 가스가 excess 인 블록의 블롭 가스 1 단위 가격 (wei).
    function blobBaseFee(uint256 excess) public pure returns (uint256) {
        revert("TODO: blobBaseFee");
    }

    /// TODO: 초과 블롭 가스가 excess 인 블록에서 블롭 blobCount 개를 담은 거래가 내는 블롭 수수료 (wei).
    function blobFee(uint256 excess, uint256 blobCount) external pure returns (uint256) {
        revert("TODO: blobFee");
    }

    /// TODO: 초과량이 startExcess 인 블록부터 블록마다 blobCounts[i] 개를 담았을 때 그다음 블록의 초과량.
    function excessAfter(uint256 startExcess, uint256[] calldata blobCounts) external pure returns (uint256 excess) {
        revert("TODO: excessAfter");
    }
}
