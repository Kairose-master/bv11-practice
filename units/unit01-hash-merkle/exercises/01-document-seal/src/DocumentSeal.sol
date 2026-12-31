// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title DocumentSeal — 문서 지문 등기소 (1단원 01)
contract DocumentSeal {
    struct Seal {
        address author;
        uint64 sealedAt;
        bytes32 previous;
    }

    mapping(bytes32 => Seal) public seals;
    /// 사람마다 마지막으로 올린 지문
    mapping(address => bytes32) public latest;

    error EmptyFingerprint();
    error AlreadySealed();

    event Sealed(address indexed author, bytes32 indexed fingerprint, bytes32 previous);

    /// TODO: 제목과 본문의 지문. 두 문자열의 경계가 남아야 한다.
    function fingerprint(string memory title, string memory body) public pure returns (bytes32) {
        revert("TODO: fingerprint");
    }

    /// TODO: 지문을 호출자의 새 판본으로 등록한다.
    function seal(bytes32 fp) external {
        revert("TODO: seal");
    }

    /// TODO: 등록된 지문이고 내용도 맞는지 본다.
    function matches(bytes32 fp, string memory title, string memory body) external view returns (bool) {
        revert("TODO: matches");
    }

    /// TODO: 이 판본까지 몇 판을 거쳤는지 센다.
    function depth(bytes32 fp) external view returns (uint256 count) {
        revert("TODO: depth");
    }
}
