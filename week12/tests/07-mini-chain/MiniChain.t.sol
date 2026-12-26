// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {MiniChain} from "../src/MiniChain.sol";

contract MiniChainTest is MiniTest {
    address internal constant EVE = address(uint160(uint256(keccak256("bv11.week12.eve"))));

    MiniChain internal c;
    bytes32 internal g;

    function setUp() public {
        c = new MiniChain([uint256(100), 50, 0, 0]);
        g = c.genesisHash();
    }

    function _tx(uint256 from, uint256 to, uint256 amount, uint256 nonce) internal pure returns (MiniChain.Tx memory) {
        return MiniChain.Tx(from, to, amount, nonce);
    }

    function _pool1(MiniChain.Tx memory a) internal pure returns (MiniChain.Tx[] memory p) {
        p = new MiniChain.Tx[](1);
        p[0] = a;
    }

    function _pool2(MiniChain.Tx memory a, MiniChain.Tx memory b) internal pure returns (MiniChain.Tx[] memory p) {
        p = new MiniChain.Tx[](2);
        p[0] = a;
        p[1] = b;
    }

    function test_StateRoot_CoversNoncesAndBalances() public view {
        MiniChain.State memory s = c.stateOf(g);
        bytes32 r = c.stateRoot(s);
        assertEq(r, keccak256(abi.encode(s.nonces, s.balances)), unicode"공식");
        s.nonces[0] = 1;
        assertNotEq(c.stateRoot(s), r, unicode"nonce 만 달라도 루트가 다르다");
        s.nonces[0] = 0;
        s.balances[3] = 1;
        assertNotEq(c.stateRoot(s), r, unicode"잔액 하나만 달라도 루트가 다르다");
    }

    function test_Execute_InOrder() public view {
        // 2번 계정은 처음에 0. 앞 거래로 받은 돈을 뒤 거래에서 쓴다.
        (MiniChain.State memory s, uint256 gasUsed) = c.execute(c.stateOf(g), _pool2(_tx(0, 2, 30, 0), _tx(2, 3, 20, 0)));
        assertEq(s.balances[0], 70, unicode"0번");
        assertEq(s.balances[2], 10, unicode"2번");
        assertEq(s.balances[3], 20, unicode"3번");
        assertEq(s.nonces[2], 1, unicode"보낸 계정의 nonce");
        assertEq(gasUsed, 42_000, unicode"거래마다 21,000");
    }

    function test_Execute_OrderMatters() public {
        MiniChain.State memory s = c.stateOf(g);
        MiniChain.Tx[] memory swapped = _pool2(_tx(2, 3, 20, 0), _tx(0, 2, 30, 0));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.InvalidTx.selector, uint256(0)));
        c.execute(s, swapped);
    }

    function test_Execute_RejectsBadTx() public {
        MiniChain.State memory s = c.stateOf(g);
        MiniChain.Tx[] memory p = _pool2(_tx(0, 1, 1, 0), _tx(0, 1, 1, 0));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.InvalidTx.selector, uint256(1)));
        c.execute(s, p);
        p = _pool1(_tx(0, 1, 101, 0));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.InvalidTx.selector, uint256(0)));
        c.execute(s, p);
        p = _pool1(_tx(0, 4, 1, 0));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.InvalidTx.selector, uint256(0)));
        c.execute(s, p);
    }

    function test_Execute_GasLimit() public {
        MiniChain.State memory s = c.stateOf(g);
        MiniChain.Tx[] memory p = new MiniChain.Tx[](3);
        for (uint256 i = 0; i < 3; i++) {
            p[i] = _tx(0, 1, 1, i);
        }
        (, uint256 gasUsed) = c.execute(s, p);
        assertEq(gasUsed, 63_000, unicode"한도와 같으면 된다");
        p = new MiniChain.Tx[](4);
        for (uint256 i = 0; i < 4; i++) {
            p[i] = _tx(0, 1, 1, i);
        }
        vm.expectRevert(abi.encodeWithSelector(MiniChain.OverGasLimit.selector, uint256(84_000)));
        c.execute(s, p);
    }

    function test_Build_SkipsUnusableTx() public {
        MiniChain.Tx[] memory pool = new MiniChain.Tx[](4);
        pool[0] = _tx(1, 0, 999, 0); // 잔액 부족
        pool[1] = _tx(0, 1, 5, 1); // nonce 0 이 아직 없다
        pool[2] = _tx(0, 1, 5, 0);
        pool[3] = _tx(1, 3, 55, 0); // 앞 거래로 55 가 됐다
        MiniChain.Payload memory p = c.buildPayload(g, pool);
        assertEq(p.txs.length, 2, unicode"지금 실행할 수 있는 것만 담는다");
        assertEq(p.txs[0].amount, 5, unicode"대기 순서를 지킨다");
        assertEq(p.txs[1].amount, 55, unicode"대기 순서를 지킨다");
        assertEq(p.number, 1, unicode"블록 번호");
        assertEq(p.parentHash, g, unicode"부모");
        bytes32 h = c.newPayload(p);
        assertEq(c.stateOf(h).balances[3], 55, unicode"만든 블록은 검증을 통과한다");
    }

    function test_Build_StopsAtGasLimit() public view {
        MiniChain.Tx[] memory pool = new MiniChain.Tx[](5);
        for (uint256 i = 0; i < 5; i++) {
            pool[i] = _tx(0, 1, 1, i);
        }
        MiniChain.Payload memory p = c.buildPayload(g, pool);
        assertEq(p.txs.length, 3, unicode"한도만큼만 담는다");
        assertEq(p.gasUsed, 63_000, unicode"쓴 가스");
    }

    function test_NewPayload_DoesNotMoveHead() public {
        bytes32 h = c.newPayload(c.buildPayload(g, _pool1(_tx(0, 1, 1, 0))));
        assertTrue(c.known(h), unicode"검증을 마쳤다");
        assertEq(c.numberOf(h), 1, unicode"번호가 적힌다");
        assertEq(c.head(), g, unicode"검증과 정본 지정은 다른 일이다");
        c.forkchoiceUpdated(h);
        assertEq(c.head(), h, unicode"포크 초이스가 정본을 정한다");
    }

    function test_NewPayload_RejectsWrongStateRoot() public {
        MiniChain.Payload memory p = c.buildPayload(g, _pool1(_tx(0, 1, 1, 0)));
        bytes32 right = p.stateRoot;
        p.stateRoot = bytes32(uint256(1));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.StateRootMismatch.selector, right, p.stateRoot));
        c.newPayload(p);
    }

    function test_NewPayload_RejectsWrongGasUsed() public {
        MiniChain.Payload memory p = c.buildPayload(g, _pool1(_tx(0, 1, 1, 0)));
        p.gasUsed = 20_999;
        vm.expectRevert(abi.encodeWithSelector(MiniChain.GasUsedMismatch.selector, uint256(21_000), uint256(20_999)));
        c.newPayload(p);
    }

    function test_NewPayload_RejectsWrongNumberAndParent() public {
        MiniChain.Payload memory p = c.buildPayload(g, _pool1(_tx(0, 1, 1, 0)));
        p.number = 2;
        vm.expectRevert(abi.encodeWithSelector(MiniChain.WrongNumber.selector, uint256(1), uint256(2)));
        c.newPayload(p);
        p.number = 1;
        p.parentHash = bytes32(uint256(7));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.UnknownBlock.selector, bytes32(uint256(7))));
        c.newPayload(p);
    }

    function test_NewPayload_ForkRunsFromItsParent() public {
        bytes32 a = c.newPayload(c.buildPayload(g, _pool1(_tx(0, 1, 100, 0))));
        c.forkchoiceUpdated(a);
        // 정본은 a 이지만, 형제 블록 b 는 제네시스 상태에서 실행된다
        MiniChain.Tx[] memory txs = _pool1(_tx(0, 3, 100, 0));
        bytes32 b = c.newPayload(c.buildPayload(g, txs));
        assertEq(c.stateOf(b).balances[3], 100, unicode"부모의 상태에서 실행한다");
        assertEq(c.stateOf(a).balances[1], 150, unicode"다른 갈래의 상태는 그대로다");
        c.forkchoiceUpdated(b);
        assertEq(c.head(), b, unicode"갈래를 바꿀 수 있다");
    }

    function test_Forkchoice_OnlyConsensusAndKnown() public {
        vm.expectRevert(abi.encodeWithSelector(MiniChain.UnknownBlock.selector, bytes32(uint256(7))));
        c.forkchoiceUpdated(bytes32(uint256(7)));
        vm.expectRevert(abi.encodeWithSelector(MiniChain.NotConsensus.selector, EVE));
        vm.prank(EVE);
        c.forkchoiceUpdated(g);
    }
}
