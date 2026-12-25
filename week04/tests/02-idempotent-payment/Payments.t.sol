// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest, Vm} from "./MiniTest.sol";
import {Payments} from "../src/Payments.sol";

/// ETH 를 받지 않는 수취인. receive 도 fallback 도 없다.
contract Rejecter {}

/// 결제 요청을 보내는 쪽(클라이언트) 컨트랙트. 응답을 못 받았다고 보면 같은 요청을 그대로 다시 보낸다.
contract RetryingClient {
    Payments internal immutable payments;
    bytes32 internal lastKey;
    address internal lastTo;
    uint256 internal lastAmount;
    uint256 public lastRetryId;

    constructor(Payments payments_) {
        payments = payments_;
    }

    function fund() external payable {
        payments.deposit{value: msg.value}();
    }

    function pay(bytes32 key, address to, uint256 amount) external returns (uint256) {
        lastKey = key;
        lastTo = to;
        lastAmount = amount;
        return payments.pay(key, to, amount);
    }

    function retry() external returns (uint256 id) {
        id = payments.pay(lastKey, lastTo, lastAmount);
        lastRetryId = id;
    }
}

/// ETH 를 받으면 클라이언트에 알리는 수취인. 알림을 받은 클라이언트는 같은 요청을 다시 보낸다.
/// 첫 결제가 아직 끝나지 않은 동안에 재시도가 들어오는 경우다.
contract NotifyingPayee {
    RetryingClient internal client;
    bool internal notified;

    function setClient(RetryingClient client_) external {
        client = client_;
    }

    receive() external payable {
        if (!notified) {
            notified = true;
            client.retry();
        }
    }
}

contract PaymentsTest is MiniTest {
    event Paid(address indexed payer, bytes32 indexed key, uint256 indexed id, address to, uint256 amount);

    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week04.alice"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week04.bob"))));
    address internal constant SHOP = address(uint160(uint256(keccak256("bv11.week04.shop"))));
    address internal constant CAFE = address(uint160(uint256(keccak256("bv11.week04.cafe"))));

    bytes32 internal constant KEY = keccak256("order-1001");
    bytes32 internal constant KEY2 = keccak256("order-1002");

    Payments internal pm;

    function setUp() public {
        pm = new Payments();
        vm.deal(ALICE, 10 ether);
        vm.deal(BOB, 10 ether);
    }

    // ---------- 도우미 ----------

    function _deposit(address who, uint256 amount) internal {
        vm.prank(who);
        pm.deposit{value: amount}();
    }

    function _pay(address who, bytes32 key, address to, uint256 amount) internal returns (uint256) {
        vm.prank(who);
        return pm.pay(key, to, amount);
    }

    function _record(address payer, bytes32 key) internal view returns (uint256 id, address to, uint256 amount) {
        (id, to, amount) = pm.payments(payer, key);
    }

    function _countPaid(Vm.Log[] memory logs) internal view returns (uint256 n) {
        bytes32 sig = keccak256("Paid(address,bytes32,uint256,address,uint256)");
        for (uint256 i = 0; i < logs.length; i++) {
            if (logs[i].emitter == address(pm) && logs[i].topics.length > 0 && logs[i].topics[0] == sig) n++;
        }
    }

    // ---------- deposit ----------

    function test_Deposit_Credits() public {
        _deposit(ALICE, 2 ether);
        assertEq(pm.balanceOf(ALICE), 2 ether, unicode"맡긴 잔액");
        assertEq(address(pm).balance, 2 ether, unicode"컨트랙트가 실제로 받은 ETH");
    }

    function test_Deposit_RevertsOnZero() public {
        vm.prank(ALICE);
        vm.expectRevert(Payments.ZeroAmount.selector);
        pm.deposit();
    }

    // ---------- 첫 결제 ----------

    function test_Pay_SendsAndRecords() public {
        _deposit(ALICE, 3 ether);
        uint256 id = _pay(ALICE, KEY, SHOP, 1 ether);
        assertEq(id, 1, unicode"첫 결제 번호는 1");
        assertEq(pm.paymentCount(), 1, unicode"처리한 결제 수");
        assertEq(SHOP.balance, 1 ether, unicode"수취인이 받은 ETH");
        assertEq(pm.balanceOf(ALICE), 2 ether, unicode"결제자 잔액에서 빠진다");
        (uint256 rid, address rto, uint256 ramount) = _record(ALICE, KEY);
        assertEq(rid, 1, unicode"기록의 결제 번호");
        assertEq(rto, SHOP, unicode"기록의 수취인");
        assertEq(ramount, 1 ether, unicode"기록의 금액");
    }

    function test_Pay_EmitsPaid() public {
        _deposit(ALICE, 3 ether);
        vm.expectEmit(true, true, true, true, address(pm));
        emit Paid(ALICE, KEY, 1, SHOP, 1 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
    }

    function test_Pay_DifferentKeysAreDifferentPayments() public {
        _deposit(ALICE, 3 ether);
        uint256 a = _pay(ALICE, KEY, SHOP, 1 ether);
        uint256 b = _pay(ALICE, KEY2, SHOP, 1 ether);
        assertEq(a, 1, unicode"첫 결제 번호");
        assertEq(b, 2, unicode"다른 키는 새 결제다");
        assertEq(SHOP.balance, 2 ether, unicode"두 번 보낸다");
        assertEq(pm.balanceOf(ALICE), 1 ether, unicode"두 번 빠진다");
    }

    function test_Pay_RevertsOnZeroKey() public {
        _deposit(ALICE, 3 ether);
        vm.prank(ALICE);
        vm.expectRevert(Payments.ZeroKey.selector);
        pm.pay(bytes32(0), SHOP, 1 ether);
    }

    function test_Pay_RevertsOnZeroAddress() public {
        _deposit(ALICE, 3 ether);
        vm.prank(ALICE);
        vm.expectRevert(Payments.ZeroAddress.selector);
        pm.pay(KEY, address(0), 1 ether);
    }

    function test_Pay_RevertsOnZeroAmount() public {
        _deposit(ALICE, 3 ether);
        vm.prank(ALICE);
        vm.expectRevert(Payments.ZeroAmount.selector);
        pm.pay(KEY, SHOP, 0);
    }

    function test_Pay_RevertsOverBalance() public {
        _deposit(ALICE, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Payments.InsufficientBalance.selector, 1 ether, 2 ether));
        pm.pay(KEY, SHOP, 2 ether);
    }

    function test_Pay_RevertsWhenRecipientRejects() public {
        _deposit(ALICE, 3 ether);
        address rejecter = address(new Rejecter());
        vm.prank(ALICE);
        vm.expectRevert(Payments.TransferFailed.selector);
        pm.pay(KEY, rejecter, 1 ether);
        assertEq(pm.balanceOf(ALICE), 3 ether, unicode"보내기가 실패하면 잔액도 그대로");
        assertEq(pm.paymentCount(), 0, unicode"처리한 결제가 없다");
    }

    function test_Pay_FailedTransferLeavesKeyUnused() public {
        _deposit(ALICE, 3 ether);
        address rejecter = address(new Rejecter());
        vm.prank(ALICE);
        (bool ok,) = address(pm).call(abi.encodeCall(Payments.pay, (KEY, rejecter, 1 ether)));
        assertFalse(ok, unicode"받지 않는 수취인에게는 실패한다");
        (uint256 rid,,) = _record(ALICE, KEY);
        assertEq(rid, 0, unicode"실패한 결제는 기록이 남지 않는다");
        // 기록이 없으니 같은 키로 고쳐서 다시 보낼 수 있다
        uint256 id = _pay(ALICE, KEY, SHOP, 1 ether);
        assertEq(id, 1, unicode"같은 키로 다시 시도한 결제");
        assertEq(SHOP.balance, 1 ether, unicode"수취인이 받은 ETH");
    }

    // ---------- 같은 키로 다시 온 요청 ----------

    function test_Retry_SameKeyPaysOnce() public {
        _deposit(ALICE, 3 ether);
        uint256 first = _pay(ALICE, KEY, SHOP, 1 ether);
        uint256 again = _pay(ALICE, KEY, SHOP, 1 ether);
        assertEq(again, first, unicode"재시도는 처음 결제 번호를 돌려준다");
        assertEq(pm.paymentCount(), 1, unicode"처리한 결제는 하나");
        assertEq(SHOP.balance, 1 ether, unicode"수취인은 한 번만 받는다");
        assertEq(pm.balanceOf(ALICE), 2 ether, unicode"잔액은 한 번만 빠진다");
    }

    function test_Retry_ManyTimes() public {
        _deposit(ALICE, 3 ether);
        uint256 first = _pay(ALICE, KEY, SHOP, 1 ether);
        for (uint256 i = 0; i < 5; i++) {
            assertEq(_pay(ALICE, KEY, SHOP, 1 ether), first, unicode"몇 번을 다시 와도 같은 결과");
        }
        assertEq(pm.paymentCount(), 1, unicode"처리한 결제는 하나");
        assertEq(SHOP.balance, 1 ether, unicode"수취인은 한 번만 받는다");
        assertEq(pm.balanceOf(ALICE), 2 ether, unicode"잔액은 한 번만 빠진다");
    }

    function test_Retry_EmitsPaidOnce() public {
        _deposit(ALICE, 3 ether);
        vm.recordLogs();
        _pay(ALICE, KEY, SHOP, 1 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        assertEq(_countPaid(vm.getRecordedLogs()), 1, unicode"Paid 이벤트는 처음 처리할 때 한 번만");
    }

    function test_Retry_AfterBalanceSpent() public {
        _deposit(ALICE, 1 ether);
        uint256 first = _pay(ALICE, KEY, SHOP, 1 ether);
        assertEq(pm.balanceOf(ALICE), 0, unicode"잔액을 다 썼다");
        // 이미 처리한 요청의 재시도는 지금 잔액과 상관없이 처음 결과를 돌려준다
        assertEq(_pay(ALICE, KEY, SHOP, 1 ether), first, unicode"잔액이 없어도 재시도는 성공한다");
        assertEq(SHOP.balance, 1 ether, unicode"수취인은 한 번만 받는다");
    }

    function test_Retry_FromReentrantCallbackPaysOnce() public {
        NotifyingPayee payee = new NotifyingPayee();
        RetryingClient client = new RetryingClient(pm);
        payee.setClient(client);
        vm.deal(address(this), 2 ether);
        client.fund{value: 2 ether}();

        uint256 id = client.pay(KEY, address(payee), 1 ether);

        assertEq(client.lastRetryId(), id, unicode"보내는 도중 들어온 재시도도 같은 결제 번호를 받는다");
        assertEq(pm.paymentCount(), 1, unicode"처리한 결제는 하나");
        assertEq(address(payee).balance, 1 ether, unicode"수취인은 한 번만 받는다");
        assertEq(pm.balanceOf(address(client)), 1 ether, unicode"잔액은 한 번만 빠진다");
    }

    // ---------- 같은 키에 다른 내용 ----------

    function test_KeyReused_DifferentAmount() public {
        _deposit(ALICE, 3 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Payments.KeyReused.selector, KEY, 1));
        pm.pay(KEY, SHOP, 2 ether);
        assertEq(SHOP.balance, 1 ether, unicode"거부한 요청은 보내지 않는다");
        assertEq(pm.balanceOf(ALICE), 2 ether, unicode"거부한 요청은 잔액을 건드리지 않는다");
        (, , uint256 ramount) = _record(ALICE, KEY);
        assertEq(ramount, 1 ether, unicode"기록은 처음 내용 그대로");
    }

    function test_KeyReused_DifferentRecipient() public {
        _deposit(ALICE, 3 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Payments.KeyReused.selector, KEY, 1));
        pm.pay(KEY, CAFE, 1 ether);
        assertEq(CAFE.balance, 0, unicode"다른 수취인에게 보내지 않는다");
        (, address rto,) = _record(ALICE, KEY);
        assertEq(rto, SHOP, unicode"기록은 처음 내용 그대로");
    }

    function test_KeyReused_CheckedBeforeBalance() public {
        _deposit(ALICE, 1 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        vm.prank(ALICE);
        vm.expectRevert(abi.encodeWithSelector(Payments.KeyReused.selector, KEY, 1));
        pm.pay(KEY, SHOP, 5 ether);
    }

    // ---------- 키의 범위와 장부 ----------

    function test_Key_ScopedPerPayer() public {
        _deposit(ALICE, 3 ether);
        _deposit(BOB, 3 ether);
        uint256 a = _pay(ALICE, KEY, SHOP, 1 ether);
        uint256 b = _pay(BOB, KEY, CAFE, 2 ether);
        assertEq(a, 1, unicode"앨리스의 결제");
        assertEq(b, 2, unicode"같은 키라도 결제자가 다르면 새 결제다");
        assertEq(SHOP.balance, 1 ether, unicode"앨리스의 수취인");
        assertEq(CAFE.balance, 2 ether, unicode"밥의 수취인");
        assertEq(pm.balanceOf(BOB), 1 ether, unicode"밥의 잔액");
    }

    function test_Accounting_ContractHoldsBalances() public {
        _deposit(ALICE, 3 ether);
        _deposit(BOB, 2 ether);
        _pay(ALICE, KEY, SHOP, 1 ether);
        _pay(BOB, KEY2, SHOP, 0.5 ether);
        _pay(ALICE, KEY2, CAFE, 1.5 ether);
        assertEq(
            address(pm).balance,
            pm.balanceOf(ALICE) + pm.balanceOf(BOB),
            unicode"컨트랙트가 가진 ETH 는 결제자 잔액의 합"
        );
        assertEq(SHOP.balance + CAFE.balance, 3 ether, unicode"보낸 ETH 합계");
    }
}
