// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SharedLock — 한 장부, 한 잠금 (12단원 01)
contract SharedLock {
    mapping(address => uint256) public sharesOf;
    uint256 public totalShares;
    bool public locked;

    error Locked();
    error ZeroAmount();
    error NotEnough();
    error SendFailed();

    /// TODO: 들어올 때 확인하고 잠그고, 나갈 때 푼다.
    modifier lock() {
        revert("TODO: lock");
        _;
        revert("TODO: lock");
    }

    /// TODO: 맡기고 몫을 받는다.
    function deposit() external payable lock returns (uint256 shares) {
        revert("TODO: deposit");
    }

    /// TODO: 몫을 없애고 ETH 를 받는다.
    function withdraw(uint256 shares) external lock returns (uint256 amount) {
        revert("TODO: withdraw");
    }

    /// TODO: 몫을 옮긴다.
    function move(address to, uint256 shares) external lock {
        revert("TODO: move");
    }

    /// TODO: 몫 하나의 값. 장부를 고치는 동안에는 답하지 않는다.
    function price() external view returns (uint256) {
        revert("TODO: price");
    }
}
