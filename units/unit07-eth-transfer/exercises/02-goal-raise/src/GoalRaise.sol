// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title GoalRaise — 목표를 채워야 나가는 모금함 (7단원 02)
contract GoalRaise {
    address public immutable creator;
    uint256 public immutable goal;
    uint256 public immutable deadline;
    uint256 public raised;
    bool public collected;
    mapping(address => uint256) public pledgeOf;

    error Ended();
    error NotEnded();
    error ZeroAmount();
    error TooMuch();
    error NotCreator();
    error GoalNotMet();
    error GoalMet();
    error AlreadyCollected();
    error NothingToRefund();
    error SendFailed();

    constructor(uint256 goal_, uint256 duration) {
        creator = msg.sender;
        goal = goal_;
        deadline = block.timestamp + duration;
    }

    /// TODO: 모금 중에 돈을 낸다.
    function pledge() external payable {
        revert("TODO: pledge");
    }

    /// TODO: 모금 중에 낸 돈을 일부 또는 전부 되찾는다.
    function unpledge(uint256 amount) external {
        revert("TODO: unpledge");
    }

    /// TODO: 성공한 모금을 만든 사람이 한 번 가져간다.
    function collect() external {
        revert("TODO: collect");
    }

    /// TODO: 실패한 모금에서 자기가 낸 돈을 되찾는다.
    function refund() external {
        revert("TODO: refund");
    }

    /// 완성된 함수. 보내고 실패하면 되돌린다.
    function _send(address to, uint256 amount) internal {
        (bool ok,) = to.call{value: amount}("");
        if (!ok) revert SendFailed();
    }
}
