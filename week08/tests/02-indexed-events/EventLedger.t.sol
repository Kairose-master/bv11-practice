// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest, Vm} from "./MiniTest.sol";
import {EventLedger} from "../src/EventLedger.sol";

/// 인덱서가 보는 것은 로그뿐이다. 이 테스트는 컨트랙트의 이벤트 선언을 가져다 쓰지 않고
/// vm.recordLogs 로 받은 topic 과 data 만 본다.
contract EventLedgerTest is MiniTest {
    bytes32 internal constant DEPOSITED = keccak256("Deposited(address,uint256,uint256,bytes32)");
    bytes32 internal constant TRANSFERRED = keccak256("Transferred(address,address,uint256,uint256)");
    bytes32 internal constant NOTE_CHANGED = keccak256("NoteChanged(address,string)");

    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week08.alice"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week08.bob"))));
    address internal constant CAROL = address(uint160(uint256(keccak256("bv11.week08.carol"))));

    bytes32 internal constant MEMO = keccak256("invoice-7");

    EventLedger internal led;

    function setUp() public {
        led = new EventLedger();
    }

    // ---------- 도우미 ----------

    function _topic(address a) internal pure returns (bytes32) {
        return bytes32(uint256(uint160(a)));
    }

    function _addr(bytes32 topic) internal pure returns (address) {
        return address(uint160(uint256(topic)));
    }

    function _deposit(address who, uint256 amount) internal returns (uint256) {
        vm.prank(who);
        return led.deposit(amount, MEMO);
    }

    function _transfer(address from, address to, uint256 amount) internal returns (uint256) {
        vm.prank(from);
        return led.transfer(to, amount);
    }

    function _idx(address a) internal pure returns (uint256) {
        if (a == ALICE) return 0;
        if (a == BOB) return 1;
        if (a == CAROL) return 2;
        revert("unknown account in log");
    }

    /// 로그만 보고 잔액을 다시 만든다. 기록 번호가 1 부터 빠짐없이 이어지는지도 본다.
    function _replay(Vm.Log[] memory logs) internal pure returns (uint256[3] memory bal) {
        uint256 expectedId = 1;
        for (uint256 i = 0; i < logs.length; i++) {
            bytes32 sig = logs[i].topics[0];
            if (sig == DEPOSITED) {
                (uint256 amount,) = abi.decode(logs[i].data, (uint256, bytes32));
                bal[_idx(_addr(logs[i].topics[1]))] += amount;
                assertEq(logs[i].topics[2], bytes32(expectedId), unicode"Deposited 의 기록 번호가 이어진다");
                expectedId++;
            } else if (sig == TRANSFERRED) {
                uint256 amount = abi.decode(logs[i].data, (uint256));
                bal[_idx(_addr(logs[i].topics[1]))] -= amount;
                bal[_idx(_addr(logs[i].topics[2]))] += amount;
                assertEq(logs[i].topics[3], bytes32(expectedId), unicode"Transferred 의 기록 번호가 이어진다");
                expectedId++;
            }
        }
    }

    // ---------- Deposited ----------

    function test_Deposit_TopicsAndData() public {
        vm.recordLogs();
        uint256 id = _deposit(ALICE, 100);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(id, 1, unicode"첫 기록 번호는 1");
        assertEq(led.balanceOf(ALICE), 100, unicode"잔액");
        assertEq(logs.length, 1, unicode"로그는 하나");
        assertEq(logs[0].emitter, address(led), unicode"로그를 낸 컨트랙트");
        assertEq(logs[0].topics.length, 3, unicode"topic 은 서명, account, id 로 셋");
        assertEq(logs[0].topics[0], DEPOSITED, unicode"topic 0 은 이벤트 서명의 해시");
        assertEq(logs[0].topics[1], _topic(ALICE), unicode"topic 1 은 account");
        assertEq(logs[0].topics[2], bytes32(uint256(1)), unicode"topic 2 는 id");
        assertEq(logs[0].data.length, 64, unicode"data 는 amount 와 memo 로 64바이트");
        assertEq(
            keccak256(logs[0].data), keccak256(abi.encode(uint256(100), MEMO)), unicode"data 는 amount, memo 순서"
        );
    }

    function test_Deposit_IdsIncreaseAcrossAccounts() public {
        vm.recordLogs();
        uint256 first = _deposit(ALICE, 100);
        uint256 second = _deposit(BOB, 7);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(first, 1, unicode"첫 기록 번호");
        assertEq(second, 2, unicode"기록 번호는 계정과 상관없이 하나씩 는다");
        assertEq(led.lastId(), 2, unicode"마지막 기록 번호");
        assertEq(logs.length, 2, unicode"로그는 둘");
        assertEq(logs[0].topics[2], bytes32(uint256(1)), unicode"첫 로그의 id");
        assertEq(logs[1].topics[1], _topic(BOB), unicode"둘째 로그의 account");
        assertEq(logs[1].topics[2], bytes32(uint256(2)), unicode"둘째 로그의 id");
    }

    function test_Deposit_RevertsOnZero() public {
        vm.prank(ALICE);
        vm.expectRevert(EventLedger.ZeroAmount.selector);
        led.deposit(0, MEMO);
        vm.recordLogs();
        uint256 id = _deposit(ALICE, 5);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(id, 1, unicode"거부된 호출은 기록 번호를 쓰지 않는다");
        assertEq(logs.length, 1, unicode"로그는 하나");
    }

    // ---------- Transferred ----------

    function test_Transfer_TopicsAndData() public {
        _deposit(ALICE, 100);
        vm.recordLogs();
        uint256 id = _transfer(ALICE, BOB, 30);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(id, 2, unicode"예치 다음 기록 번호");
        assertEq(led.balanceOf(ALICE), 70, unicode"보낸 쪽 잔액");
        assertEq(led.balanceOf(BOB), 30, unicode"받은 쪽 잔액");
        assertEq(logs.length, 1, unicode"로그는 하나");
        assertEq(logs[0].emitter, address(led), unicode"로그를 낸 컨트랙트");
        assertEq(logs[0].topics.length, 4, unicode"topic 은 서명, from, to, id 로 넷");
        assertEq(logs[0].topics[0], TRANSFERRED, unicode"topic 0 은 이벤트 서명의 해시");
        assertEq(logs[0].topics[1], _topic(ALICE), unicode"topic 1 은 from");
        assertEq(logs[0].topics[2], _topic(BOB), unicode"topic 2 는 to");
        assertEq(logs[0].topics[3], bytes32(uint256(2)), unicode"topic 3 은 id");
        assertEq(logs[0].data.length, 32, unicode"data 는 amount 하나로 32바이트");
        assertEq(abi.decode(logs[0].data, (uint256)), 30, unicode"data 는 amount");
    }

    function test_Transfer_FailedCallLeavesNoLog() public {
        _deposit(ALICE, 100);
        vm.recordLogs();
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(EventLedger.InsufficientBalance.selector, 100, 101));
        led.transfer(BOB, 101);
        vm.prank(ALICE);
        vm.expectRevert(EventLedger.ZeroAmount.selector);
        led.transfer(BOB, 0);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(logs.length, 0, unicode"거부된 호출은 로그를 남기지 않는다");
        assertEq(led.lastId(), 1, unicode"거부된 호출은 기록 번호를 쓰지 않는다");
        assertEq(_transfer(ALICE, BOB, 1), 2, unicode"다음 성공한 호출이 번호 2 를 받는다");
    }

    // ---------- batchTransfer ----------

    function test_Batch_OrderAndIds() public {
        _deposit(ALICE, 100);
        address[] memory to = new address[](3);
        uint256[] memory amounts = new uint256[](3);
        to[0] = BOB;
        to[1] = CAROL;
        to[2] = BOB;
        amounts[0] = 10;
        amounts[1] = 20;
        amounts[2] = 30;
        vm.recordLogs();
        vm.prank(ALICE);
        led.batchTransfer(to, amounts);
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(logs.length, 3, unicode"옮길 때마다 로그 하나");
        for (uint256 i = 0; i < 3; i++) {
            assertEq(logs[i].topics.length, 4, unicode"topic 넷");
            assertEq(logs[i].topics[0], TRANSFERRED, unicode"Transferred");
            assertEq(logs[i].topics[1], _topic(ALICE), unicode"from 은 호출자");
            assertEq(logs[i].topics[2], _topic(to[i]), unicode"to 는 배열 순서대로");
            assertEq(logs[i].topics[3], bytes32(2 + i), unicode"옮길 때마다 새 기록 번호");
            assertEq(abi.decode(logs[i].data, (uint256)), amounts[i], unicode"amount 는 배열 순서대로");
        }
        assertEq(led.lastId(), 4, unicode"마지막 기록 번호");
        assertEq(led.balanceOf(ALICE), 40, unicode"보낸 쪽 잔액");
        assertEq(led.balanceOf(BOB), 40, unicode"BOB 잔액");
        assertEq(led.balanceOf(CAROL), 20, unicode"CAROL 잔액");
    }

    function test_Batch_LengthMismatchReverts() public {
        _deposit(ALICE, 100);
        address[] memory to = new address[](2);
        uint256[] memory amounts = new uint256[](1);
        to[0] = BOB;
        to[1] = CAROL;
        amounts[0] = 10;
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(EventLedger.LengthMismatch.selector, 2, 1));
        led.batchTransfer(to, amounts);
    }

    function test_Batch_AllOrNothing() public {
        _deposit(ALICE, 100);
        address[] memory to = new address[](2);
        uint256[] memory amounts = new uint256[](2);
        to[0] = BOB;
        to[1] = CAROL;
        amounts[0] = 60;
        amounts[1] = 50;
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(EventLedger.InsufficientBalance.selector, 40, 50));
        led.batchTransfer(to, amounts);
        assertEq(led.balanceOf(ALICE), 100, unicode"하나라도 실패하면 앞의 것도 되돌려진다");
        assertEq(led.balanceOf(BOB), 0, unicode"BOB 은 받지 못했다");
        assertEq(led.lastId(), 1, unicode"기록 번호도 되돌려진다");
        assertEq(_transfer(ALICE, BOB, 1), 2, unicode"다음 성공한 호출이 번호 2 를 받는다");
    }

    // ---------- NoteChanged ----------

    function test_Note_StringStaysInData() public {
        vm.recordLogs();
        vm.prank(ALICE);
        led.setNote("gm, indexer");
        Vm.Log[] memory logs = vm.getRecordedLogs();
        assertEq(led.noteOf(ALICE), "gm, indexer", unicode"저장된 메모");
        assertEq(logs.length, 1, unicode"로그는 하나");
        assertEq(logs[0].topics.length, 2, unicode"topic 은 서명과 account 로 둘");
        assertEq(logs[0].topics[0], NOTE_CHANGED, unicode"topic 0 은 이벤트 서명의 해시");
        assertEq(logs[0].topics[1], _topic(ALICE), unicode"topic 1 은 account");
        assertEq(abi.decode(logs[0].data, (string)), "gm, indexer", unicode"문자열은 data 에서 그대로 읽힌다");
    }

    // ---------- 로그만으로 장부 다시 만들기 ----------

    function test_Replay_BalancesFromLogsOnly() public {
        address[] memory to = new address[](2);
        uint256[] memory amounts = new uint256[](2);
        to[0] = CAROL;
        to[1] = ALICE;
        amounts[0] = 5;
        amounts[1] = 2;

        vm.recordLogs();
        _deposit(ALICE, 100);
        _deposit(BOB, 7);
        _transfer(ALICE, BOB, 30);
        vm.prank(BOB);
        led.batchTransfer(to, amounts);
        vm.prank(CAROL);
        led.setNote("hi");
        Vm.Log[] memory logs = vm.getRecordedLogs();

        assertEq(logs.length, 6, unicode"예치 둘, 전송 셋, 메모 하나");
        uint256[3] memory bal = _replay(logs);
        assertEq(bal[0], 72, unicode"로그로 다시 만든 ALICE 잔액");
        assertEq(bal[1], 30, unicode"로그로 다시 만든 BOB 잔액");
        assertEq(bal[2], 5, unicode"로그로 다시 만든 CAROL 잔액");
        assertEq(bal[0], led.balanceOf(ALICE), unicode"컨트랙트의 ALICE 잔액과 같다");
        assertEq(bal[1], led.balanceOf(BOB), unicode"컨트랙트의 BOB 잔액과 같다");
        assertEq(bal[2], led.balanceOf(CAROL), unicode"컨트랙트의 CAROL 잔액과 같다");
    }
}
