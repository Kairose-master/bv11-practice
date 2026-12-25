// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AbiBasics — 선택자와 ABI 부호화 (3주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
contract AbiBasics {
    error ShortCalldata(uint256 length);
    error WordOutOfBounds(uint256 index, uint256 argsLength);
    error StringOutOfBounds(uint256 offset, uint256 argsLength);

    /// TODO: 정규화된 함수 서명(예: "transfer(address,uint256)")의 선택자.
    function selectorOf(string memory signature) public pure returns (bytes4) {
        revert("TODO: selectorOf");
    }

    /// TODO: ERC-20 transfer(to, amount) 호출 자료 전체 (선택자 4바이트 + 인자).
    function encodeTransfer(address to, uint256 amount) external pure returns (bytes memory) {
        revert("TODO: encodeTransfer");
    }

    /// TODO: 호출 자료의 앞 4바이트. 4바이트보다 짧으면 ShortCalldata(길이).
    function selectorFromCalldata(bytes calldata data) external pure returns (bytes4) {
        revert("TODO: selectorFromCalldata");
    }

    /// TODO: 선택자를 뺀 인자 영역에서 index 번째 32바이트 단어를 정수로 읽는다.
    function wordAt(bytes calldata data, uint256 index) public pure returns (uint256) {
        revert("TODO: wordAt");
    }

    /// TODO: index 번째 머리부 단어를 오프셋으로 보고, 꼬리부의 문자열을 꺼낸다.
    function stringArgAt(bytes calldata data, uint256 index) external pure returns (string memory) {
        revert("TODO: stringArgAt");
    }

    /// TODO: 두 문자열을 압축 부호화(abi.encodePacked)해서 keccak256.
    function packedId(string calldata a, string calldata b) external pure returns (bytes32) {
        revert("TODO: packedId");
    }

    /// TODO: 두 문자열을 표준 ABI 부호화(abi.encode)해서 keccak256.
    function safeId(string calldata a, string calldata b) external pure returns (bytes32) {
        revert("TODO: safeId");
    }
}
