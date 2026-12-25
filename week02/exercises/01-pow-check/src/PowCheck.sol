// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title PowCheck — 작업증명 검사 (2주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
contract PowCheck {
    error TargetTooLow(uint256 target);
    error NonceNotFound(uint256 maxTries);

    /// TODO: README 의 헤더 해시 공식대로 계산한다.
    function blockHash(bytes32 prevHash, bytes32 dataRoot, uint64 nonce) public pure returns (bytes32) {
        revert("TODO: blockHash");
    }

    /// TODO: 해시를 uint256 으로 읽어 목표값과 비교한다. 경계값 규칙은 README 를 따른다.
    function meetsTarget(bytes32 hash, uint256 target) public pure returns (bool) {
        revert("TODO: meetsTarget");
    }

    /// TODO: nonce 를 0, 1, 2, ... 순서로 바꿔 가며 목표값을 만족하는 첫 nonce 와 그 해시를 찾는다.
    /// maxTries 번 안에 못 찾으면 NonceNotFound(maxTries) 로 되돌린다.
    function findNonce(bytes32 prevHash, bytes32 dataRoot, uint256 target, uint256 maxTries)
        external
        pure
        returns (uint64 nonce, bytes32 hash)
    {
        revert("TODO: findNonce");
    }

    /// TODO: 목표값 하나에 해당하는 작업량 floor(2^256 / target). 넘침 없이 계산하는 법과 0, 1 처리는 README 를 따른다.
    function workOf(uint256 target) public pure returns (uint256) {
        revert("TODO: workOf");
    }

    /// TODO: 블록마다의 목표값 목록을 받아 누적 작업량을 돌려준다.
    function chainWork(uint256[] calldata targets) public pure returns (uint256 total) {
        revert("TODO: chainWork");
    }

    /// TODO: 지금 따르는 체인(current)에서 새로 받은 체인(candidate)으로 갈아타야 하면 true.
    function shouldSwitch(uint256[] calldata current, uint256[] calldata candidate) external pure returns (bool) {
        revert("TODO: shouldSwitch");
    }
}
