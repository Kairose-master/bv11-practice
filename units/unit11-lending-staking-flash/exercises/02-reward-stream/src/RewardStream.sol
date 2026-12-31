// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title RewardStream — 한 조각당 누적값으로 나누는 보상 (11단원 02)
contract RewardStream {
    uint256 public rate;
    uint256 public endTime;
    uint256 public lastUpdate;
    /// 한 조각당 쌓인 보상. 1e18 을 곱한 값이다.
    uint256 public perShare;
    uint256 public totalStaked;
    mapping(address => uint256) public stakeOf;
    mapping(address => uint256) public paidPerShare;
    mapping(address => uint256) public owed;
    mapping(address => uint256) public paidOut;

    error ZeroAmount();
    error TooMuch();
    error StillRunning();

    /// 완성된 함수. 새 보상 기간을 시작한다. 연습용이라 누구나 부른다.
    function fund(uint256 rate_, uint256 duration) external {
        if (block.timestamp < endTime) revert StillRunning();
        perShare = perShareNow();
        rate = rate_;
        lastUpdate = block.timestamp;
        endTime = block.timestamp + duration;
    }

    /// TODO: 지금까지 반영한 한 조각당 누적값.
    function perShareNow() public view returns (uint256) {
        revert("TODO: perShareNow");
    }

    /// TODO: 지금 받을 보상.
    function earned(address user) public view returns (uint256) {
        revert("TODO: earned");
    }

    /// TODO: 맡긴다.
    function stake(uint256 amount) external {
        revert("TODO: stake");
    }

    /// TODO: 맡긴 것을 뺀다.
    function unstake(uint256 amount) external {
        revert("TODO: unstake");
    }

    /// TODO: 쌓인 보상을 받는다.
    function claim() external returns (uint256 amount) {
        revert("TODO: claim");
    }
}
