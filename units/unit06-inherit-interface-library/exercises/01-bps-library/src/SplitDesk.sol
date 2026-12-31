// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Bps} from "./Bps.sol";

/// @title SplitDesk — 수수료를 떼고 나누는 창구 (6단원 01)
contract SplitDesk {
    using Bps for uint256;

    uint256 public immutable feeBps;
    uint256[] public shares;

    constructor(uint256 feeBps_, uint256[] memory shares_) {
        feeBps = feeBps_;
        shares = shares_;
    }

    /// 연습용. 라이브러리를 밖에서 시험해 보는 창이다. 완성되어 있다.
    function tryDown(uint256 amount, uint256 bps) external pure returns (uint256) {
        return amount.down(bps);
    }

    function tryUp(uint256 amount, uint256 bps) external pure returns (uint256) {
        return amount.up(bps);
    }

    function trySplit(uint256 amount, uint256[] memory s) external pure returns (uint256[] memory) {
        return amount.split(s);
    }

    /// TODO: 수수료(올림)와 나머지를 나눈 몫.
    function quote(uint256 amount) external view returns (uint256 fee, uint256[] memory parts) {
        revert("TODO: quote");
    }
}
