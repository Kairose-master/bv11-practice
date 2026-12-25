// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract Escrow {
    enum State { Held, Released, Refunded, Paid }

    address public immutable buyer;
    address public immutable seller;
    uint256 public immutable deadline;
    State public state;
    address public payee;
    uint256 public unpaid;

    error Denied();
    error TransferFailed();

    constructor(address merchant, uint256 due) payable {
        buyer = msg.sender;
        seller = merchant;
        deadline = due;
        unpaid = msg.value;
    }

    function release() external {
        // TODO
        revert("TODO");
    }

    function refund() external {
        // TODO
        revert("TODO");
    }

    function withdraw() external {
        // TODO
        revert("TODO");
    }
}
