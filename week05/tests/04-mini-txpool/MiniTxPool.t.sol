// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {MiniTxPool} from "../src/MiniTxPool.sol";

contract MiniTxPoolTest is MiniTest {
    MiniTxPool pool;

    function setUp() public {
        pool = new MiniTxPool();
    }

    function check(uint256 nonce, MiniTxPool.Status expected) internal view {
        assertEq(uint256(pool.status(nonce)), uint256(expected), "wrong nonce status");
    }

    function test_InOrder() public {
        pool.add(0);
        check(0, MiniTxPool.Status.Pending);
        pool.add(1);
        pool.add(2);
        check(0, MiniTxPool.Status.Pending);
        check(1, MiniTxPool.Status.Pending);
        check(2, MiniTxPool.Status.Pending);
        check(3, MiniTxPool.Status.Missing);
    }

    function test_MissingFirst() public {
        pool.add(1);
        check(0, MiniTxPool.Status.Missing);
        check(1, MiniTxPool.Status.Queue);
        pool.add(0);
        check(0, MiniTxPool.Status.Pending);
        check(1, MiniTxPool.Status.Pending);
    }

    function test_QueuedPredecessor() public {
        pool.add(0);
        pool.add(2);
        pool.add(3);
        check(0, MiniTxPool.Status.Pending);
        check(1, MiniTxPool.Status.Missing);
        check(2, MiniTxPool.Status.Queue);
        check(3, MiniTxPool.Status.Queue);
    }

    function test_PromoteRun() public {
        pool.add(0);
        pool.add(4);
        pool.add(3);
        pool.add(2);
        pool.add(1);
        for (uint256 i = 0; i <= 4; ++i) {
            check(i, MiniTxPool.Status.Pending);
        }
    }

    function test_StopAtNextGap() public {
        pool.add(4);
        pool.add(2);
        pool.add(0);
        pool.add(1);
        check(2, MiniTxPool.Status.Pending);
        check(3, MiniTxPool.Status.Missing);
        check(4, MiniTxPool.Status.Queue);
        pool.add(3);
        check(3, MiniTxPool.Status.Pending);
        check(4, MiniTxPool.Status.Pending);
    }

    function test_FillLaterGapFirst() public {
        pool.add(3);
        pool.add(0);
        pool.add(2);
        check(2, MiniTxPool.Status.Queue);
        check(3, MiniTxPool.Status.Queue);
        pool.add(1);
        check(2, MiniTxPool.Status.Pending);
        check(3, MiniTxPool.Status.Pending);
    }
}
