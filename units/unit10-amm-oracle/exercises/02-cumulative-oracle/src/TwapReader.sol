// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {CumulativePool} from "./CumulativePool.sol";

/// @title TwapReader — 누적값의 차이로 평균을 읽는 쪽 (10단원 02)
contract TwapReader {
    CumulativePool public immutable pool;
    uint256 public immutable period;
    uint256 public immutable maxAge;

    uint256 public lastCumulative;
    uint256 public lastTime;
    uint256 public average;

    error TooEarly();
    error NotReady();
    error Stale();

    constructor(CumulativePool pool_, uint256 period_, uint256 maxAge_) {
        pool = pool_;
        period = period_;
        maxAge = maxAge_;
        lastCumulative = pool_.cumulative() + pool_.spot() * (block.timestamp - pool_.lastSync());
        lastTime = block.timestamp;
    }

    /// TODO: 지난번부터의 평균을 적는다. 누구나 부른다.
    function update() external {
        revert("TODO: update");
    }

    /// TODO: 평균 가격으로 토큰 0 의 값을 낸다.
    function quote(uint256 amount0) external view returns (uint256) {
        revert("TODO: quote");
    }
}
