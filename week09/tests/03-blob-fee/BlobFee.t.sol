// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {BlobFee} from "../src/BlobFee.sol";

contract BlobFeeTest is MiniTest {
    uint256 internal constant BLOB = 131_072;
    uint256 internal constant TARGET = 393_216;

    BlobFee internal bf;

    function setUp() public {
        bf = new BlobFee();
    }

    function _counts(uint256 blocks, uint256 each) internal pure returns (uint256[] memory c) {
        c = new uint256[](blocks);
        for (uint256 i = 0; i < blocks; i++) {
            c[i] = each;
        }
    }

    // ---------- 초과 블롭 가스 ----------

    function test_NextExcess_AccumulatesAboveTarget() public view {
        assertEq(bf.nextExcess(0, 6 * BLOB), 3 * BLOB, unicode"가득 찬 블록 뒤에는 3 블롭만큼 쌓인다");
        assertEq(bf.nextExcess(3 * BLOB, 6 * BLOB), 6 * BLOB, unicode"이미 쌓인 양에 더한다");
        assertEq(bf.nextExcess(3 * BLOB, 4 * BLOB), 4 * BLOB, unicode"목표를 넘은 만큼만 더한다");
    }

    function test_NextExcess_DecreasesBelowTarget() public view {
        assertEq(bf.nextExcess(5 * BLOB, 0), 2 * BLOB, unicode"빈 블록 뒤에는 3 블롭만큼 준다");
        assertEq(bf.nextExcess(5 * BLOB, 2 * BLOB), 4 * BLOB, unicode"목표에 모자란 만큼 준다");
    }

    function test_NextExcess_FloorsAtZero() public view {
        assertEq(bf.nextExcess(0, 0), 0, unicode"0 아래로 내려가지 않는다");
        assertEq(bf.nextExcess(BLOB, BLOB), 0, unicode"합이 목표보다 적으면 0");
        assertEq(bf.nextExcess(BLOB, 2 * BLOB), 0, unicode"합이 목표와 같으면 0");
        assertEq(bf.nextExcess(BLOB + 1, 2 * BLOB), 1, unicode"목표를 1 넘으면 1");
    }

    function test_NextExcess_TargetKeepsLevel() public view {
        assertEq(bf.nextExcess(7 * BLOB, TARGET), 7 * BLOB, unicode"목표만큼 쓰면 그대로다");
    }

    // ---------- 지수 근사 ----------

    function test_FakeExponential_SmallVectors() public view {
        assertEq(bf.fakeExponential(1, 0, 1), 1, unicode"e^0");
        assertEq(bf.fakeExponential(38_493, 0, 1_000), 38_493, unicode"38493 × e^0");
        assertEq(bf.fakeExponential(0, 1_234, 2_345), 0, unicode"factor 가 0");
        assertEq(bf.fakeExponential(1, 2, 1), 6, unicode"e^2, 분모 1");
        assertEq(bf.fakeExponential(1, 3, 1), 16, unicode"e^3, 분모 1");
        assertEq(bf.fakeExponential(1, 6, 2), 18, unicode"e^3, 분모 2");
        assertEq(bf.fakeExponential(1, 5, 2), 11, unicode"e^2.5");
        assertEq(bf.fakeExponential(2, 5, 2), 23, unicode"2 × e^2.5");
        assertEq(bf.fakeExponential(10, 8, 2), 542, unicode"10 × e^4");
    }

    function test_FakeExponential_LargeVector() public view {
        assertEq(bf.fakeExponential(1, 50_000_000, 2_225_652), 5_709_098_764, unicode"항이 많이 필요한 값");
    }

    // ---------- 블롭 가스 가격 ----------

    function test_BlobBaseFee_StartsAtMinimum() public view {
        assertEq(bf.blobBaseFee(0), 1, unicode"초과량이 없으면 최저 1 wei");
        assertEq(bf.blobBaseFee(TARGET), 1, unicode"조금 쌓여도 내림해서 1 wei");
    }

    function test_BlobBaseFee_FirstStepBoundary() public view {
        assertEq(bf.blobBaseFee(2_314_057), 1, unicode"아직 1 wei");
        assertEq(bf.blobBaseFee(2_314_058), 2, unicode"여기서 처음 2 wei");
    }

    function test_BlobBaseFee_GrowsExponentially() public view {
        assertEq(bf.blobBaseFee(10 * TARGET), 3, unicode"가득 찬 블록 10개 뒤");
        assertEq(bf.blobBaseFee(20 * TARGET), 10, unicode"가득 찬 블록 20개 뒤");
        assertEq(bf.blobBaseFee(100 * TARGET), 130_392, unicode"가득 찬 블록 100개 뒤");
        assertEq(bf.blobBaseFee(150 * TARGET), 47_084_637, unicode"가득 찬 블록 150개 뒤");
    }

    // ---------- 거래가 내는 블롭 수수료 ----------

    function test_BlobFee_CountsBlobGas() public view {
        assertEq(bf.blobFee(0, 1), BLOB, unicode"블롭 1개, 1 wei");
        assertEq(bf.blobFee(20 * TARGET, 2), 2 * BLOB * 10, unicode"블롭 2개, 10 wei");
        assertEq(bf.blobFee(0, 6), 6 * BLOB, unicode"최대 6개까지 된다");
    }

    function test_BlobFee_RejectsZeroAndTooMany() public {
        vm.expectRevert(BlobFee.NoBlobs.selector);
        bf.blobFee(0, 0);
        vm.expectRevert(abi.encodeWithSelector(BlobFee.TooManyBlobs.selector, uint256(7)));
        bf.blobFee(0, 7);
    }

    // ---------- 여러 블록 ----------

    function test_ExcessAfter_FullThenEmpty() public view {
        assertEq(bf.excessAfter(0, _counts(4, 6)), 4 * TARGET, unicode"가득 찬 블록 네 개");
        assertEq(bf.excessAfter(4 * TARGET, _counts(3, 0)), TARGET, unicode"빈 블록 세 개");
        assertEq(bf.excessAfter(5 * BLOB, _counts(0, 0)), 5 * BLOB, unicode"블록이 없으면 그대로");
    }

    function test_ExcessAfter_FloorsEveryBlock() public view {
        // 빈 블록 두 개를 먼저 지나도 "미리 덜 쓴 양" 이 저축되지 않는다.
        uint256[] memory c = new uint256[](3);
        c[2] = 6;
        assertEq(bf.excessAfter(0, c), TARGET, unicode"0 에서 멈춘 뒤 다시 쌓인다");
    }

    function test_ExcessAfter_RejectsTooMany() public {
        uint256[] memory c = _counts(2, 6);
        c[1] = 7;
        vm.expectRevert(abi.encodeWithSelector(BlobFee.TooManyBlobs.selector, uint256(7)));
        bf.excessAfter(0, c);
    }

    function testFuzz_NextExcess_MatchesRule(uint64 excess, uint8 blobs) public view {
        uint256 used = uint256(blobs % 7) * BLOB;
        uint256 total = uint256(excess) + used;
        uint256 want = total > TARGET ? total - TARGET : 0;
        assertEq(bf.nextExcess(excess, used), want, unicode"max(0, 부모 초과량 + 부모 사용량 - 목표)");
    }
}
