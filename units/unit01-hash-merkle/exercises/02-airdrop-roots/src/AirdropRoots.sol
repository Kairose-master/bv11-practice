// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AirdropRoots — 머클 루트로 확인하는 쿠폰 (1단원 02)
contract AirdropRoots {
    bytes32 public immutable root;
    mapping(address => bool) public claimed;
    mapping(address => uint256) public coupons;

    error AlreadyClaimed();
    error InvalidProof();

    constructor(bytes32 root_) {
        root = root_;
    }

    /// TODO: 명단 한 줄의 잎. 두 번 해시한다.
    function leafOf(address account, uint256 amount) public pure returns (bytes32) {
        revert("TODO: leafOf");
    }

    /// TODO: 작은 값을 앞에 놓고 묶는다.
    function hashPair(bytes32 a, bytes32 b) public pure returns (bytes32) {
        revert("TODO: hashPair");
    }

    /// TODO: 잎에서 루트까지 올라가 비교한다.
    function verify(bytes32 leaf, bytes32[] memory proof) public view returns (bool) {
        revert("TODO: verify");
    }

    /// TODO: 명단에 있는 account 에게 쿠폰을 한 번 적어 준다.
    function claim(address account, uint256 amount, bytes32[] calldata proof) external {
        revert("TODO: claim");
    }
}
