// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title TipJar — 몫대로 찾아가는 팁 통 (7단원 01)
contract TipJar {
    mapping(address => uint256) public shareOf;
    mapping(address => uint256) public releasedTo;
    uint256 public totalShares;
    uint256 public totalReleased;

    error UnknownCall();
    error NothingDue();
    error SendFailed();

    event Tipped(address indexed from, uint256 amount);
    event Released(address indexed to, uint256 amount);

    constructor(address[] memory people, uint256[] memory shares) {
        for (uint256 i = 0; i < people.length; i++) {
            shareOf[people[i]] = shares[i];
            totalShares += shares[i];
        }
    }

    /// TODO: 팁을 받고 기록을 남긴다.
    receive() external payable {
        revert("TODO: receive");
    }

    /// TODO: 모르는 호출은 받지 않는다.
    fallback() external payable {
        revert("TODO: fallback");
    }

    /// TODO: 지금 찾아갈 수 있는 금액.
    function due(address who) public view returns (uint256) {
        revert("TODO: due");
    }

    /// TODO: who 의 몫을 who 에게 보낸다.
    function release(address who) external {
        revert("TODO: release");
    }
}
