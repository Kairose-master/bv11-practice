// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title UnitRounding — 자릿수와 반올림 방향 (13단원 01)
contract UnitRounding {
    uint8 public immutable baseDec;
    uint8 public immutable quoteDec;
    /// base 1개의 quote 값 x 10^8
    uint256 public immutable priceE8;

    error TooLarge();

    constructor(uint8 baseDec_, uint8 quoteDec_, uint256 priceE8_) {
        baseDec = baseDec_;
        quoteDec = quoteDec_;
        priceE8 = priceE8_;
    }

    /// TODO: 자릿수를 바꾼다.
    function scale(uint256 amount, uint8 fromDec, uint8 toDec, bool roundUp) public pure returns (uint256) {
        revert("TODO: scale");
    }

    /// TODO: 살 때 낼 돈.
    function costToBuy(uint256 baseAmount) public view returns (uint256) {
        revert("TODO: costToBuy");
    }

    /// TODO: 팔 때 받을 돈.
    function proceedsFromSell(uint256 baseAmount) public view returns (uint256) {
        revert("TODO: proceedsFromSell");
    }

    /// TODO: 작은 타입으로 안전하게 바꾼다.
    function pack(uint256 amount) external pure returns (uint128) {
        revert("TODO: pack");
    }
}
