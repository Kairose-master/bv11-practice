// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SignatureCheck — 서명에서 주소까지 (1주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수와 오류 선언은 고치지 않는다. 필요하면 internal 함수를 더 만들어도 된다.
contract SignatureCheck {
    /// secp256k1 곡선의 위수 n (공개된 상수)
    uint256 internal constant SECP256K1_N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;

    error InvalidPublicKeyLength(uint256 length);
    error InvalidSignature();

    /// TODO: 64바이트 공개키(x 32바이트 || y 32바이트)로 이더리움 주소를 만든다.
    function addressFromPublicKey(bytes memory publicKey) public pure returns (address) {
        revert("TODO: addressFromPublicKey");
    }

    /// TODO: 서명 (v, r, s) 와 digest 로 서명한 주소를 복원한다. 받아들일 수 없는 서명이면 되돌린다.
    function recover(bytes32 digest, uint8 v, bytes32 r, bytes32 s) public pure returns (address signer) {
        revert("TODO: recover");
    }

    /// TODO: 서명이 expected 주소의 것인지 true/false 로 답한다. 되돌리지 않는다.
    function isSignedBy(bytes32 digest, uint8 v, bytes32 r, bytes32 s, address expected)
        external
        pure
        returns (bool)
    {
        revert("TODO: isSignedBy");
    }
}
