// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Vault {
    address public immutable owner = msg.sender;
    bool public paused;
    mapping(address => uint256) public balanceOf;

    error Unauthorized();
    error Paused();
    error Empty();
    error TransferFailed();

    function setPaused(bool value) external {
        // TODO: 예치 중지와 재개
        revert("TODO");
    }

    function deposit() external payable {
        if (paused) revert Paused();
        balanceOf[msg.sender] += msg.value;
    }

    function withdraw() external {
        // TODO: 재진입과 전송 실패를 고려해 전액 출금
        revert("TODO");
    }
}
