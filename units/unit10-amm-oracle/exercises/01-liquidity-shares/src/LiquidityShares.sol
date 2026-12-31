// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title LiquidityShares — 유동성 몫이 있는 상수곱 풀 (10단원 01)
/// @notice 토큰은 이 컨트랙트 안의 장부(balance0, balance1)다.
contract LiquidityShares {
    uint256 public constant LOCKED = 1_000;

    uint256 public reserve0;
    uint256 public reserve1;
    mapping(address => uint256) public balance0;
    mapping(address => uint256) public balance1;
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;

    error Expired();
    error ZeroAmount();
    error TooFewShares();
    error TooLittleOut();
    error InsufficientBalance();

    // ---------- 완성된 함수 ----------

    function faucet(address to, uint256 amount0, uint256 amount1) external {
        balance0[to] += amount0;
        balance1[to] += amount1;
    }

    /// 토큰 0 을 넣고 토큰 1 을 받는 교환. 수수료 0.3% 는 더미에 남아 공급자의 것이 된다.
    function swap0For1(uint256 amountIn, uint256 minOut) external returns (uint256 out) {
        uint256 fed = amountIn * 997;
        out = fed * reserve1 / (reserve0 * 1_000 + fed);
        if (out < minOut) revert TooLittleOut();
        balance0[msg.sender] -= amountIn;
        balance1[msg.sender] += out;
        reserve0 += amountIn;
        reserve1 -= out;
    }

    function sqrt(uint256 x) public pure returns (uint256 y) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
    }

    // ---------- 채울 함수 ----------

    /// TODO: 비율에 맞는 만큼만 넣고 몫을 받는다.
    function add(uint256 max0, uint256 max1, uint256 minShares, uint256 deadline)
        external
        returns (uint256 used0, uint256 used1, uint256 shares)
    {
        revert("TODO: add");
    }

    /// TODO: 몫을 없애고 두 토큰을 받는다.
    function remove(uint256 shares, uint256 min0, uint256 min1, uint256 deadline)
        external
        returns (uint256 out0, uint256 out1)
    {
        revert("TODO: remove");
    }

    /// TODO: 수수료를 뺀 가격 영향(bps).
    function impactBps(uint256 amountIn, uint256 reserveIn) external pure returns (uint256) {
        revert("TODO: impactBps");
    }
}
