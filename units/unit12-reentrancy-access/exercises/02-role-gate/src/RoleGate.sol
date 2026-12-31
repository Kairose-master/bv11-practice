// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title RoleGate — 역할이 나뉜 지급 창구 (12단원 02)
contract RoleGate {
    bytes32 public constant ADMIN = keccak256("ADMIN");
    bytes32 public constant TREASURER = keccak256("TREASURER");

    address public immutable deployer;
    bool public initialized;
    uint256 public adminCount;
    mapping(bytes32 => mapping(address => bool)) public hasRole;

    error NotDeployer();
    error AlreadyInitialized();
    error ZeroAddress();
    error Missing(bytes32 role);
    error LastAdmin();
    error NotEnough();
    error SendFailed();

    event RoleChanged(bytes32 indexed role, address indexed who, bool on);

    constructor() {
        deployer = msg.sender;
    }

    receive() external payable {}

    /// TODO: 첫 관리자를 정한다. 배포자가 한 번만 부른다.
    function initialize(address admin) external {
        revert("TODO: initialize");
    }

    /// TODO: 역할을 준다.
    function grant(bytes32 role, address who) external {
        revert("TODO: grant");
    }

    /// TODO: 역할을 뺏는다.
    function revoke(bytes32 role, address who) external {
        revert("TODO: revoke");
    }

    /// TODO: 출납이 ETH 를 보낸다.
    function pay(address to, uint256 amount) external {
        revert("TODO: pay");
    }
}
