// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {MerkleTree} from "../src/MerkleTree.sol";

contract MerkleTreeTest is MiniTest {
    MerkleTree internal mt;

    function setUp() public {
        mt = new MerkleTree();
    }

    // 테스트가 기대값을 따로 계산할 때 쓰는 명세 공식
    function _leaf(bytes memory data) internal pure returns (bytes32) {
        return keccak256(bytes.concat(bytes1(0x00), data));
    }

    function _pair(bytes32 l, bytes32 r) internal pure returns (bytes32) {
        return keccak256(bytes.concat(bytes1(0x01), l, r));
    }

    function _leaves(uint256 n) internal pure returns (bytes[] memory a) {
        a = new bytes[](n);
        for (uint256 i = 0; i < n; i++) {
            a[i] = abi.encodePacked("account-", bytes1(uint8(0x61 + i)), ":", i * 10);
        }
    }

    function _four() internal pure returns (bytes[] memory a) {
        a = new bytes[](4);
        a[0] = "alice:10";
        a[1] = "bob:20";
        a[2] = "carol:30";
        a[3] = "dave:40";
    }

    // ---------- hashLeaf / hashPair ----------

    function test_HashLeaf_Spec() public view {
        bytes memory d = "alice:10";
        assertEq(mt.hashLeaf(d), _leaf(d), unicode"hashLeaf 는 keccak256(0x00 || data)");
    }

    function test_HashPair_SpecAndOrder() public view {
        bytes32 a = keccak256("a");
        bytes32 b = keccak256("b");
        assertEq(mt.hashPair(a, b), _pair(a, b), unicode"hashPair 는 keccak256(0x01 || left || right)");
        assertNotEq(mt.hashPair(a, b), mt.hashPair(b, a), unicode"왼쪽과 오른쪽을 바꾸면 결과가 달라야 한다");
    }

    // ---------- computeRoot ----------

    function test_Root_SingleLeaf() public view {
        bytes[] memory one = new bytes[](1);
        one[0] = "solo";
        assertEq(mt.computeRoot(one), _leaf("solo"), unicode"잎이 하나면 루트는 그 잎의 해시");
    }

    function test_Root_TwoLeaves() public view {
        bytes[] memory two = new bytes[](2);
        two[0] = "left";
        two[1] = "right";
        assertEq(mt.computeRoot(two), _pair(_leaf("left"), _leaf("right")), unicode"잎 두 개의 루트");
    }

    function test_Root_FourLeaves() public view {
        bytes[] memory a = _four();
        bytes32 expected = _pair(_pair(_leaf(a[0]), _leaf(a[1])), _pair(_leaf(a[2]), _leaf(a[3])));
        assertEq(mt.computeRoot(a), expected, unicode"잎 네 개의 루트");
    }

    function test_Root_ChangesWhenOneLeafChanges() public view {
        bytes[] memory a = _leaves(8);
        bytes32 before = mt.computeRoot(a);
        a[5] = "account-f:5000";
        assertNotEq(mt.computeRoot(a), before, unicode"잎 하나가 바뀌면 루트가 바뀌어야 한다");
    }

    function test_Root_RevertsOnEmpty() public {
        vm.expectRevert(MerkleTree.EmptyLeaves.selector);
        mt.computeRoot(new bytes[](0));
    }

    function test_Root_RevertsOnNonPowerOfTwo() public {
        vm.expectRevert(abi.encodeWithSelector(MerkleTree.NotPowerOfTwo.selector, 3));
        mt.computeRoot(_leaves(3));
        vm.expectRevert(abi.encodeWithSelector(MerkleTree.NotPowerOfTwo.selector, 6));
        mt.computeRoot(_leaves(6));
    }

    // ---------- getProof ----------

    function test_Proof_LengthIsLog2() public view {
        assertEq(mt.getProof(_leaves(1), 0).length, 0, unicode"잎 1개: 형제 0개");
        assertEq(mt.getProof(_leaves(2), 1).length, 1, unicode"잎 2개: 형제 1개");
        assertEq(mt.getProof(_leaves(8), 5).length, 3, unicode"잎 8개: 형제 3개");
    }

    function test_Proof_SiblingsForIndex2Of4() public view {
        bytes[] memory a = _four();
        bytes32[] memory p = mt.getProof(a, 2);
        assertEq(p.length, 2, unicode"잎 4개: 형제 2개");
        assertEq(p[0], _leaf(a[3]), unicode"첫 형제는 같은 층의 짝(잎 3)");
        assertEq(p[1], _pair(_leaf(a[0]), _leaf(a[1])), unicode"둘째 형제는 윗층의 짝(잎 0·1 의 부모)");
    }

    function test_Proof_RevertsOutOfRange() public {
        vm.expectRevert(abi.encodeWithSelector(MerkleTree.IndexOutOfRange.selector, 4, 4));
        mt.getProof(_four(), 4);
    }

    function test_Proof_RevertsOnNonPowerOfTwo() public {
        vm.expectRevert(abi.encodeWithSelector(MerkleTree.NotPowerOfTwo.selector, 5));
        mt.getProof(_leaves(5), 0);
    }

    // ---------- verify ----------

    function test_Verify_EveryLeafOf8() public view {
        bytes[] memory a = _leaves(8);
        bytes32 root = mt.computeRoot(a);
        for (uint256 i = 0; i < a.length; i++) {
            assertTrue(mt.verify(root, a[i], i, mt.getProof(a, i)), unicode"모든 잎이 자기 증명으로 통과해야 한다");
        }
    }

    function test_Verify_SingleLeafEmptyProof() public view {
        bytes[] memory one = new bytes[](1);
        one[0] = "solo";
        bytes32 root = mt.computeRoot(one);
        bytes32[] memory empty = new bytes32[](0);
        assertTrue(mt.verify(root, "solo", 0, empty), unicode"잎 1개, 빈 증명, index 0 은 통과");
        assertFalse(mt.verify(root, "solo", 1, empty), unicode"빈 증명인데 index 1 은 있을 수 없다");
    }

    function test_Verify_WrongIndexFails() public view {
        bytes[] memory a = _four();
        bytes32 root = mt.computeRoot(a);
        bytes32[] memory p = mt.getProof(a, 2);
        assertFalse(mt.verify(root, a[2], 3, p), unicode"위치가 틀리면 실패해야 한다(좌우 순서)");
    }

    function test_Verify_TamperedDataFails() public view {
        bytes[] memory a = _four();
        bytes32 root = mt.computeRoot(a);
        bytes32[] memory p = mt.getProof(a, 1);
        assertFalse(mt.verify(root, "bob:2000", 1, p), unicode"잎 데이터가 바뀌면 실패해야 한다");
    }

    function test_Verify_RejectsIndexBeyondTree() public view {
        bytes[] memory a = _leaves(8);
        bytes32 root = mt.computeRoot(a);
        bytes32[] memory p = mt.getProof(a, 1);
        // 9 의 아래 세 비트는 1 과 같다. 받아들이면 "잎 9 번"이라는 없는 위치를 증명한 셈이 된다.
        assertFalse(mt.verify(root, a[1], 1 + 8, p), unicode"증명 길이로 표현할 수 없는 index 는 실패해야 한다");
    }

    function test_Verify_RejectsInternalNodeAsLeaf() public view {
        bytes[] memory a = _four();
        bytes32 root = mt.computeRoot(a);
        // 공격자는 컨트랙트가 쓰는 해시 함수를 그대로 쓴다.
        // 잎 0·1 의 해시를 이어 붙인 64바이트를 "잎 데이터"라고 내민다. 증명은 윗층 형제 하나뿐이다.
        bytes memory fake = bytes.concat(mt.hashLeaf(a[0]), mt.hashLeaf(a[1]));
        bytes32[] memory p = new bytes32[](1);
        p[0] = mt.hashPair(mt.hashLeaf(a[2]), mt.hashLeaf(a[3]));
        assertFalse(mt.verify(root, fake, 0, p), unicode"내부 노드를 잎으로 속일 수 없어야 한다(도메인 구분)");
    }

    function testFuzz_ProofRoundTrip(uint256 seed, uint8 rawIndex) public view {
        bytes[] memory a = new bytes[](16);
        for (uint256 i = 0; i < 16; i++) {
            a[i] = abi.encode(seed, i);
        }
        uint256 idx = uint256(rawIndex) % 16;
        bytes32 root = mt.computeRoot(a);
        assertTrue(mt.verify(root, a[idx], idx, mt.getProof(a, idx)), unicode"임의 데이터에서도 증명 왕복이 통과해야 한다");
        uint256 other = (idx + 1) % 16;
        assertFalse(mt.verify(root, a[other], idx, mt.getProof(a, idx)), unicode"다른 잎 데이터로는 통과하면 안 된다");
    }
}
