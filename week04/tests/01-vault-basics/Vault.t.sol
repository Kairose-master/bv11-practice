// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Vault} from "../src/Vault.sol";

/// ETH 를 받지 않는 예치자. receive 도 fallback 도 없다.
contract Rejecter {
    function depositTo(Vault v) external payable {
        v.deposit{value: msg.value}();
    }

    function withdrawFrom(Vault v, uint256 amount) external {
        v.withdraw(amount);
    }
}

/// 소유자를 속여 부르게 만드는 중간 컨트랙트. "보상 받기"를 누르면 금고 관리자 함수를 대신 부른다.
contract Phisher {
    function claimReward(Vault v) external {
        v.transferOwnership(address(this));
    }

    function claimPause(Vault v) external {
        v.setPaused(true);
    }
}

contract VaultTest is MiniTest {
    event Deposited(address indexed from, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    address internal constant OWNER = address(uint160(uint256(keccak256("bv11.week04.owner"))));
    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week04.alice"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week04.bob"))));

    Vault internal vault;

    function setUp() public {
        // 관리자는 직접 거래를 보내는 계정이다: msg.sender 와 tx.origin 이 모두 OWNER
        vm.prank(OWNER, OWNER);
        vault = new Vault();
        vm.deal(ALICE, 10 ether);
        vm.deal(BOB, 10 ether);
    }

    // ---------- 도우미 ----------

    function _deposit(address who, uint256 amount) internal {
        vm.prank(who);
        vault.deposit{value: amount}();
    }

    function _pause() internal {
        vm.prank(OWNER, OWNER);
        vault.setPaused(true);
    }

    // ---------- deposit ----------

    function test_Deposit_CreditsSender() public {
        _deposit(ALICE, 1 ether);
        assertEq(vault.balanceOf(ALICE), 1 ether, unicode"예치자 잔액");
        assertEq(vault.totalDeposits(), 1 ether, unicode"예치 합계");
        assertEq(address(vault).balance, 1 ether, unicode"금고가 실제로 받은 ETH");
        assertEq(ALICE.balance, 9 ether, unicode"예치자 지갑에서 빠진 ETH");
    }

    function test_Deposit_Accumulates() public {
        _deposit(ALICE, 1 ether);
        _deposit(ALICE, 2 ether);
        _deposit(BOB, 0.5 ether);
        assertEq(vault.balanceOf(ALICE), 3 ether, unicode"같은 예치자는 더해진다");
        assertEq(vault.balanceOf(BOB), 0.5 ether, unicode"예치자별로 따로 센다");
        assertEq(vault.totalDeposits(), 3.5 ether, unicode"예치 합계");
    }

    function test_Deposit_EmitsDeposited() public {
        vm.expectEmit(true, false, false, true, address(vault));
        emit Deposited(ALICE, 1 ether);
        _deposit(ALICE, 1 ether);
    }

    function test_Deposit_RevertsOnZero() public {
        vm.prank(ALICE);
        vm.expectRevert(Vault.ZeroAmount.selector);
        vault.deposit();
    }

    function test_Deposit_RevertsWhenPaused() public {
        _pause();
        vm.prank(ALICE);
        vm.expectRevert(Vault.IsPaused.selector);
        vault.deposit{value: 1 ether}();
    }

    // ---------- receive / fallback ----------

    function test_Receive_CreditsLikeDeposit() public {
        vm.expectEmit(true, false, false, true, address(vault));
        emit Deposited(ALICE, 1 ether);
        vm.prank(ALICE);
        (bool ok,) = address(vault).call{value: 1 ether}("");
        assertTrue(ok, unicode"호출 자료 없이 ETH 만 보내면 받아야 한다");
        assertEq(vault.balanceOf(ALICE), 1 ether, unicode"receive 로 온 ETH 도 예치자 잔액에 더한다");
        assertEq(vault.totalDeposits(), 1 ether, unicode"예치 합계");
    }

    function test_Receive_RevertsOnZero() public {
        vm.prank(ALICE);
        (bool ok, bytes memory ret) = address(vault).call("");
        assertFalse(ok, unicode"ETH 도 호출 자료도 없는 호출은 0 예치");
        assertEq(keccak256(ret), keccak256(abi.encodeWithSelector(Vault.ZeroAmount.selector)), unicode"ZeroAmount");
    }

    function test_Receive_RevertsWhenPaused() public {
        _pause();
        vm.prank(ALICE);
        (bool ok, bytes memory ret) = address(vault).call{value: 1 ether}("");
        assertFalse(ok, unicode"멈춘 동안에는 receive 로도 예치할 수 없다");
        assertEq(keccak256(ret), keccak256(abi.encodeWithSelector(Vault.IsPaused.selector)), unicode"IsPaused");
    }

    function test_Fallback_RejectsUnknownCall() public {
        bytes memory data = abi.encodeWithSignature("depositFor(address)", BOB);
        vm.prank(ALICE);
        (bool ok, bytes memory ret) = address(vault).call{value: 1 ether}(data);
        assertFalse(ok, unicode"없는 함수를 부르면 ETH 가 붙어 있어도 거부한다");
        assertEq(
            keccak256(ret),
            keccak256(abi.encodeWithSelector(Vault.UnknownCall.selector, bytes4(keccak256("depositFor(address)")))),
            unicode"UnknownCall(선택자)"
        );
        assertEq(vault.balanceOf(ALICE), 0, unicode"보낸 사람 잔액은 그대로");
        assertEq(vault.balanceOf(BOB), 0, unicode"인자로 적은 주소 잔액도 그대로");
        assertEq(ALICE.balance, 10 ether, unicode"ETH 는 돌려받는다");
    }

    function test_Fallback_RejectsUnknownCallWithoutValue() public {
        bytes memory data = abi.encodeWithSignature("drain()");
        vm.prank(ALICE);
        (bool ok, bytes memory ret) = address(vault).call(data);
        assertFalse(ok, unicode"ETH 없이 부른 없는 함수도 거부한다");
        assertEq(
            keccak256(ret),
            keccak256(abi.encodeWithSelector(Vault.UnknownCall.selector, bytes4(keccak256("drain()")))),
            unicode"UnknownCall(선택자)"
        );
    }

    // ---------- withdraw ----------

    function test_Withdraw_SendsAndDebits() public {
        _deposit(ALICE, 3 ether);
        vm.prank(ALICE);
        vault.withdraw(1 ether);
        assertEq(vault.balanceOf(ALICE), 2 ether, unicode"남은 잔액");
        assertEq(vault.totalDeposits(), 2 ether, unicode"예치 합계도 줄어든다");
        assertEq(address(vault).balance, 2 ether, unicode"금고에 남은 ETH");
        assertEq(ALICE.balance, 8 ether, unicode"예치자가 돌려받은 ETH");
    }

    function test_Withdraw_FullBalance() public {
        _deposit(ALICE, 3 ether);
        vm.prank(ALICE);
        vault.withdraw(3 ether);
        assertEq(vault.balanceOf(ALICE), 0, unicode"잔액 전부를 꺼낼 수 있다");
        assertEq(ALICE.balance, 10 ether, unicode"모두 돌려받았다");
    }

    function test_Withdraw_EmitsWithdrawn() public {
        _deposit(ALICE, 3 ether);
        vm.expectEmit(true, false, false, true, address(vault));
        emit Withdrawn(ALICE, 1 ether);
        vm.prank(ALICE);
        vault.withdraw(1 ether);
    }

    function test_Withdraw_RevertsOnZero() public {
        _deposit(ALICE, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(Vault.ZeroAmount.selector);
        vault.withdraw(0);
    }

    function test_Withdraw_ZeroCheckedFirst() public {
        // 잔액이 없는 사람이 0 을 꺼내려 하면 ZeroAmount 가 먼저다
        vm.prank(BOB);
        vm.expectRevert(Vault.ZeroAmount.selector);
        vault.withdraw(0);
    }

    function test_Withdraw_RevertsOverBalance() public {
        _deposit(ALICE, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Vault.InsufficientBalance.selector, uint256(1 ether), uint256(1 ether + 1)));
        vault.withdraw(1 ether + 1);
    }

    function test_Withdraw_CannotTakeOthersFunds() public {
        _deposit(ALICE, 5 ether);
        vm.prank(BOB);
        vm.expectRevert(abi.encodeWithSelector(Vault.InsufficientBalance.selector, uint256(0), uint256(1 ether)));
        vault.withdraw(1 ether);
        assertEq(address(vault).balance, 5 ether, unicode"남의 예치금은 그대로");
    }

    function test_Withdraw_AllowedWhilePaused() public {
        _deposit(ALICE, 2 ether);
        _pause();
        vm.prank(ALICE);
        vault.withdraw(2 ether);
        assertEq(vault.balanceOf(ALICE), 0, unicode"멈춤은 새 예치만 막는다. 출금은 된다");
        assertEq(ALICE.balance, 10 ether, unicode"돌려받았다");
    }

    function test_Withdraw_RevertsWhenRecipientRejects() public {
        Rejecter r = new Rejecter();
        r.depositTo{value: 1 ether}(vault);
        vm.expectRevert(Vault.TransferFailed.selector);
        r.withdrawFrom(vault, 1 ether);
        assertEq(vault.balanceOf(address(r)), 1 ether, unicode"보내지 못했으면 잔액도 그대로");
        assertEq(vault.totalDeposits(), 1 ether, unicode"예치 합계도 그대로");
        assertEq(address(vault).balance, 1 ether, unicode"ETH 도 금고에 그대로");
    }

    // ---------- 관리자 함수 ----------

    function test_SetPaused_ByOwner() public {
        vm.prank(OWNER, OWNER);
        vault.setPaused(true);
        assertTrue(vault.paused(), unicode"멈춤");
        vm.prank(OWNER, OWNER);
        vault.setPaused(false);
        assertFalse(vault.paused(), unicode"다시 받음");
        _deposit(ALICE, 1 ether);
        assertEq(vault.balanceOf(ALICE), 1 ether, unicode"멈춤을 풀면 다시 예치할 수 있다");
    }

    function test_SetPaused_OnlyOwner() public {
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, ALICE));
        vault.setPaused(true);
    }

    function test_Admin_PhishingContractCannotUseOwnersOrigin() public {
        Phisher p = new Phisher();
        // 관리자가 직접 거래를 보내 Phisher 를 부른다. 금고가 보는 msg.sender 는 Phisher, tx.origin 은 관리자
        vm.prank(OWNER, OWNER);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, address(p)));
        p.claimReward(vault);
        assertEq(vault.owner(), OWNER, unicode"관리자는 그대로");

        vm.prank(OWNER, OWNER);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, address(p)));
        p.claimPause(vault);
        assertFalse(vault.paused(), unicode"멈추지 않았다");
    }

    function test_Admin_OwnerPassesWhateverTxOrigin() public {
        // 관리자가 다른 계정이 보낸 거래 안에서 호출되는 경우(예: 다중 서명 지갑이 관리자일 때). 권한은 msg.sender 로 본다
        vm.prank(OWNER, BOB);
        vault.setPaused(true);
        assertTrue(vault.paused(), unicode"msg.sender 가 관리자면 tx.origin 과 상관없이 통과");
    }

    function test_TransferOwnership_MovesAdminRights() public {
        vm.expectEmit(true, true, false, true, address(vault));
        emit OwnershipTransferred(OWNER, ALICE);
        vm.prank(OWNER, OWNER);
        vault.transferOwnership(ALICE);
        assertEq(vault.owner(), ALICE, unicode"새 관리자");

        vm.prank(OWNER, OWNER);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, OWNER));
        vault.setPaused(true);

        vm.prank(ALICE, ALICE);
        vault.setPaused(true);
        assertTrue(vault.paused(), unicode"새 관리자는 관리자 함수를 부를 수 있다");
    }

    function test_TransferOwnership_OnlyOwner() public {
        vm.prank(BOB, BOB);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, BOB));
        vault.transferOwnership(BOB);
    }

    function test_TransferOwnership_RejectsZero() public {
        vm.prank(OWNER, OWNER);
        vm.expectRevert(Vault.ZeroAddress.selector);
        vault.transferOwnership(address(0));
    }

    function test_TransferOwnership_OwnerCheckedFirst() public {
        vm.prank(BOB, BOB);
        vm.expectRevert(abi.encodeWithSelector(Vault.NotOwner.selector, BOB));
        vault.transferOwnership(address(0));
    }

    // ---------- 장부 ----------

    function test_Accounting_BalanceCoversDeposits() public {
        _deposit(ALICE, 4 ether);
        vm.prank(BOB);
        (bool ok,) = address(vault).call{value: 2 ether}("");
        assertTrue(ok, unicode"receive 예치");
        vm.prank(ALICE);
        vault.withdraw(1.5 ether);
        vm.prank(BOB);
        vault.withdraw(2 ether);

        assertEq(vault.balanceOf(ALICE), 2.5 ether, unicode"ALICE 잔액");
        assertEq(vault.balanceOf(BOB), 0, unicode"BOB 잔액");
        assertEq(vault.totalDeposits(), 2.5 ether, unicode"예치 합계 = 잔액의 합");
        assertEq(address(vault).balance, vault.totalDeposits(), unicode"금고의 ETH = 예치 합계");
    }
}
