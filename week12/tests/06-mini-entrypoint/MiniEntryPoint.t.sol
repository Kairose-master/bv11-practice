// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {IAccount, IPaymaster, UserOp} from "../src/Interfaces.sol";
import {MiniEntryPoint} from "../src/MiniEntryPoint.sol";

/// 서명 두 개가 모여야 승인하는 계정
contract TwoKeyAccount is IAccount {
    address internal immutable entry;
    address internal immutable k1;
    address internal immutable k2;

    constructor(address entry_, address a, address b) {
        entry = entry_;
        k1 = a;
        k2 = b;
    }

    function validateUserOp(UserOp calldata op, bytes32 h) external view returns (uint256) {
        require(msg.sender == entry, "not entry");
        (bytes32 r1, bytes32 s1, uint8 v1, bytes32 r2, bytes32 s2, uint8 v2) =
            abi.decode(op.signature, (bytes32, bytes32, uint8, bytes32, bytes32, uint8));
        return ecrecover(h, v1, r1, s1) == k1 && ecrecover(h, v2, r2, s2) == k2 ? 0 : 1;
    }

    function execute(address target, bytes calldata data) external {
        require(msg.sender == entry, "not entry");
        (bool ok,) = target.call(data);
        require(ok, "call failed");
    }
}

contract Sponsor is IPaymaster {
    bool public willing = true;

    function set(bool ok) external {
        willing = ok;
    }

    function validatePaymasterUserOp(UserOp calldata, bytes32) external view returns (bool) {
        return willing;
    }
}

contract Board {
    uint256 public value;

    function write(uint256 v) external {
        value = v;
    }

    function fail() external pure {
        revert("nope");
    }
}

contract MiniEntryPointTest is MiniTest {
    event OpHandled(bytes32 indexed opHash, address indexed sender, address payer, bool success);

    uint256 internal constant K1 = 0xA11CE;
    uint256 internal constant K2 = 0xB0B;
    uint256 internal constant FEE = 0.01 ether;
    address payable internal constant BUNDLER = payable(address(uint160(uint256(keccak256("bv11.week12.bundler")))));

    MiniEntryPoint internal ep;
    TwoKeyAccount internal acc;
    TwoKeyAccount internal acc2;
    Sponsor internal sponsor;
    Board internal board;

    function setUp() public {
        ep = new MiniEntryPoint();
        acc = new TwoKeyAccount(address(ep), vm.addr(K1), vm.addr(K2));
        acc2 = new TwoKeyAccount(address(ep), vm.addr(K1), vm.addr(K2));
        sponsor = new Sponsor();
        board = new Board();
        vm.deal(address(this), 10 ether);
        ep.depositTo{value: 1 ether}(address(acc));
        ep.depositTo{value: 1 ether}(address(acc2));
        ep.depositTo{value: 1 ether}(address(sponsor));
    }

    function _op(address sender, uint256 nonce, bytes memory data) internal view returns (UserOp memory op) {
        op.sender = sender;
        op.nonce = nonce;
        op.target = address(board);
        op.data = data;
        op.fee = FEE;
    }

    function _sign(UserOp memory op) internal view {
        bytes32 h = ep.opHash(op);
        (uint8 v1, bytes32 r1, bytes32 s1) = vm.sign(K1, h);
        (uint8 v2, bytes32 r2, bytes32 s2) = vm.sign(K2, h);
        op.signature = abi.encode(r1, s1, v1, r2, s2, v2);
    }

    function _write(address sender, uint256 nonce, uint256 v) internal view returns (UserOp memory op) {
        op = _op(sender, nonce, abi.encodeCall(Board.write, (v)));
        _sign(op);
    }

    function _one(UserOp memory op) internal pure returns (UserOp[] memory ops) {
        ops = new UserOp[](1);
        ops[0] = op;
    }

    function test_OpHash_BindsEveryField() public {
        UserOp memory op = _op(address(acc), 0, hex"01");
        bytes32 h = ep.opHash(op);
        op.signature = hex"1234";
        assertEq(ep.opHash(op), h, unicode"서명은 해시에 들어가지 않는다");
        op.fee = FEE + 1;
        assertNotEq(ep.opHash(op), h, unicode"수수료가 바뀌면 달라진다");
        op.fee = FEE;
        op.paymaster = address(sponsor);
        assertNotEq(ep.opHash(op), h, unicode"대납 계약이 바뀌면 달라진다");
        op.paymaster = address(0);
        op.data = hex"02";
        assertNotEq(ep.opHash(op), h, unicode"호출 데이터가 바뀌면 달라진다");
    }

    function test_OpHash_BindsChainAndEntryPoint() public {
        UserOp memory op = _op(address(acc), 0, hex"01");
        bytes32 h = ep.opHash(op);
        assertNotEq(new MiniEntryPoint().opHash(op), h, unicode"다른 진입점의 서명을 다시 쓸 수 없다");
        vm.chainId(777);
        assertNotEq(ep.opHash(op), h, unicode"다른 체인의 서명을 다시 쓸 수 없다");
    }

    function test_Handle_RunsAndPaysBundler() public {
        UserOp memory op = _write(address(acc), 0, 42);
        vm.expectEmit(true, true, false, true, address(ep));
        emit OpHandled(ep.opHash(op), address(acc), address(acc), true);
        ep.handleOps(_one(op), BUNDLER);
        assertEq(board.value(), 42, unicode"계정이 target 을 불렀다");
        assertEq(BUNDLER.balance, FEE, unicode"번들러가 수수료를 받는다");
        assertEq(ep.depositOf(address(acc)), 1 ether - FEE, unicode"계정의 예치금에서 나간다");
        assertEq(ep.nonceOf(address(acc)), 1, unicode"순번이 오른다");
    }

    function test_Handle_RejectsReplay() public {
        UserOp memory op = _write(address(acc), 0, 1);
        ep.handleOps(_one(op), BUNDLER);
        vm.expectRevert(abi.encodeWithSelector(MiniEntryPoint.BadNonce.selector, uint256(0), uint256(1)));
        ep.handleOps(_one(op), BUNDLER);
    }

    function test_Handle_BadSignatureStopsWholeBundle() public {
        UserOp[] memory ops = new UserOp[](2);
        ops[0] = _write(address(acc), 0, 5);
        ops[1] = _write(address(acc2), 0, 6);
        ops[1].data = abi.encodeCall(Board.write, (uint256(999)));
        vm.expectRevert(abi.encodeWithSelector(MiniEntryPoint.SignatureFailed.selector, uint256(1)));
        ep.handleOps(ops, BUNDLER);
        assertEq(board.value(), 0, unicode"검증에 실패한 묶음은 아무것도 실행하지 않는다");
        assertEq(ep.nonceOf(address(acc)), 0, unicode"순번도 그대로다");
    }

    function test_Handle_SeveralOpsInOrder() public {
        UserOp[] memory ops = new UserOp[](3);
        ops[0] = _write(address(acc), 0, 1);
        ops[1] = _write(address(acc), 1, 2);
        ops[2] = _write(address(acc2), 0, 3);
        ep.handleOps(ops, BUNDLER);
        assertEq(board.value(), 3, unicode"차례로 실행된다");
        assertEq(BUNDLER.balance, 3 * FEE, unicode"수수료 합계");
        assertEq(ep.nonceOf(address(acc)), 2, unicode"같은 계정의 순번이 이어진다");
    }

    function test_Handle_FailedCallStillPays() public {
        UserOp memory op = _op(address(acc), 0, abi.encodeCall(Board.fail, ()));
        _sign(op);
        vm.expectEmit(true, true, false, true, address(ep));
        emit OpHandled(ep.opHash(op), address(acc), address(acc), false);
        ep.handleOps(_one(op), BUNDLER);
        assertEq(BUNDLER.balance, FEE, unicode"실행이 실패해도 수수료는 나간다");
        assertEq(ep.nonceOf(address(acc)), 1, unicode"순번도 쓴 것으로 남는다");
    }

    function test_Paymaster_PaysEvenWhenCallFails() public {
        UserOp memory op = _op(address(acc), 0, abi.encodeCall(Board.fail, ()));
        op.paymaster = address(sponsor);
        _sign(op);
        ep.handleOps(_one(op), BUNDLER);
        assertEq(ep.depositOf(address(sponsor)), 1 ether - FEE, unicode"승낙한 쪽이 낸다");
        assertEq(ep.depositOf(address(acc)), 1 ether, unicode"계정의 예치금은 그대로다");
    }

    function test_Paymaster_CanRefuse() public {
        sponsor.set(false);
        UserOp memory op = _op(address(acc), 0, abi.encodeCall(Board.write, (uint256(1))));
        op.paymaster = address(sponsor);
        _sign(op);
        vm.expectRevert(abi.encodeWithSelector(MiniEntryPoint.PaymasterRejected.selector, uint256(0)));
        ep.handleOps(_one(op), BUNDLER);
    }

    function test_Deposit_MustCoverWholeBundle() public {
        UserOp[] memory ops = new UserOp[](2);
        ops[0] = _op(address(acc), 0, abi.encodeCall(Board.write, (uint256(1))));
        ops[0].fee = 0.6 ether;
        _sign(ops[0]);
        ops[1] = _op(address(acc), 1, abi.encodeCall(Board.write, (uint256(2))));
        ops[1].fee = 0.6 ether;
        _sign(ops[1]);
        vm.expectRevert(
            abi.encodeWithSelector(MiniEntryPoint.DepositTooLow.selector, uint256(1), uint256(0.4 ether), uint256(0.6 ether))
        );
        ep.handleOps(ops, BUNDLER);
    }

    function test_Handle_RejectsZeroBeneficiary() public {
        UserOp memory op = _write(address(acc), 0, 1);
        vm.expectRevert(MiniEntryPoint.ZeroBeneficiary.selector);
        ep.handleOps(_one(op), payable(address(0)));
    }

    function test_Handle_PayoutFailureUndoesAll() public {
        UserOp memory op = _write(address(acc), 0, 1);
        vm.expectRevert(MiniEntryPoint.PayoutFailed.selector);
        ep.handleOps(_one(op), payable(address(board))); // board 는 ETH 를 받지 않는다
        assertEq(board.value(), 0, unicode"실행도 되돌려진다");
        assertEq(ep.depositOf(address(acc)), 1 ether, unicode"예치금도 그대로다");
    }
}
