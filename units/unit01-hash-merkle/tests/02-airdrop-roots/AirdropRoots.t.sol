// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/AirdropRoots.sol";

contract AirdropRootsTest is UnitTest {
    address internal a = who("a");
    address internal b = who("b");
    address internal c = who("c");
    bytes32 internal la;
    bytes32 internal lb;
    bytes32 internal lc;
    bytes32 internal ab;
    AirdropRoots internal d;

    function _leaf(address x, uint256 n) internal pure returns (bytes32) {
        return keccak256(abi.encodePacked(keccak256(abi.encode(x, n))));
    }

    function _pair(bytes32 x, bytes32 y) internal pure returns (bytes32) {
        return uint256(x) < uint256(y) ? keccak256(abi.encodePacked(x, y)) : keccak256(abi.encodePacked(y, x));
    }

    // 세 줄짜리 명단: (a, 10) (b, 20) (c, 30)
    function setUp() public {
        la = _leaf(a, 10);
        lb = _leaf(b, 20);
        lc = _leaf(c, 30);
        ab = _pair(la, lb);
        d = new AirdropRoots(_pair(ab, lc));
    }

    function _p(bytes32 x) internal pure returns (bytes32[] memory p) {
        p = new bytes32[](1);
        p[0] = x;
    }

    function _p(bytes32 x, bytes32 y) internal pure returns (bytes32[] memory p) {
        p = new bytes32[](2);
        p[0] = x;
        p[1] = y;
    }

    function test_Leaf_IsDoubleHash() public view {
        assertEq(d.leafOf(a, 10), la, unicode"두 번 해시한 잎");
    }

    function testFuzz_Pair_OrderDoesNotMatter(bytes32 x, bytes32 y) public view {
        assertEq(d.hashPair(x, y), _pair(x, y), unicode"작은 값이 앞");
        assertEq(d.hashPair(y, x), _pair(x, y), unicode"순서를 바꿔도 같다");
    }

    function test_Claim_EveryListedAccount() public {
        d.claim(a, 10, _p(lb, lc));
        d.claim(b, 20, _p(la, lc));
        d.claim(c, 30, _p(ab));
        assertEq(d.coupons(a), 10, "a");
        assertEq(d.coupons(b), 20, "b");
        assertEq(d.coupons(c), 30, "c");
    }

    function test_Claim_AnyoneMaySubmitButAccountReceives() public {
        vm.prank(who("relayer"));
        d.claim(a, 10, _p(lb, lc));
        assertEq(d.coupons(a), 10, unicode"명단의 주인이 받는다");
        assertEq(d.coupons(who("relayer")), 0, unicode"보낸 사람은 받지 않는다");
        assertTrue(d.claimed(a), unicode"주인이 받은 것으로 적힌다");
    }

    function test_Claim_OnlyOnce() public {
        d.claim(a, 10, _p(lb, lc));
        vm.expectRevert(AirdropRoots.AlreadyClaimed.selector);
        d.claim(a, 10, _p(lb, lc));
        assertEq(d.coupons(a), 10, unicode"한 번만 받는다");
    }

    function test_Claim_RejectsWrongAmountOrAccount() public {
        vm.expectRevert(AirdropRoots.InvalidProof.selector);
        d.claim(a, 11, _p(lb, lc));
        vm.expectRevert(AirdropRoots.InvalidProof.selector);
        d.claim(who("x"), 10, _p(lb, lc));
        assertFalse(d.claimed(a), unicode"실패하면 기록하지 않는다");
    }

    function test_Verify_SingleLineList() public {
        AirdropRoots one = new AirdropRoots(la);
        assertTrue(one.verify(la, new bytes32[](0)), unicode"루트가 곧 잎");
        assertFalse(one.verify(lb, new bytes32[](0)), unicode"다른 줄");
    }

    function test_Verify_ProofOrderMatters() public view {
        assertTrue(d.verify(la, _p(lb, lc)), unicode"아래에서 위로");
        assertFalse(d.verify(la, _p(lc, lb)), unicode"층을 바꾸면 틀린다");
    }
}
