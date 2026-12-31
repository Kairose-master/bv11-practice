// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IndexLending — 이자 지수가 있는 대출 풀 (11단원 01)
contract IndexLending {
    uint256 public constant WAD = 1e18;
    uint256 public constant BPS = 10_000;
    uint256 public constant YEAR = 365 days;
    uint256 public constant KINK_BPS = 8_000;
    uint256 public constant BORROW_BPS = 7_500;
    uint256 public constant LIQUIDATION_BPS = 8_000;
    uint256 public constant BONUS_BPS = 500;

    /// 담보 한 개의 값. WAD 를 곱한 값이다.
    uint256 public price;
    uint256 public cash;
    uint256 public index = WAD;
    uint256 public lastAccrual;
    uint256 public totalScaled;
    mapping(address => uint256) public scaledOf;
    mapping(address => uint256) public collateralOf;
    /// 청산으로 받은 담보
    mapping(address => uint256) public seizedOf;

    error NotEnoughCash();
    error Unhealthy();
    error Healthy();
    error TooMuch();

    constructor(uint256 cash_, uint256 price_) {
        cash = cash_;
        price = price_;
        lastAccrual = block.timestamp;
    }

    // ---------- 완성된 함수 (연습용이라 누구나 부른다) ----------

    function setPrice(uint256 p) external {
        price = p;
    }

    function faucet(address to, uint256 collateral) external {
        collateralOf[to] += collateral;
    }

    function totalDebt() public view returns (uint256) {
        return _up(totalScaled * index, WAD);
    }

    function _up(uint256 x, uint256 d) internal pure returns (uint256) {
        return (x + d - 1) / d;
    }

    // ---------- 채울 함수 ----------

    /// TODO: 이용률에 따른 연 금리(bps).
    function rateBps() public view returns (uint256) {
        revert("TODO: rateBps");
    }

    /// TODO: 지난 시간의 이자를 지수에 반영한다.
    function accrue() public {
        revert("TODO: accrue");
    }

    /// TODO: 저장된 지수로 계산한 부채. 올림한다.
    function debtOf(address user) public view returns (uint256) {
        revert("TODO: debtOf");
    }

    /// TODO: 담보 가치의 75% 까지 빌린다.
    function borrow(uint256 amount) external {
        revert("TODO: borrow");
    }

    /// TODO: 갚는다. 부채보다 많이 받지 않는다.
    function repay(uint256 amount) external returns (uint256 paid) {
        revert("TODO: repay");
    }

    /// TODO: 위험한 부채를 대신 갚고 보너스를 얹은 담보를 받는다.
    function liquidate(address user, uint256 amount) external returns (uint256 seized) {
        revert("TODO: liquidate");
    }
}
