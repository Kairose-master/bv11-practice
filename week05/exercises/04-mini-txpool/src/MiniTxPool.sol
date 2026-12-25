// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract MiniTxPool {
    enum Status { Missing, Pending, Queue }

    mapping(uint256 => Status) public status;

    function add(uint256 nonce) external {
        // TODO: 거래를 분류하고, 빈칸이 채워지면 대기 중인 거래를 승격한다.
        revert("TODO");
    }
}
