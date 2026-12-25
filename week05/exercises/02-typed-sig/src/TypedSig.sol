// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title TypedSig — EIP-712 서명으로 옮기는 장부 (5주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언, deposit 은 고치지 않는다.
contract TypedSig {
    string public constant NAME = "BV11 TypedSig";
    string public constant VERSION = "1";
    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 public constant TRANSFER_TYPEHASH =
        keccak256("Transfer(address from,address to,uint256 amount,uint256 nonce)");

    mapping(address => uint256) public balanceOf;
    mapping(address => uint256) public nonces;

    error ZeroAddress();
    error InvalidSignature();
    error InsufficientBalance(uint256 balance, uint256 amount);

    /// 보낸 ETH 만큼 장부 잔액을 늘린다. 이미 완성된 함수다.
    function deposit() external payable {
        balanceOf[msg.sender] += msg.value;
    }

    /// TODO: 이 컨트랙트의 EIP-712 도메인 구분자.
    function domainSeparator() public view returns (bytes32) {
        revert("TODO: domainSeparator");
    }

    /// TODO: Transfer 구조체 해시.
    function hashTransfer(address from, address to, uint256 amount, uint256 nonce) public pure returns (bytes32) {
        revert("TODO: hashTransfer");
    }

    /// TODO: 서명할 최종 해시(digest).
    function transferDigest(address from, address to, uint256 amount, uint256 nonce) public view returns (bytes32) {
        revert("TODO: transferDigest");
    }

    /// TODO: from 이 서명한 Transfer 를 누구든 대신 제출해 실행한다.
    function transferWithSig(address from, address to, uint256 amount, uint8 v, bytes32 r, bytes32 s) external {
        revert("TODO: transferWithSig");
    }
}
