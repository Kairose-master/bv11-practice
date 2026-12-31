// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title CheckpointVote — 지분 투표와 최종성 (3단원 02)
contract CheckpointVote {
    struct Ballot {
        bool cast;
        uint64 source;
        bytes32 root;
    }

    uint256 public immutable totalStake;
    mapping(address => uint256) public stakeOf;
    mapping(address => mapping(uint64 => Ballot)) public ballotOf;
    mapping(bytes32 => uint256) public tally;
    mapping(uint64 => bool) public isJustified;
    mapping(uint64 => bytes32) public rootOf;
    uint64 public lastFinalized;

    error NoStake();
    error BadLink();
    error SourceNotJustified();
    error AlreadyVoted();

    event Slashed(address indexed validator, uint256 stake);

    constructor(address[] memory validators, uint256[] memory stakes) {
        uint256 sum;
        for (uint256 i = 0; i < validators.length; i++) {
            stakeOf[validators[i]] = stakes[i];
            sum += stakes[i];
        }
        totalStake = sum;
        isJustified[0] = true;
    }

    /// TODO: 연결 하나를 가리키는 값.
    function linkId(uint64 source, uint64 target, bytes32 root) public pure returns (bytes32) {
        revert("TODO: linkId");
    }

    /// TODO: 문제 설명의 여섯 단계를 순서대로 옮긴다.
    function vote(uint64 source, uint64 target, bytes32 root) external {
        revert("TODO: vote");
    }
}
