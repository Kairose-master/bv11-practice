// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title VoucherOnce — 한 번만 쓰는 서명 교환권 (13단원 02)
contract VoucherOnce {
    /// secp256k1 위수의 절반
    uint256 internal constant HALF_ORDER = 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    address public immutable issuer;
    mapping(uint256 => bool) public used;
    mapping(address => uint256) public pointsOf;

    error Expired();
    error AlreadyUsed();
    error BadSignature();
    error NotIssuer();

    constructor(address issuer_) {
        issuer = issuer_;
    }

    /// TODO: 발행자가 서명할 다이제스트.
    function digestOf(address to, uint256 amount, uint256 id, uint256 deadline) public view returns (bytes32) {
        revert("TODO: digestOf");
    }

    /// TODO: 교환권을 한 번 바꿔 준다.
    function redeem(address to, uint256 amount, uint256 id, uint256 deadline, bytes calldata sig) external {
        revert("TODO: redeem");
    }

    /// TODO: 아직 쓰지 않은 번호를 막는다.
    function cancel(uint256 id) external {
        revert("TODO: cancel");
    }
}
