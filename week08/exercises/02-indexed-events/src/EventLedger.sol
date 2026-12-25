// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title EventLedger — 인덱서가 읽을 이벤트 (8주차 02)
/// @notice README.md 의 이벤트 표와 함수별 조건을 읽고 채운다.
///         이벤트 세 개는 선언부터 직접 쓴다. 상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         ETH 나 토큰은 오가지 않는다. 숫자만 적는 연습용 장부다.
contract EventLedger {
    mapping(address => uint256) public balanceOf;
    mapping(address => string) public noteOf;

    /// 마지막으로 쓴 기록 번호. 첫 기록의 번호는 1 이다.
    uint256 public lastId;

    error ZeroAmount();
    error InsufficientBalance(uint256 have, uint256 need);
    error LengthMismatch(uint256 recipients, uint256 amounts);

    // TODO: README 의 이벤트 표대로 이벤트 세 개(Deposited, Transferred, NoteChanged)를 선언한다.
    //       인자의 순서와 타입, 어느 인자가 indexed 인지를 표와 똑같이 맞춘다.

    /// TODO: 호출자의 잔액에 amount 를 더하고 Deposited 를 낸다. 새 기록 번호를 돌려준다.
    function deposit(uint256 amount, bytes32 memo) external returns (uint256 id) {
        revert("TODO: deposit");
    }

    /// TODO: 호출자의 잔액에서 to 에게 amount 를 옮기고 Transferred 를 낸다. 새 기록 번호를 돌려준다.
    function transfer(address to, uint256 amount) external returns (uint256 id) {
        revert("TODO: transfer");
    }

    /// TODO: to[i] 에게 amounts[i] 를 순서대로 옮긴다. 옮길 때마다 Transferred 를 하나씩 낸다.
    function batchTransfer(address[] calldata to, uint256[] calldata amounts) external {
        revert("TODO: batchTransfer");
    }

    /// TODO: 호출자의 메모를 바꾸고 NoteChanged 를 낸다.
    function setNote(string calldata note) external {
        revert("TODO: setNote");
    }
}
