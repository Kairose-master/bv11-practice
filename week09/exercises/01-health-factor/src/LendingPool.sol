// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title LendingPool — 건강도와 청산 (9주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류와 이벤트 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract LendingPool {
    /// 1.0 을 나타내는 정수. 가격과 건강도에 쓴다.
    uint256 public constant WAD = 1e18;
    /// 비율은 10,000 을 100% 로 적는다.
    uint256 public constant BPS = 10_000;
    /// 청산 기준 80%
    uint256 public constant LIQUIDATION_THRESHOLD_BPS = 8_000;
    /// 청산 한 번에 갚을 수 있는 부채의 상한 50%
    uint256 public constant CLOSE_FACTOR_BPS = 5_000;
    /// 청산자가 더 받는 담보 5%
    uint256 public constant LIQUIDATION_BONUS_BPS = 500;

    /// 가격을 넣는 주소 (배포한 주소)
    address public immutable oracle;
    /// 담보 토큰 한 개의 가격. 빌리는 토큰 기준이고 WAD 를 곱한 값이다.
    uint256 public price;

    /// 맡긴 담보
    mapping(address => uint256) public collateralOf;
    /// 갚아야 할 부채
    mapping(address => uint256) public debtOf;
    /// 풀 밖에 가진 빌리는 토큰
    mapping(address => uint256) public cashOf;
    /// 청산으로 받은 담보
    mapping(address => uint256) public seizedOf;

    error NotOracle(address caller);
    error ZeroAmount();
    error Unhealthy(uint256 healthFactor);
    error NotLiquidatable(uint256 healthFactor);
    error RepayTooLarge(uint256 repayAmount, uint256 maxAmount);
    error InsufficientCash(uint256 have, uint256 need);
    error InsufficientCollateral(uint256 have, uint256 need);

    event Borrowed(address indexed account, uint256 amount);
    event Liquidated(address indexed account, address indexed liquidator, uint256 repaid, uint256 seized);

    constructor(uint256 initialPrice) {
        oracle = msg.sender;
        price = initialPrice;
    }

    // ---------- 완성된 함수 (고치지 않는다) ----------

    /// 가격을 바꾼다. 실제 오라클 대신 쓰는 연습용 함수다.
    function setPrice(uint256 newPrice) external {
        if (msg.sender != oracle) revert NotOracle(msg.sender);
        price = newPrice;
    }

    /// 연습용 발행. 담보를 바로 맡긴 것으로 적고 현금을 준다. 누구나 부를 수 있다.
    function faucet(address to, uint256 collateral, uint256 cash) external {
        collateralOf[to] += collateral;
        cashOf[to] += cash;
    }

    // ---------- 채울 함수 ----------

    /// TODO: 건강도(HF). 1.0 은 WAD 다. 부채가 없으면 uint256 의 최댓값.
    function healthFactor(address account) public view returns (uint256) {
        revert("TODO: healthFactor");
    }

    /// TODO: 호출자가 amount 를 빌린다. 빌린 뒤의 HF 가 1.0 이상이어야 한다.
    function borrow(uint256 amount) external {
        revert("TODO: borrow");
    }

    /// TODO: 청산 한 번에 갚을 수 있는 최대 부채. 청산할 수 없는 계정이면 0.
    function maxRepay(address account) public view returns (uint256) {
        revert("TODO: maxRepay");
    }

    /// TODO: 호출자가 account 의 부채를 repayAmount 만큼 대신 갚고 보너스를 얹은 담보를 받는다.
    function liquidate(address account, uint256 repayAmount) external returns (uint256 seized) {
        revert("TODO: liquidate");
    }
}
