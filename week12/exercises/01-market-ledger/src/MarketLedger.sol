// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MarketLedger — 쿠폰과 좌석표를 적는 장부 (12주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 함수 이름과 인자, 오류와 이벤트 선언은 고치지 않는다.
contract MarketLedger {
    /// 쿠폰과 좌석표를 발행하는 주소 (배포한 주소)
    address public immutable issuer;
    /// 지금까지 발행한 쿠폰 수
    uint256 public couponSupply;
    /// 계정마다 가진 쿠폰 수. 어느 쿠폰인지는 적지 않는다.
    mapping(address => uint256) public couponOf;
    /// 좌석 번호마다 주인. 발행하지 않은 좌석은 0 주소다.
    mapping(uint256 => address) public seatOwner;

    error NotIssuer(address caller);
    error ZeroAddress();
    error NotEnoughCoupons(uint256 have, uint256 need);
    error SeatTaken(uint256 seat);
    error NotSeatOwner(address caller, uint256 seat);

    event CouponMoved(address indexed from, address indexed to, uint256 amount);
    event SeatMoved(address indexed from, address indexed to, uint256 indexed seat);

    constructor() {
        issuer = msg.sender;
    }

    /// TODO: 발행자가 to 의 줄에 쿠폰 amount 개를 새로 적는다.
    function issueCoupon(address to, uint256 amount) external {
        revert("TODO: issueCoupon");
    }

    /// TODO: 호출자의 줄에서 amount 를 빼고 to 의 줄에 더한다.
    function sendCoupon(address to, uint256 amount) external {
        revert("TODO: sendCoupon");
    }

    /// TODO: 발행자가 아직 주인이 없는 좌석을 to 에게 준다.
    function issueSeat(address to, uint256 seat) external {
        revert("TODO: issueSeat");
    }

    /// TODO: 좌석의 주인이 그 좌석을 to 에게 넘긴다.
    function sendSeat(address to, uint256 seat) external {
        revert("TODO: sendSeat");
    }
}
