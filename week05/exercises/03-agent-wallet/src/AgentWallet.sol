// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract AgentWallet {
    error Denied();

    struct Request {
        address to;
        uint256 amount;
        bool approved;
        bool done;
    }

    address public immutable owner;
    address public immutable agent;
    uint256 public immutable limit;
    mapping(address => bool) public allowed;
    mapping(address => uint256) public paid;
    mapping(uint256 => uint256) public spent;
    mapping(uint256 => Request) public requests;
    uint256 private lastId;

    constructor(address bot, uint256 dailyLimit) {
        // TODO: 역할 검사
        owner = msg.sender;
        agent = bot;
        limit = dailyLimit;
    }

    function setAllowed(address to, bool ok) external {
        // TODO: 허용 목록 변경
    }

    function request(address to, uint256 amount) external returns (uint256 id) {
        // TODO
        revert("TODO");
    }

    function approve(uint256 id) external {
        // TODO
        revert("TODO");
    }

    function execute(uint256 id) external {
        // TODO
        revert("TODO");
    }
}
