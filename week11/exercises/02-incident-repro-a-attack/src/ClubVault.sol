// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ClubVault — 동아리 금고 (11주차 02, 가상의 사고 컨트랙트)
contract ClubVault {
    /// 동아리 금고의 주인. 운영자를 정한다.
    address public immutable owner;
    /// 운영비를 내보낼 수 있는 주소
    address public operator;
    /// 운영비로 모아 둔 ETH
    uint256 public reserve;
    /// 회원이 맡긴 ETH
    mapping(address => uint256) public balanceOf;

    error NotOwner(address caller);
    error NotOperator(address caller);
    error NotAccountOwner(address caller, address account);
    error ZeroAddress();
    error InsufficientBalance(uint256 have, uint256 need);
    error SendFailed();

    event Deposited(address indexed account, uint256 amount);
    event Withdrawn(address indexed account, uint256 amount);
    event OperatorChanged(address indexed previous, address indexed current);
    event Paid(address indexed to, uint256 amount);
    event BalanceMoved(address indexed from, address indexed to, uint256 amount);

    constructor(address operator_) {
        owner = msg.sender;
        operator = operator_;
    }

    /// 회원이 ETH 를 맡긴다.
    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
        emit Deposited(msg.sender, msg.value);
    }

    /// 회원이 맡긴 ETH 를 찾는다.
    function withdraw(uint256 amount) external {
        uint256 have = balanceOf[msg.sender];
        if (have < amount) revert InsufficientBalance(have, amount);
        balanceOf[msg.sender] = have - amount;
        emit Withdrawn(msg.sender, amount);
        _send(msg.sender, amount);
    }

    /// 운영비를 채운다.
    function fundReserve() external payable {
        reserve += msg.value;
    }

    /// 운영자를 바꾼다.
    function setOperator(address newOperator) external {
        if (newOperator == address(0)) revert ZeroAddress();
        emit OperatorChanged(operator, newOperator);
        operator = newOperator;
    }

    /// 운영비를 내보낸다.
    function payout(address to, uint256 amount) external {
        if (msg.sender != operator) revert NotOperator(msg.sender);
        if (reserve < amount) revert InsufficientBalance(reserve, amount);
        reserve -= amount;
        emit Paid(to, amount);
        _send(to, amount);
    }

    /// 지갑을 바꾼 회원이 맡긴 잔액을 새 주소로 옮긴다.
    function moveBalance(address from, address to) external {
        if (to == address(0)) revert ZeroAddress();
        uint256 amount = balanceOf[from];
        balanceOf[from] = 0;
        balanceOf[to] += amount;
        emit BalanceMoved(from, to, amount);
    }

    function _send(address to, uint256 amount) internal {
        (bool ok,) = to.call{value: amount}("");
        if (!ok) revert SendFailed();
    }
}
