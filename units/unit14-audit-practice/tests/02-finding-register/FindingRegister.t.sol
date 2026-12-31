// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/FindingRegister.sol";

contract FindingRegisterTest is UnitTest {
    FindingRegister internal r;
    address internal aud = who("auditor");
    address internal dev = who("developer");

    function setUp() public {
        r = new FindingRegister(aud, dev);
    }

    function _submit(bytes32 t, uint8 i, uint8 l) internal returns (uint256) {
        vm.prank(aud);
        return r.submit(t, i, l, "proof");
    }

    function _fix(uint256 id) internal {
        vm.prank(dev);
        r.fix(id, "patch");
    }

    function _recheck(uint256 id, bool ok) internal {
        vm.prank(aud);
        r.recheck(id, ok);
    }

    function _state(uint256 id) internal view returns (uint256) {
        (, FindingRegister.State s,,) = r.findings(id);
        return uint256(s);
    }

    function test_Severity_WholeTable() public {
        uint8[9] memory want = [1, 1, 2, 1, 2, 3, 2, 3, 4];
        for (uint8 i = 0; i < 9; i++) {
            assertEq(r.severityOf(i / 3 + 1, i % 3 + 1), want[i], unicode"표와 같다");
        }
        vm.expectRevert(FindingRegister.BadScore.selector);
        r.severityOf(0, 1);
        vm.expectRevert(FindingRegister.BadScore.selector);
        r.severityOf(1, 4);
    }

    function test_Submit_NeedsProofAndRole() public {
        vm.expectRevert(FindingRegister.NotAuditor.selector);
        vm.prank(dev);
        r.submit("t", 1, 1, "proof");
        vm.expectRevert(FindingRegister.ProofRequired.selector);
        vm.prank(aud);
        r.submit("t", 1, 1, 0);
        assertEq(_submit("t", 3, 3), 1, unicode"첫 번호");
        (uint8 sev,, bytes32 proof,) = r.findings(1);
        assertEq(sev, 4, unicode"등급");
        assertEq(proof, "proof", unicode"증명");
    }

    function test_Submit_RejectsDuplicate() public {
        _submit("t", 1, 1);
        vm.expectRevert(abi.encodeWithSelector(FindingRegister.Duplicate.selector, uint256(1)));
        _submit("t", 3, 3);
        assertEq(r.count(), 1, unicode"하나만");
    }

    function test_Ship_BlockedUntilVerified() public {
        assertTrue(r.canShip(), unicode"발견이 없으면 참");
        _submit("t", 3, 2);
        assertFalse(r.canShip(), unicode"High 가 열려 있다");
        _fix(1);
        assertFalse(r.canShip(), unicode"고쳤다는 말만으로는 안 된다");
        _recheck(1, true);
        assertEq(_state(1), 3, "Verified");
        assertTrue(r.canShip(), unicode"다시 확인하면 된다");
    }

    function test_Recheck_CanReopen() public {
        _submit("t", 2, 2);
        _fix(1);
        _recheck(1, false);
        assertEq(_state(1), 1, unicode"다시 Open");
        assertFalse(r.canShip(), unicode"계속 막는다");
        _fix(1);
        _recheck(1, true);
        assertTrue(r.canShip(), unicode"한 번만 센다");
    }

    function test_Accept_OnlyBelowHighWithReason() public {
        _submit("m", 2, 2);
        _submit("h", 3, 2);
        vmx.startPrank(dev);
        vm.expectRevert(FindingRegister.ReasonRequired.selector);
        r.accept(1, 0);
        r.accept(1, "why");
        vm.expectRevert(FindingRegister.CannotAccept.selector);
        r.accept(2, "why");
        vm.expectRevert(FindingRegister.WrongState.selector);
        r.accept(1, "again");
        vmx.stopPrank();
        assertEq(r.blocking(), 1, unicode"High 하나가 남았다");
        (,,, bytes32 reason) = r.findings(1);
        assertEq(reason, "why", unicode"까닭이 남는다");
    }

    function test_Low_DoesNotBlock() public {
        _submit("l", 1, 2);
        assertTrue(r.canShip(), unicode"Low 는 막지 않는다");
        vm.prank(dev);
        r.accept(1, "why");
        assertTrue(r.canShip(), unicode"받아들여도 그대로");
    }

    function test_Roles_AndStates() public {
        _submit("t", 2, 2);
        vm.expectRevert(FindingRegister.NotDeveloper.selector);
        vm.prank(aud);
        r.fix(1, "p");
        vm.expectRevert(FindingRegister.WrongState.selector);
        _recheck(1, true);
        _fix(1);
        vm.expectRevert(FindingRegister.NotAuditor.selector);
        vm.prank(dev);
        r.recheck(1, true);
        vm.expectRevert(FindingRegister.WrongState.selector);
        _fix(9);
    }
}
