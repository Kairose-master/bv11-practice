// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/RoleGate.sol";

contract FreeGift {
    RoleGate internal g;
    address internal thief;

    constructor(RoleGate g_, address thief_) {
        g = g_;
        thief = thief_;
    }

    // 출납 담당이 선물인 줄 알고 누른다
    function claim() external {
        g.pay(thief, 10);
    }
}

contract RoleGateTest is UnitTest {
    event RoleChanged(bytes32 indexed role, address indexed who, bool on);

    RoleGate internal g;
    address internal admin = who("admin");
    address internal cash = who("treasurer");
    address internal other = who("other");
    bytes32 internal constant ADMIN = keccak256("ADMIN");
    bytes32 internal constant TREASURER = keccak256("TREASURER");

    function setUp() public {
        g = new RoleGate();
        vm.deal(address(g), 100);
    }

    function _ready() internal {
        g.initialize(admin);
        vm.prank(admin);
        g.grant(TREASURER, cash);
    }

    function _missing(bytes32 role) internal {
        vm.expectRevert(abi.encodeWithSelector(RoleGate.Missing.selector, role));
    }

    function test_Initialize_OnlyDeployerOnce() public {
        vm.expectRevert(RoleGate.NotDeployer.selector);
        vm.prank(other);
        g.initialize(other);
        vm.expectRevert(RoleGate.ZeroAddress.selector);
        g.initialize(address(0));
        g.initialize(admin);
        assertTrue(g.hasRole(ADMIN, admin), unicode"첫 관리자");
        assertFalse(g.hasRole(ADMIN, address(this)), unicode"배포자에게는 남지 않는다");
        assertEq(g.adminCount(), 1, unicode"한 명");
        vm.expectRevert(RoleGate.AlreadyInitialized.selector);
        g.initialize(other);
    }

    function test_Grant_OnlyAdmin() public {
        _ready();
        _missing(ADMIN);
        vm.prank(cash);
        g.grant(ADMIN, cash);
        _missing(ADMIN);
        vm.prank(other);
        g.revoke(TREASURER, cash);
        vm.expectRevert(RoleGate.ZeroAddress.selector);
        vm.prank(admin);
        g.grant(TREASURER, address(0));
    }

    function test_Pay_OnlyTreasurer() public {
        _ready();
        vm.prank(cash);
        g.pay(other, 30);
        assertEq(other.balance, 30, unicode"보낸 돈");
        _missing(TREASURER);
        vm.prank(admin);
        g.pay(other, 1);
        vm.expectRevert(RoleGate.NotEnough.selector);
        vm.prank(cash);
        g.pay(other, 71);
    }

    function test_Pay_StopsPhishing() public {
        _ready();
        FreeGift gift = new FreeGift(g, other);
        _missing(TREASURER);
        vm.prank(cash, cash); // msg.sender 와 tx.origin 이 모두 출납 담당
        gift.claim();
        assertEq(other.balance, 0, unicode"돈이 나가지 않는다");
    }

    function test_Revoke_TakesEffect() public {
        _ready();
        vm.expectEmit(true, true, false, true, address(g));
        emit RoleChanged(TREASURER, cash, false);
        vm.prank(admin);
        g.revoke(TREASURER, cash);
        _missing(TREASURER);
        vm.prank(cash);
        g.pay(other, 1);
    }

    function test_LastAdmin_CannotLeave() public {
        _ready();
        vmx.startPrank(admin);
        g.grant(ADMIN, admin); // 이미 관리자. 수가 늘면 안 된다
        assertEq(g.adminCount(), 1, unicode"그대로 한 명");
        vm.expectRevert(RoleGate.LastAdmin.selector);
        g.revoke(ADMIN, admin);
        g.revoke(ADMIN, other); // 관리자가 아닌 사람을 빼는 것은 아무 일도 아니다
        assertEq(g.adminCount(), 1, unicode"여전히 한 명");
        g.grant(ADMIN, other);
        g.revoke(ADMIN, admin);
        vmx.stopPrank();
        assertEq(g.adminCount(), 1, unicode"넘겨주고 나갔다");
        assertTrue(g.hasRole(ADMIN, other), unicode"새 관리자");
    }
}
