// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Vault — 예치 금고 (4주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 이벤트, 오류 선언, 생성자, 함수 이름과 인자는 고치지 않는다.
///         modifier 와 내부 함수는 필요하면 얼마든지 더해도 된다.
contract Vault {
    address public owner; // 관리자 함수를 부를 수 있는 주소
    bool public paused; // true 면 새 예치를 받지 않는다
    uint256 public totalDeposits; // 모든 예치자 잔액의 합
    mapping(address => uint256) public balanceOf; // 예치자별 잔액(wei)

    event Deposited(address indexed from, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount);
    event PausedSet(bool paused);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotOwner(address caller);
    error ZeroAmount();
    error ZeroAddress();
    error IsPaused();
    error InsufficientBalance(uint256 balance, uint256 requested);
    error TransferFailed();
    error UnknownCall(bytes4 selector);

    constructor() {
        owner = msg.sender;
    }

    /// TODO: 보낸 ETH 를 호출자의 잔액에 더한다.
    function deposit() external payable {
        revert("TODO: deposit");
    }

    /// TODO: 호출 자료 없이 ETH 만 온 경우. deposit 과 같게 처리한다.
    receive() external payable {
        revert("TODO: receive");
    }

    /// TODO: 일치하는 함수가 없는 호출. 거부한다.
    fallback() external payable {
        revert("TODO: fallback");
    }

    /// TODO: 호출자 자신의 잔액에서 amount 를 꺼내 호출자에게 보낸다.
    function withdraw(uint256 amount) external {
        revert("TODO: withdraw");
    }

    /// TODO: 관리자만. 새 예치를 멈추거나 다시 받는다.
    function setPaused(bool paused_) external {
        revert("TODO: setPaused");
    }

    /// TODO: 관리자만. 관리자를 바꾼다.
    function transferOwnership(address newOwner) external {
        revert("TODO: transferOwnership");
    }
}
