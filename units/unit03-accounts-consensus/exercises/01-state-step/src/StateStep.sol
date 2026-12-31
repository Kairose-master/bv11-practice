// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title StateStep — 거래 한 건이 바꾸는 상태 (3단원 01)
contract StateStep {
    struct Tx {
        address from;
        address to;
        uint256 value;
        uint256 nonce;
        uint256 gasLimit;
        uint256 gasPrice;
    }

    uint256 public constant BASE_GAS = 21_000;
    address public immutable producer;
    mapping(address => uint256) public balanceOf;
    mapping(address => uint256) public nonceOf;

    error WrongNonce();
    error GasLimitTooLow();
    error CannotAfford();

    constructor(address producer_) {
        producer = producer_;
    }

    /// 연습용. 완성된 함수다.
    function faucet(address to, uint256 amount) external {
        balanceOf[to] += amount;
    }

    /// TODO: 거래를 시작할 때 있어야 하는 잔액.
    function requiredBalance(Tx memory t) public pure returns (uint256) {
        revert("TODO: requiredBalance");
    }

    /// TODO: 거래를 적용하고 실행이 성공했는지 돌려준다.
    function apply_(Tx memory t, uint256 gasNeeded, bool reverts) external returns (bool ok) {
        revert("TODO: apply_");
    }
}
