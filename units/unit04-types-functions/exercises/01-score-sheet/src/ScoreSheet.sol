// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ScoreSheet — 작은 타입으로 담는 점수표 (4단원 01)
contract ScoreSheet {
    struct Entry {
        bool recorded;
        uint8 score;
    }

    mapping(address => Entry) public entries;
    uint256 public total;
    uint256 public count;

    error ScoreOutOfRange();
    error DeltaOutOfRange();
    error NotRecorded();
    error NoScores();

    /// TODO: 점수를 적거나 고친다.
    function record(address student, uint256 raw) external {
        revert("TODO: record");
    }

    /// TODO: 점수를 delta 만큼 옮기되 0 과 100 을 넘지 않게 한다.
    function adjust(address student, int256 delta) external returns (uint8 updated) {
        revert("TODO: adjust");
    }

    /// TODO: 평균 x 100. 내림한다.
    function averageX100() external view returns (uint256) {
        revert("TODO: averageX100");
    }

    /// TODO: 점수를 글자로 바꾼다.
    function letter(uint256 score) external pure returns (bytes1) {
        revert("TODO: letter");
    }
}
