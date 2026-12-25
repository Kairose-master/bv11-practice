// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {BaseFee} from "../src/BaseFee.sol";

contract BaseFeeTest is MiniTest {
    BaseFee internal bf;

    uint256 internal constant GWEI = 1e9;
    uint256 internal constant LIMIT = 30_000_000;
    uint256 internal constant TARGET = 15_000_000;

    function setUp() public {
        bf = new BaseFee();
    }

    // ---------- gasTarget ----------

    function test_Target_IsHalfLimit() public view {
        assertEq(bf.ELASTICITY_MULTIPLIER(), 2, unicode"탄력 배수는 2");
        assertEq(bf.BASE_FEE_MAX_CHANGE_DENOMINATOR(), 8, unicode"변화 폭 분모는 8");
        assertEq(bf.gasTarget(LIMIT), TARGET, unicode"목표 가스는 한도의 절반");
        assertEq(bf.gasTarget(3), 1, unicode"한도가 홀수면 나머지를 버린다");
    }

    // ---------- nextBaseFee: README 예시 ----------

    function test_Next_AtTargetUnchanged() public view {
        assertEq(bf.nextBaseFee(100 * GWEI, TARGET, LIMIT), 100 * GWEI, unicode"목표만큼 쓰면 그대로");
    }

    function test_Next_FullBlockRisesOneEighth() public view {
        assertEq(bf.nextBaseFee(100 * GWEI, LIMIT, LIMIT), 112_500_000_000, unicode"한도를 꽉 채우면 1/8 (12.5%) 오른다");
    }

    function test_Next_EmptyBlockFallsOneEighth() public view {
        assertEq(bf.nextBaseFee(100 * GWEI, 0, LIMIT), 87_500_000_000, unicode"빈 블록이면 1/8 내린다");
    }

    function test_Next_PartialAboveTarget() public view {
        // 목표보다 7,500,000 (목표의 절반) 더 썼다. 1/8 의 절반인 6.25% 오른다.
        assertEq(bf.nextBaseFee(100 * GWEI, 22_500_000, LIMIT), 106_250_000_000, unicode"초과분 비율 × 1/8 만큼 오른다");
    }

    function test_Next_PartialBelowTarget() public view {
        assertEq(bf.nextBaseFee(100 * GWEI, 7_500_000, LIMIT), 93_750_000_000, unicode"부족분 비율 × 1/8 만큼 내린다");
    }

    // ---------- 정수 나눗셈 ----------

    function test_Next_AboveTargetRisesAtLeastOne() public view {
        // 7 × 1 / 15,000,000 / 8 은 0 이다. 그래도 목표를 넘었으면 1 wei 는 오른다.
        assertEq(bf.nextBaseFee(7, TARGET + 1, LIMIT), 8, unicode"목표를 넘으면 적어도 1 wei 오른다");
        assertEq(bf.nextBaseFee(0, LIMIT, LIMIT), 1, unicode"기본 수수료가 0 이어도 목표를 넘으면 1 이 된다");
    }

    function test_Next_BelowTargetRoundsDown() public view {
        assertEq(bf.nextBaseFee(7, TARGET - 1, LIMIT), 7, unicode"내릴 몫이 1 wei 가 안 되면 그대로");
        assertEq(bf.nextBaseFee(100, 0, LIMIT), 88, unicode"100 / 8 = 12 (나머지 버림), 100 - 12 = 88");
    }

    // ---------- 사전조건 ----------

    function test_Next_RevertsWhenGasUsedOverLimit() public {
        vm.expectRevert(abi.encodeWithSelector(BaseFee.GasUsedOverLimit.selector, LIMIT + 1, LIMIT));
        bf.nextBaseFee(100 * GWEI, LIMIT + 1, LIMIT);
    }

    function test_Next_RevertsWhenTargetZero() public {
        vm.expectRevert(abi.encodeWithSelector(BaseFee.ZeroGasTarget.selector, 1));
        bf.nextBaseFee(100 * GWEI, 0, 1);
        // 둘 다 어기면 목표 가스 검사가 먼저다.
        vm.expectRevert(abi.encodeWithSelector(BaseFee.ZeroGasTarget.selector, 1));
        bf.nextBaseFee(100 * GWEI, 2, 1);
    }

    // ---------- afterBlocks ----------

    function test_Sequence_FullBlocks() public view {
        uint256[] memory none = new uint256[](0);
        assertEq(bf.afterBlocks(100 * GWEI, LIMIT, none), 100 * GWEI, unicode"블록이 없으면 그대로");

        uint256[] memory full = new uint256[](3);
        full[0] = LIMIT;
        full[1] = LIMIT;
        full[2] = LIMIT;
        assertEq(bf.afterBlocks(100 * GWEI, LIMIT, full), 142_382_812_500, unicode"꽉 찬 블록 셋: 100 -> 112.5 -> 126.5625 -> 142.3828125 gwei");
    }

    function test_Sequence_FullThenEmptyNotBackToStart() public view {
        uint256[] memory seq = new uint256[](2);
        seq[0] = LIMIT;
        seq[1] = 0;
        assertEq(bf.afterBlocks(100 * GWEI, LIMIT, seq), 98_437_500_000, unicode"12.5% 올랐다가 12.5% 내리면 처음보다 낮다");
    }

    // ---------- 변화 폭 ----------

    function test_Next_ChangeBoundedTable() public view {
        uint256[6] memory bases = [uint256(0), 1, 7, 8, 100 * GWEI, 2 ** 64];
        uint256[7] memory useds = [uint256(0), 1, TARGET - 1, TARGET, TARGET + 1, LIMIT - 1, LIMIT];
        for (uint256 i = 0; i < bases.length; i++) {
            for (uint256 j = 0; j < useds.length; j++) {
                uint256 b = bases[i];
                uint256 u = useds[j];
                uint256 next = bf.nextBaseFee(b, u, LIMIT);
                if (u == TARGET) {
                    assertEq(next, b, unicode"목표와 같으면 그대로");
                } else if (u > TARGET) {
                    assertTrue(next >= b, unicode"목표보다 많이 쓰면 내려가지 않는다");
                    uint256 cap = b / 8 > 1 ? b / 8 : 1;
                    assertTrue(next - b <= cap, unicode"한 블록에 1/8 (또는 1 wei) 넘게 오르지 않는다");
                } else {
                    assertTrue(next <= b, unicode"목표보다 적게 쓰면 오르지 않는다");
                    assertTrue(b - next <= b / 8, unicode"한 블록에 1/8 넘게 내리지 않는다");
                }
            }
        }
    }
}
