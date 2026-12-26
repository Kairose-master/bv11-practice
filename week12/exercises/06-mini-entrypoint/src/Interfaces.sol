// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice 이 문제에서 쓰는 사용자 작업. 실제 ERC-4337 보다 칸이 적다. 고치지 않는다.
struct UserOp {
    address sender; // 작업을 보낸 계약 계정
    uint256 nonce; // 순번
    address target; // 계정이 부를 주소
    bytes data; // 그때 넘길 호출 데이터
    uint256 fee; // 번들러에게 줄 수수료 (wei). 이 문제에서는 고정 금액이다
    address paymaster; // 수수료를 대신 낼 계약. 없으면 0 주소
    bytes signature; // 계정이 정한 형식의 서명
}

interface IAccount {
    /// 서명이 맞으면 0, 맞지 않으면 1 을 돌려준다.
    function validateUserOp(UserOp calldata op, bytes32 opHash) external returns (uint256);
    /// target 을 data 로 부른다. 부른 쪽이 실패하면 되돌린다.
    function execute(address target, bytes calldata data) external;
}

interface IPaymaster {
    /// 대신 내겠다고 승낙하면 true.
    function validatePaymasterUserOp(UserOp calldata op, bytes32 opHash) external returns (bool);
}
