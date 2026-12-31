// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Bps — 10,000 분율 계산 (6단원 01)
library Bps {
    uint256 internal constant ONE = 10_000;

    error BpsTooLarge();
    error SharesMismatch();

    /// TODO: 내림.
    function down(uint256 amount, uint256 bps) internal pure returns (uint256) {
        revert("TODO: down");
    }

    /// TODO: 올림. 나누어떨어지면 더하지 않는다.
    function up(uint256 amount, uint256 bps) internal pure returns (uint256) {
        revert("TODO: up");
    }

    /// TODO: 비율대로 나누고 남은 것은 첫 몫에 더한다.
    function split(uint256 amount, uint256[] memory shares) internal pure returns (uint256[] memory parts) {
        revert("TODO: split");
    }
}
