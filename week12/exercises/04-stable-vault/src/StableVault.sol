// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title StableVault — 담보를 맡기고 스테이블코인을 찍는 금고 (12주차 04)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
contract StableVault {
    uint256 public constant WAD = 1e18;
    uint256 public constant BPS = 10_000;
    /// 최소 담보비율 150%
    uint256 public constant MIN_RATIO_BPS = 15_000;
    /// 청산자가 더 받는 담보 10%
    uint256 public constant BONUS_BPS = 1_000;

    /// 가격을 넣는 주소 (배포한 주소)
    address public immutable oracle;
    /// 담보 한 개의 가격(달러). WAD 를 곱한 값이다.
    uint256 public price;

    /// 금고에 맡긴 담보
    mapping(address => uint256) public collateralOf;
    /// 갚아야 할 스테이블코인
    mapping(address => uint256) public debtOf;
    /// 가지고 있는 스테이블코인
    mapping(address => uint256) public stableOf;
    /// 금고 밖에 가진 담보 (되찾은 담보, 청산으로 받은 담보)
    mapping(address => uint256) public walletOf;
    /// 발행된 스테이블코인 전체
    uint256 public totalStable;

    error NotOracle(address caller);
    error ZeroAmount();
    error BelowMinRatio(uint256 ratioBps);
    error RepayTooLarge(uint256 amount, uint256 debt);
    error InsufficientStable(uint256 have, uint256 need);
    error InsufficientCollateral(uint256 have, uint256 need);
    error NotLiquidatable(uint256 ratioBps);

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

    /// 연습용. 담보를 만들어 바로 맡긴 것으로 적는다.
    function faucet(address to, uint256 amount) external {
        collateralOf[to] += amount;
    }

    /// 연습용. 스테이블코인을 다른 사람에게 보낸다.
    function send(address to, uint256 amount) external {
        uint256 have = stableOf[msg.sender];
        if (have < amount) revert InsufficientStable(have, amount);
        stableOf[msg.sender] = have - amount;
        stableOf[to] += amount;
    }

    // ---------- 채울 함수 ----------

    /// TODO: 담보비율. 100% 는 10,000 이다. 부채가 없으면 uint256 의 최댓값.
    function ratioBps(address owner) public view returns (uint256) {
        revert("TODO: ratioBps");
    }

    /// TODO: 호출자가 스테이블코인을 amount 만큼 찍는다.
    function mint(uint256 amount) external {
        revert("TODO: mint");
    }

    /// TODO: 호출자가 자기 부채를 amount 만큼 갚는다. 갚은 스테이블코인은 없어진다.
    function burn(uint256 amount) external {
        revert("TODO: burn");
    }

    /// TODO: 호출자가 맡긴 담보를 amount 만큼 되찾는다.
    function withdraw(uint256 amount) external {
        revert("TODO: withdraw");
    }

    /// TODO: 호출자가 owner 의 부채 전부를 대신 갚고 보너스를 얹은 담보를 받는다.
    function liquidate(address owner) external returns (uint256 seized) {
        revert("TODO: liquidate");
    }

    /// TODO: 담보를 모두 팔아도 갚지 못하는 부채. 모자라지 않으면 0.
    function shortfall(address owner) external view returns (uint256) {
        revert("TODO: shortfall");
    }
}
