// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Quota} from "../src/Quota.sol";

contract QuotaTest is MiniTest {
    Quota internal quota;

    function setUp() public {
        quota = new Quota();
    }

    function test_InitialState() public view {
        assertEq(quota.owner(), address(this), "owner");
        assertEq(quota.remaining(), 100, "initial quota");
    }
    // TODO: use 호출 전후를 비교하고 거절되는 경우도 확인한다.
}
