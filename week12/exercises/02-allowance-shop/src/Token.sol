// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "./IERC20.sol";

/// @title Token — 승인과 위임 전송 (12주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
contract Token is IERC20 {
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    /// allowance[소유자][지출 권한자] = 남은 허용량
    mapping(address => mapping(address => uint256)) public allowance;

    error ZeroAddress();
    error InsufficientBalance(uint256 have, uint256 need);
    error InsufficientAllowance(uint256 have, uint256 need);

    constructor(uint256 supply) {
        totalSupply = supply;
        balanceOf[msg.sender] = supply;
        emit Transfer(address(0), msg.sender, supply);
    }

    /// TODO: 호출자의 잔액을 to 로 옮긴다.
    function transfer(address to, uint256 amount) external returns (bool) {
        revert("TODO: transfer");
    }

    /// TODO: spender 가 호출자의 토큰을 쓸 수 있는 한도를 amount 로 정한다.
    function approve(address spender, uint256 amount) external returns (bool) {
        revert("TODO: approve");
    }

    /// TODO: 호출자가 받은 허용량 안에서 from 의 잔액을 to 로 옮긴다.
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        revert("TODO: transferFrom");
    }
}
