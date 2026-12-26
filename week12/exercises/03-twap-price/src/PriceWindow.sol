// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title PriceWindow — 시간 가중 평균 가격과 오래된 값 거르기 (12주차 03)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 함수 이름과 인자, 반환 타입, 오류 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract PriceWindow {
    struct Point {
        uint256 time;
        uint256 price;
    }

    /// 가격을 적는 주소 (배포한 주소)
    address public immutable feeder;
    /// 시각 순서대로 쌓인 기록. points[i].price 는 다음 기록이 나올 때까지 이어진 값이다.
    Point[] public points;

    error NotFeeder(address caller);
    error ZeroPrice();
    error NoData();
    error ZeroWindow();
    error NotEnoughHistory(uint256 available, uint256 window);
    error StalePrice(uint256 age, uint256 maxAge);

    constructor() {
        feeder = msg.sender;
    }

    /// 기록 개수 (완성된 함수)
    function count() external view returns (uint256) {
        return points.length;
    }

    /// TODO: 지금 시각의 가격을 적는다. 같은 시각에 다시 적으면 마지막 값만 남는다.
    function record(uint256 price) external {
        revert("TODO: record");
    }

    /// TODO: 마지막으로 적힌 가격.
    function spot() public view returns (uint256) {
        revert("TODO: spot");
    }

    /// TODO: 지금부터 window 초 전까지의 시간 가중 평균.
    function twap(uint256 window) public view returns (uint256) {
        revert("TODO: twap");
    }

    /// TODO: 마지막 기록이 maxAge 초보다 오래되지 않았을 때만 twap(window) 를 돌려준다.
    function safePrice(uint256 window, uint256 maxAge) external view returns (uint256) {
        revert("TODO: safePrice");
    }
}
