// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title HashLedger — 해시로 이어 붙인 장부 (1주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         구조체, 상태 변수, 이벤트, 오류 선언과 "실습용 위조 함수"는 고치지 않는다.
contract HashLedger {
    struct Block {
        bytes32 prevHash; // 직전 블록의 hash (첫 블록은 bytes32(0))
        string data; // 블록에 담는 기록
        bytes32 hash; // 이 블록의 hash
    }

    Block[] internal blocks;

    event BlockAppended(uint256 indexed index, bytes32 indexed hash, bytes32 prevHash);

    error EmptyData();
    error IndexOutOfRange(uint256 index, uint256 length);

    /// TODO: README 의 해시 공식대로 계산한다.
    function computeHash(bytes32 prevHash, string memory data) public pure returns (bytes32) {
        revert("TODO: computeHash");
    }

    /// TODO: 새 블록을 맨 뒤에 붙이고 그 블록의 hash 를 돌려준다.
    function append(string calldata data) external returns (bytes32 newHash) {
        revert("TODO: append");
    }

    function length() external view returns (uint256) {
        return blocks.length;
    }

    /// TODO: 마지막 블록의 hash. 블록이 없으면 bytes32(0).
    function head() public view returns (bytes32) {
        revert("TODO: head");
    }

    /// TODO: index 번째 블록의 세 필드를 돌려준다.
    function getBlock(uint256 index) external view returns (bytes32 prevHash, string memory data, bytes32 hash) {
        revert("TODO: getBlock");
    }

    /// TODO: 장부 전체를 처음부터 검사한다.
    /// 모두 맞으면 (true, 블록 개수), 아니면 (false, 처음으로 어긋난 블록 번호).
    function verify() external view returns (bool ok, uint256 firstBad) {
        revert("TODO: verify");
    }

    // ---- 실습용 위조 함수 (고치지 말 것) ----
    // 실제 체인에는 이런 함수가 없다. 테스트가 "누군가 기록을 고친 상황"을 만들 때 쓴다.

    /// 데이터만 바꾼다. 저장된 hash 는 그대로 둔다.
    function tamperData(uint256 index, string calldata newData) external {
        require(index < blocks.length, "no such block");
        blocks[index].data = newData;
    }

    /// 데이터를 바꾸고 그 블록의 hash 도 새 데이터에 맞게 다시 계산한다.
    /// 뒤 블록들의 prevHash 는 건드리지 않는다.
    function tamperAndRehash(uint256 index, string calldata newData) external {
        require(index < blocks.length, "no such block");
        Block storage b = blocks[index];
        b.data = newData;
        b.hash = computeHash(b.prevHash, newData);
    }
}
