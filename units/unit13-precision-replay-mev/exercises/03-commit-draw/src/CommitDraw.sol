// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title CommitDraw — 커밋과 공개로 뽑기 (13단원 03)
contract CommitDraw {
    uint256 public constant STAKE = 1 ether;

    uint256 public immutable commitEnd;
    uint256 public immutable revealEnd;
    mapping(address => bytes32) public commitOf;
    mapping(address => bool) public revealed;
    mapping(address => bool) public refunded;
    mapping(address => uint256) public claimable;
    address[] public revealers;
    uint256 public joined;
    bytes32 public seed;
    address public winner;

    error WrongPhase();
    error WrongStake();
    error AlreadyJoined();
    error NothingToReveal();
    error WrongReveal();
    error AlreadyDrawn();
    error NobodyRevealed();
    error NothingToRefund();
    error SendFailed();

    constructor(uint256 commitTime, uint256 revealTime) {
        commitEnd = block.timestamp + commitTime;
        revealEnd = commitEnd + revealTime;
    }

    /// 공개한 사람 수. 완성되어 있다.
    function revealedCount() external view returns (uint256) {
        return revealers.length;
    }

    /// TODO: 해시와 보증금을 낸다.
    function commit(bytes32 hash) external payable {
        revert("TODO: commit");
    }

    /// TODO: 비밀을 공개한다.
    function reveal(bytes32 secret) external {
        revert("TODO: reveal");
    }

    /// TODO: 당첨자를 정한다. 누구나 부른다.
    function draw() external {
        revert("TODO: draw");
    }

    /// TODO: 공개한 사람이 보증금을 돌려받는다.
    function refund() external {
        revert("TODO: refund");
    }

    /// TODO: 당첨자가 상금을 받는다.
    function claimPrize() external {
        revert("TODO: claimPrize");
    }

    /// 완성된 함수. 호출자에게 보낸다.
    function _send(uint256 amount) internal {
        (bool ok,) = msg.sender.call{value: amount}("");
        if (!ok) revert SendFailed();
    }
}
