// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title CumulativePool — 누적 가격을 쌓는 풀 (10단원 02)
/// @notice 교환 규칙은 빼고 더미의 변화만 흉내 낸다.
contract CumulativePool {
    uint256 public reserve0;
    uint256 public reserve1;
    uint256 public cumulative;
    uint256 public lastSync;

    error ZeroReserve();

    constructor(uint256 r0, uint256 r1) {
        reserve0 = r0;
        reserve1 = r1;
        lastSync = block.timestamp;
    }

    /// 순간 가격. 완성되어 있다.
    function spot() public view returns (uint256) {
        return reserve1 * 1e18 / reserve0;
    }

    /// TODO: 지금 이 순간까지의 누적값.
    function currentCumulative() public view returns (uint256) {
        revert("TODO: currentCumulative");
    }

    /// TODO: 지난 시간을 누적하고 더미를 바꾼다. 연습용이라 누구나 부른다.
    function sync(uint256 r0, uint256 r1) external {
        revert("TODO: sync");
    }
}
