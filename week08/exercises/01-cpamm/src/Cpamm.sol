// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Cpamm — 상수곱 AMM (8주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류와 이벤트 선언은 고치지 않는다.
///         토큰은 실제 ERC-20 이 아니라 이 컨트랙트 안의 장부(balance0, balance1)다.
contract Cpamm {
    /// 수수료 0.3%. 넣는 양의 997/1000 만 교환에 쓴다.
    uint256 public constant FEE_NUMERATOR = 997;
    uint256 public constant FEE_DENOMINATOR = 1000;

    /// 풀이 가진 두 토큰의 수량
    uint256 public reserve0;
    uint256 public reserve1;

    /// 풀 밖에서 각 주소가 가진 두 토큰의 수량
    mapping(address => uint256) public balance0;
    mapping(address => uint256) public balance1;

    error ZeroAmount();
    error NoLiquidity();
    error InsufficientBalance(uint256 have, uint256 need);
    error SlippageExceeded(uint256 amountOut, uint256 minAmountOut);

    event Swap(address indexed trader, bool zeroForOne, uint256 amountIn, uint256 amountOut);

    /// 연습용 발행. 누구나 부를 수 있다. 이 함수는 완성되어 있으니 고치지 않는다.
    function faucet(address to, uint256 amount0, uint256 amount1) external {
        balance0[to] += amount0;
        balance1[to] += amount1;
    }

    /// TODO: 호출자의 두 토큰을 풀로 옮긴다.
    function addLiquidity(uint256 amount0, uint256 amount1) external {
        revert("TODO: addLiquidity");
    }

    /// TODO: amountIn 을 넣을 때 받는 양. 수수료는 넣는 양에서 먼저 뗀다.
    function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
        revert("TODO: getAmountOut");
    }

    /// TODO: zeroForOne 이 true 면 토큰 0 을 넣고 토큰 1 을 받는다. false 면 반대다.
    ///       받는 양이 minAmountOut 보다 적으면 거부한다.
    function swap(bool zeroForOne, uint256 amountIn, uint256 minAmountOut) external returns (uint256 amountOut) {
        revert("TODO: swap");
    }
}
