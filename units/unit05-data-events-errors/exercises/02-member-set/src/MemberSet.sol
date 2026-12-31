// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MemberSet — 배열과 매핑을 함께 쓰는 명단 (5단원 02)
contract MemberSet {
    address[] public list;
    /// 1 부터 센 자리. 0 이면 명단에 없다.
    mapping(address => uint256) public slotOf;

    error ZeroAddress();
    error AlreadyMember();
    error NotMember();

    event Added(address indexed who);
    event Removed(address indexed who);

    /// TODO: 맨 뒤에 넣는다.
    function add(address who) external {
        revert("TODO: add");
    }

    /// TODO: 빈칸을 남기지 않고 뺀다.
    function remove(address who) external {
        revert("TODO: remove");
    }

    /// TODO: 명단에 있는지 본다.
    function contains(address who) external view returns (bool) {
        revert("TODO: contains");
    }

    /// TODO: 사람 수.
    function size() external view returns (uint256) {
        revert("TODO: size");
    }

    /// TODO: offset 부터 최대 limit 명을 돌려준다.
    function page(uint256 offset, uint256 limit) external view returns (address[] memory out) {
        revert("TODO: page");
    }
}
