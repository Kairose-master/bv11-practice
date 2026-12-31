// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SessionWallet — 좁고 짧은 권한을 주는 지갑 (15단원 01)
contract SessionWallet {
    struct Session {
        address target;
        bytes4 selector;
        uint64 expiresAt;
        uint256 cap;
        uint256 spent;
    }

    uint256 public constant MAX_DURATION = 7 days;
    address public immutable owner;
    mapping(address => Session) public sessions;

    error NotOwner();
    error BadTarget();
    error BadDuration();
    error NoSession();
    error SessionExpired();
    error WrongTarget();
    error WrongSelector();
    error OverCap();
    error CallFailed();

    event Granted(address indexed key, address indexed target, bytes4 selector, uint256 cap, uint64 expiresAt);
    event Executed(address indexed key, address indexed target, uint256 value);

    constructor() {
        owner = msg.sender;
    }

    receive() external payable {}

    /// TODO: 에이전트의 키에 세션을 준다.
    function grant(address key, address target, bytes4 selector, uint256 cap, uint256 duration) external {
        revert("TODO: grant");
    }

    /// TODO: 세션을 바로 끈다.
    function revoke(address key) external {
        revert("TODO: revoke");
    }

    /// TODO: 세션이 허용한 호출만 대신 한다.
    function execute(address target, uint256 value, bytes calldata data) external returns (bytes memory result) {
        revert("TODO: execute");
    }

    /// TODO: 이 키가 앞으로 쓸 수 있는 금액.
    function remaining(address key) external view returns (uint256) {
        revert("TODO: remaining");
    }
}
