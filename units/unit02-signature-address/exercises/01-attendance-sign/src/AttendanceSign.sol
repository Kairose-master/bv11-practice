// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AttendanceSign — 서명으로 남기는 출석 (2단원 01)
contract AttendanceSign {
    address public immutable leader;
    mapping(uint256 => bool) public isOpen;
    mapping(uint256 => mapping(address => bool)) public attended;
    mapping(uint256 => uint256) public countOf;

    error NotLeader();
    error SessionClosed();
    error AlreadyChecked();
    error BadSignature();

    constructor() {
        leader = msg.sender;
    }

    /// 완성된 함수. 회차를 열고 닫는다.
    function setOpen(uint256 session, bool open) external {
        if (msg.sender != leader) revert NotLeader();
        isOpen[session] = open;
    }

    /// TODO: 학생이 서명할 다이제스트. 지갑의 머리말까지 붙인다.
    function digestOf(uint256 session, address student) public view returns (bytes32) {
        revert("TODO: digestOf");
    }

    /// TODO: 서명을 확인하고 출석을 적는다.
    function checkIn(uint256 session, address student, uint8 v, bytes32 r, bytes32 s) external {
        revert("TODO: checkIn");
    }
}
