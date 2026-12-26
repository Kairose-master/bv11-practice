// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "./IERC20.sol";

/// @title Shop — 승인받은 토큰으로 값을 받는 가게 (12주차 02)
/// @notice 상태 변수, 생성자, 함수 이름과 인자, 오류와 이벤트 선언은 고치지 않는다.
contract Shop {
    IERC20 public immutable token;
    uint256 public immutable price;
    mapping(address => bool) public bought;

    error AlreadyBought(address buyer);
    error PaymentFailed();

    event Bought(address indexed buyer, uint256 price);

    constructor(IERC20 token_, uint256 price_) {
        token = token_;
        price = price_;
    }

    /// TODO: 호출자의 토큰 price 를 이 가게로 가져오고 구매를 적는다.
    function buy() external {
        revert("TODO: buy");
    }
}
