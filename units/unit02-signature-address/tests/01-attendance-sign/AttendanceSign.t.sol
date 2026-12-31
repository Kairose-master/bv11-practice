// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/AttendanceSign.sol";

contract AttendanceSignTest is UnitTest {
    uint256 internal constant KEY = 0xA11CE;
    AttendanceSign internal book;
    address internal student;

    function setUp() public {
        book = new AttendanceSign();
        book.setOpen(1, true);
        student = vm.addr(KEY);
    }

    function _digest(address target, uint256 session, address who_) internal pure returns (bytes32) {
        return keccak256(
            abi.encodePacked("\x19Ethereum Signed Message:\n32", keccak256(abi.encode(target, session, who_)))
        );
    }

    function _checkIn(uint256 session, address who_, uint256 key, bytes32 digest) internal {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, digest);
        vm.prank(who("leader"));
        book.checkIn(session, who_, v, r, s);
    }

    function test_Digest_MatchesSpec() public view {
        assertEq(book.digestOf(1, student), _digest(address(book), 1, student), unicode"머리말을 붙인 다이제스트");
    }

    function test_CheckIn_AcceptsWalletSignature() public {
        _checkIn(1, student, KEY, _digest(address(book), 1, student));
        assertTrue(book.attended(1, student), unicode"출석이 적힌다");
        assertEq(book.countOf(1), 1, unicode"인원이 는다");
    }

    function test_CheckIn_OncePerSession() public {
        bytes32 d = _digest(address(book), 1, student);
        _checkIn(1, student, KEY, d);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(KEY, d);
        vm.expectRevert(AttendanceSign.AlreadyChecked.selector);
        book.checkIn(1, student, v, r, s);
        assertEq(book.countOf(1), 1, unicode"한 번만 센다");
    }

    function test_CheckIn_SignatureIsBoundToSession() public {
        book.setOpen(2, true);
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(KEY, _digest(address(book), 1, student));
        vm.expectRevert(AttendanceSign.BadSignature.selector);
        book.checkIn(2, student, v, r, s);
    }

    function test_CheckIn_SignatureIsBoundToContract() public {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(KEY, _digest(address(0xBEEF), 1, student));
        vm.expectRevert(AttendanceSign.BadSignature.selector);
        book.checkIn(1, student, v, r, s);
    }

    function test_CheckIn_RejectsOtherSigner() public {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(0xB0B, _digest(address(book), 1, student));
        vm.expectRevert(AttendanceSign.BadSignature.selector);
        book.checkIn(1, student, v, r, s);
    }

    function test_CheckIn_GarbageIsNotZeroAddress() public {
        vm.expectRevert(AttendanceSign.BadSignature.selector);
        book.checkIn(1, address(0), 0, 0, 0);
    }

    function test_CheckIn_ClosedSessionComesFirst() public {
        vm.expectRevert(AttendanceSign.SessionClosed.selector);
        book.checkIn(9, student, 0, 0, 0);
    }
}
