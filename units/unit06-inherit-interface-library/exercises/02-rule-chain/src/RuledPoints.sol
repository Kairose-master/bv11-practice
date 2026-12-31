// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title RuledPoints — super 로 이어지는 규칙 (6단원 02)
abstract contract PointsBase {
    mapping(address => uint256) public pointsOf;
    address public lastMover;
    bytes1[] public trace;

    error NotEnough();

    /// 연습용 발행. 완성되어 있다.
    function faucet(address to, uint256 amount) external {
        pointsOf[to] += amount;
    }

    function traceLength() external view returns (uint256) {
        return trace.length;
    }

    /// TODO: 규칙을 거친 뒤 점수를 옮긴다.
    function move(address to, uint256 amount) external {
        revert("TODO: move");
    }

    /// TODO: 잔액을 확인하고 P 를 남긴다.
    function _beforeMove(address from, address to, uint256 amount) internal virtual {
        revert("TODO: _beforeMove");
    }
}

abstract contract CapRule is PointsBase {
    uint256 public immutable maxMove;

    error OverMax();

    constructor(uint256 maxMove_) {
        maxMove = maxMove_;
    }

    /// TODO: 한도를 확인하고 C 를 남긴 뒤 다음 규칙으로 넘긴다.
    function _beforeMove(address from, address to, uint256 amount) internal virtual override {
        revert("TODO: _beforeMove");
    }
}

abstract contract BlockRule is PointsBase {
    mapping(address => bool) public isBlocked;

    error Blocked(address who);

    /// 연습용. 누구나 막을 수 있다. 완성되어 있다.
    function setBlocked(address who, bool on) external {
        isBlocked[who] = on;
    }

    /// TODO: 막힌 주소를 거르고 B 를 남긴 뒤 다음 규칙으로 넘긴다.
    function _beforeMove(address from, address to, uint256 amount) internal virtual override {
        revert("TODO: _beforeMove");
    }
}

contract RuledPoints is CapRule, BlockRule {
    constructor(uint256 maxMove_) CapRule(maxMove_) {}

    /// TODO: R 을 남기고 규칙의 줄을 시작한다.
    function _beforeMove(address from, address to, uint256 amount) internal override(CapRule, BlockRule) {
        revert("TODO: _beforeMove");
    }
}
