// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title HandoverGuard — 두 단계 이전과 비상 멈춤 (4단원 02)
contract HandoverGuard {
    address public owner;
    address public pendingOwner;
    address public guardian;
    bool public paused;
    uint256 public workCount;

    error NotOwner();
    error NotPending();
    error NotAllowed();
    error ZeroAddress();
    error Paused();

    constructor() {
        owner = msg.sender;
    }

    /// TODO: 소유자만 통과시킨다.
    modifier onlyOwner() {
        revert("TODO: onlyOwner");
        _;
    }

    /// TODO: 멈추지 않았을 때만 통과시킨다.
    modifier whenOpen() {
        revert("TODO: whenOpen");
        _;
    }

    /// TODO: 다음 소유자 후보를 적는다.
    function propose(address next) external onlyOwner {
        revert("TODO: propose");
    }

    /// TODO: 후보가 소유권을 받는다.
    function accept() external {
        revert("TODO: accept");
    }

    /// TODO: 후보를 지운다.
    function cancel() external onlyOwner {
        revert("TODO: cancel");
    }

    /// TODO: 당번을 정한다.
    function setGuardian(address g) external onlyOwner {
        revert("TODO: setGuardian");
    }

    /// TODO: 소유자나 당번이 멈춘다.
    function pause() external {
        revert("TODO: pause");
    }

    /// TODO: 소유자가 다시 연다.
    function unpause() external onlyOwner {
        revert("TODO: unpause");
    }

    /// TODO: 열려 있을 때 누구나 부르는 일.
    function work() external whenOpen {
        revert("TODO: work");
    }
}
