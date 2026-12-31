// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AgentDesk} from "./AgentDesk.sol";
import {CapVault} from "./CapVault.sol";
import {ICapVault, IERC20, IPolicyGuard} from "./Interfaces.sol";
import {PolicyGuard} from "./PolicyGuard.sol";

/// @title Launch — 세 부품을 한 거래에 배포하고 연결한다 (캡스톤 04)
contract Launch {
    CapVault public vault;
    PolicyGuard public guard;
    AgentDesk public desk;

    error BadRoles();

    /// TODO: 부품을 만들고 서로 연결한다.
    constructor(IERC20 token, address owner, address guardian, uint256 reserveBps, uint256 capacity) {
        revert("TODO: constructor");
    }

    /// TODO: 열려 있는 포지션의 원금 합.
    function openPrincipal() public view returns (uint256 sum) {
        revert("TODO: openPrincipal");
    }

    /// TODO: 시스템이 약속대로인지 점검한다.
    function healthy() external view returns (bool) {
        revert("TODO: healthy");
    }
}
