// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MerkleTree — 머클 루트와 포함 증명 (1주차 03)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         오류 선언은 고치지 않는다. 필요하면 internal 함수를 더 만들어도 된다.
contract MerkleTree {
    error EmptyLeaves();
    error NotPowerOfTwo(uint256 count);
    error IndexOutOfRange(uint256 index, uint256 count);

    /// TODO: 잎 해시. README 의 공식(접두어 0x00)을 따른다.
    function hashLeaf(bytes memory data) public pure returns (bytes32) {
        revert("TODO: hashLeaf");
    }

    /// TODO: 두 자식 노드를 합친 부모 해시. README 의 공식(접두어 0x01)을 따른다.
    function hashPair(bytes32 left, bytes32 right) public pure returns (bytes32) {
        revert("TODO: hashPair");
    }

    /// TODO: 잎 데이터 목록으로 머클 루트를 계산한다.
    function computeRoot(bytes[] memory leaves) public pure returns (bytes32) {
        revert("TODO: computeRoot");
    }

    /// TODO: index 번째 잎의 포함 증명(형제 해시 목록, 아래층부터)을 만든다.
    function getProof(bytes[] memory leaves, uint256 index) public pure returns (bytes32[] memory proof) {
        revert("TODO: getProof");
    }

    /// TODO: 잎 데이터, 위치, 증명으로 루트를 다시 계산해 root 와 같은지 답한다. 되돌리지 않는다.
    function verify(bytes32 root, bytes memory leafData, uint256 index, bytes32[] memory proof)
        public
        pure
        returns (bool)
    {
        revert("TODO: verify");
    }
}
