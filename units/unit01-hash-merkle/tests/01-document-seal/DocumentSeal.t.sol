// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/DocumentSeal.sol";

contract DocumentSealTest is UnitTest {
    event Sealed(address indexed author, bytes32 indexed fingerprint, bytes32 previous);

    DocumentSeal internal d;
    address internal hayun = who("hayun");
    address internal junho = who("junho");

    function setUp() public {
        d = new DocumentSeal();
        vmx.warp(1_000);
    }

    function _seal(address by, bytes32 fp) internal {
        vm.prank(by);
        d.seal(fp);
    }

    function test_Fingerprint_MatchesSpec() public view {
        assertEq(d.fingerprint("a", "b"), keccak256(abi.encode("a", "b")), unicode"공식과 같다");
    }

    function test_Fingerprint_KeepsBoundary() public view {
        assertNotEq(d.fingerprint(unicode"보고", unicode"서 초안"), d.fingerprint(unicode"보고서", unicode" 초안"), unicode"경계가 다르면 다른 문서");
    }

    function test_Seal_RecordsAuthorTimeAndPrevious() public {
        _seal(hayun, "v1");
        vmx.warp(2_000);
        _seal(hayun, "v2");
        (address author, uint64 at, bytes32 prev) = d.seals("v2");
        assertEq(author, hayun, unicode"올린 사람");
        assertEq(at, 2_000, unicode"올린 시각");
        assertEq(prev, "v1", unicode"직전 판본");
        assertEq(d.latest(hayun), "v2", unicode"마지막 판본");
    }

    function test_Seal_EmitsEvent() public {
        _seal(hayun, "v1");
        vm.expectEmit(true, true, true, true, address(d));
        emit Sealed(hayun, "v2", "v1");
        _seal(hayun, "v2");
    }

    function test_Seal_RejectsDuplicateFromAnyone() public {
        _seal(hayun, "v1");
        vm.expectRevert(DocumentSeal.AlreadySealed.selector);
        _seal(junho, "v1");
        (address author,,) = d.seals("v1");
        assertEq(author, hayun, unicode"처음 올린 사람이 남는다");
    }

    function test_Seal_RejectsZero() public {
        vm.expectRevert(DocumentSeal.EmptyFingerprint.selector);
        _seal(hayun, 0);
    }

    function test_Matches_OnlySealedContent() public {
        bytes32 fp = d.fingerprint(unicode"규칙", unicode"본문");
        assertFalse(d.matches(fp, unicode"규칙", unicode"본문"), unicode"등록 전에는 거짓");
        _seal(hayun, fp);
        assertTrue(d.matches(fp, unicode"규칙", unicode"본문"), unicode"같은 내용");
        assertFalse(d.matches(fp, unicode"규칙", unicode"본문."), unicode"한 글자만 달라도 거짓");
    }

    function test_Depth_CountsEachPersonSeparately() public {
        _seal(hayun, "h1");
        _seal(junho, "j1");
        _seal(hayun, "h2");
        _seal(hayun, "h3");
        assertEq(d.depth("h3"), 3, unicode"하윤의 세 번째 판");
        assertEq(d.depth("j1"), 1, unicode"준호의 첫 판");
        assertEq(d.depth("none"), 0, unicode"없는 판본");
    }
}
