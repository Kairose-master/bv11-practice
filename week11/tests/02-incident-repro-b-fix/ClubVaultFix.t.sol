// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {ClubVault} from "../src/ClubVault.sol";

/// 고친 금고에서 사고의 경로가 막히는지, 그러고도 원래 기능이 되는지 본다.
contract ClubVaultFixTest is MiniTest {
    address internal constant OPERATOR = address(uint160(uint256(keccak256("bv11.week11.operator"))));
    address internal constant NEW_OPERATOR = address(uint160(uint256(keccak256("bv11.week11.newOperator"))));
    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week11.alice"))));
    address internal constant ALICE_NEW = address(uint160(uint256(keccak256("bv11.week11.aliceNew"))));
    address internal constant MALLORY = address(uint160(uint256(keccak256("bv11.week11.mallory"))));
    address internal constant SHOP = address(uint160(uint256(keccak256("bv11.week11.shop"))));

    ClubVault internal vault;

    function setUp() public {
        vault = new ClubVault(OPERATOR);
        vm.deal(address(this), 10 ether);
        vault.fundReserve{value: 10 ether}();
        vm.deal(ALICE, 5 ether);
        vm.prank(ALICE);
        vault.deposit{value: 5 ether}();
    }

    function _expectNotOwner(address caller) internal {
        vm.expectRevert(abi.encodeWithSelector(ClubVault.NotOwner.selector, caller));
    }

    function _expectNotAccountOwner(address caller, address account) internal {
        vm.expectRevert(abi.encodeWithSelector(ClubVault.NotAccountOwner.selector, caller, account));
    }

    // ---------- 운영자 ----------

    function test_Operator_OutsiderCannotTakeOver() public {
        _expectNotOwner(MALLORY);
        vm.prank(MALLORY);
        vault.setOperator(MALLORY);
        assertEq(vault.operator(), OPERATOR, unicode"운영자는 그대로");
    }

    function test_Operator_CannotHandOverByItself() public {
        _expectNotOwner(OPERATOR);
        vm.prank(OPERATOR);
        vault.setOperator(NEW_OPERATOR);
        assertEq(vault.operator(), OPERATOR, unicode"운영자도 운영자를 바꿀 수 없다");
    }

    function test_Operator_OwnerCalledThroughAnotherContract() public {
        // 주인이 보낸 거래 안에서 다른 컨트랙트(MALLORY)가 부른 경우
        _expectNotOwner(MALLORY);
        vm.prank(MALLORY, address(this));
        vault.setOperator(MALLORY);
        assertEq(vault.operator(), OPERATOR, unicode"거래를 시작한 사람이 아니라 부른 주소를 본다");
    }

    function test_Operator_OwnerStillReplaces() public {
        _expectNotOwner(MALLORY);
        vm.prank(MALLORY);
        vault.setOperator(MALLORY);

        vault.setOperator(NEW_OPERATOR);
        assertEq(vault.operator(), NEW_OPERATOR, unicode"주인은 운영자를 바꿀 수 있다");
        vm.prank(NEW_OPERATOR);
        vault.payout(SHOP, 4 ether);
        assertEq(SHOP.balance, 4 ether, unicode"새 운영자가 운영비를 내보낸다");
        assertEq(vault.reserve(), 6 ether, unicode"운영비가 그만큼 준다");
    }

    // ---------- 회원 잔액 ----------

    function test_Move_OutsiderCannotMove() public {
        _expectNotAccountOwner(MALLORY, ALICE);
        vm.prank(MALLORY);
        vault.moveBalance(ALICE, MALLORY);
        assertEq(vault.balanceOf(ALICE), 5 ether, unicode"회원 잔액은 그대로");
    }

    function test_Move_OwnerAndOperatorCannotMove() public {
        _expectNotAccountOwner(address(this), ALICE);
        vault.moveBalance(ALICE, address(this));
        _expectNotAccountOwner(OPERATOR, ALICE);
        vm.prank(OPERATOR);
        vault.moveBalance(ALICE, OPERATOR);
        assertEq(vault.balanceOf(ALICE), 5 ether, unicode"관리자도 남의 잔액은 옮길 수 없다");
    }

    function test_Move_MemberStillMovesAndWithdraws() public {
        _expectNotAccountOwner(MALLORY, ALICE);
        vm.prank(MALLORY);
        vault.moveBalance(ALICE, MALLORY);

        vm.prank(ALICE);
        vault.moveBalance(ALICE, ALICE_NEW);
        assertEq(vault.balanceOf(ALICE), 0, unicode"옛 주소는 0");
        vm.prank(ALICE_NEW);
        vault.withdraw(5 ether);
        assertEq(ALICE_NEW.balance, 5 ether, unicode"새 주소로 찾는다");
    }

    // ---------- 금고 전체 ----------

    function test_Vault_FundsStayAfterBothAttempts() public {
        vm.prank(MALLORY);
        (bool a,) = address(vault).call(abi.encodeCall(ClubVault.setOperator, (MALLORY)));
        vm.prank(MALLORY);
        (bool b,) = address(vault).call(abi.encodeCall(ClubVault.moveBalance, (ALICE, MALLORY)));
        assertFalse(a, unicode"운영자를 가로채지 못한다");
        assertFalse(b, unicode"잔액을 가로채지 못한다");
        assertEq(address(vault).balance, 15 ether, unicode"금고의 ETH 는 그대로");
        assertEq(vault.reserve() + vault.balanceOf(ALICE), 15 ether, unicode"장부도 그대로");
    }
}
