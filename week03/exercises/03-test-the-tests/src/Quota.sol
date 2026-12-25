// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Quota {
    address public immutable owner;
    uint256 public remaining = 100;

    error NotOwner();
    error InvalidAmount();

    constructor() {
        owner = msg.sender;
    }

    function use(uint256 amount) external returns (uint256) {
        if (msg.sender != owner) revert NotOwner();
        if (amount == 0 || amount > remaining) revert InvalidAmount();
        remaining -= amount;
        return remaining;
    }
}
