// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title TaskBoard — 상태가 있는 할 일 게시판 (5단원 01)
contract TaskBoard {
    enum Status {
        None,
        Open,
        Taken,
        Done,
        Canceled
    }

    struct Task {
        address creator;
        address worker;
        Status status;
        string title;
    }

    mapping(uint256 => Task) public tasks;
    mapping(address => uint256) public doneCount;
    uint256 public lastId;

    error EmptyTitle();
    error NoSuchTask();
    error WrongStatus(Status current);
    error NotYourTask();

    event Created(uint256 indexed id, address indexed creator, string title);
    event Moved(uint256 indexed id, address indexed by, Status status);

    /// TODO: 새 일을 만든다.
    function create(string calldata title) external returns (uint256 id) {
        revert("TODO: create");
    }

    /// TODO: 열린 일을 맡는다.
    function take(uint256 id) external {
        revert("TODO: take");
    }

    /// TODO: 맡은 일을 내려놓는다.
    function drop(uint256 id) external {
        revert("TODO: drop");
    }

    /// TODO: 맡은 일을 끝낸다.
    function finish(uint256 id) external {
        revert("TODO: finish");
    }

    /// TODO: 만든 사람이 열린 일을 취소한다.
    function cancel(uint256 id) external {
        revert("TODO: cancel");
    }
}
