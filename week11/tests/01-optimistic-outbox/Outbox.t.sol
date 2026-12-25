// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {Outbox} from "../src/Outbox.sol";

interface Clock {
    function warp(uint256 newTimestamp) external;
}

/// ETH 를 받는 도중 같은 출금을 한 번 더 시도하는 수취인
contract GreedyRecipient {
    Outbox internal outbox;
    bytes internal again;
    bool public secondCallSucceeded;

    function arm(Outbox o, bytes calldata data) external {
        outbox = o;
        again = data;
    }

    receive() external payable {
        bytes memory data = again;
        if (data.length == 0) return;
        delete again;
        (secondCallSucceeded,) = address(outbox).call(data);
    }
}

contract OutboxTest is MiniTest {
    address internal constant PROPOSER = address(uint160(uint256(keccak256("bv11.week11.proposer"))));
    address internal constant CHALLENGER = address(uint160(uint256(keccak256("bv11.week11.challenger"))));
    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week11.alice"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week11.bob"))));

    uint256 internal constant PERIOD = 7 days;
    uint256 internal constant START = 1_700_000_000;

    Outbox internal outbox;

    function setUp() public {
        outbox = new Outbox(PROPOSER, CHALLENGER, PERIOD);
        vm.deal(address(outbox), 100 ether);
        _at(START);
    }

    // ---------- 도우미: README 의 공식을 테스트 쪽에서 따로 계산한다 ----------

    function _at(uint256 time) internal {
        Clock(address(vm)).warp(time);
    }

    function _leaf(uint256 nonce, address to, uint256 amount) internal pure returns (bytes32) {
        return keccak256(bytes.concat(bytes1(0x00), abi.encode(nonce, to, amount)));
    }

    function _pair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return keccak256(bytes.concat(bytes1(0x01), a, b));
    }

    /// 잎 네 개짜리 트리의 루트
    function _root(bytes32[4] memory l) internal pure returns (bytes32) {
        return _pair(_pair(l[0], l[1]), _pair(l[2], l[3]));
    }

    function _proof(bytes32[4] memory l, uint256 i) internal pure returns (bytes32[] memory p) {
        p = new bytes32[](2);
        p[0] = l[i ^ 1];
        p[1] = i < 2 ? _pair(l[2], l[3]) : _pair(l[0], l[1]);
    }

    /// 0: 앨리스 1 ETH, 1: 밥 2 ETH, 2: 앨리스 3 ETH, 3: 밥 4 ETH
    function _leaves() internal pure returns (bytes32[4] memory l) {
        l[0] = _leaf(0, ALICE, 1 ether);
        l[1] = _leaf(1, BOB, 2 ether);
        l[2] = _leaf(2, ALICE, 3 ether);
        l[3] = _leaf(3, BOB, 4 ether);
    }

    function _propose(bytes32 root) internal returns (uint256) {
        vm.prank(PROPOSER);
        return outbox.propose(root);
    }

    // ---------- 잎과 증명 ----------

    function test_Leaf_MatchesSpec() public view {
        assertEq(outbox.leafOf(7, ALICE, 5), _leaf(7, ALICE, 5), unicode"0x00 을 앞에 붙인 abi.encode 의 해시");
    }

    function test_Verify_EveryPosition() public view {
        bytes32[4] memory l = _leaves();
        bytes32 root = _root(l);
        for (uint256 i = 0; i < 4; i++) {
            assertTrue(outbox.verify(root, l[i], i, _proof(l, i)), unicode"제 위치의 증명은 맞다");
            assertFalse(outbox.verify(root, l[i], i ^ 1, _proof(l, i)), unicode"위치가 다르면 틀리다");
        }
    }

    function test_Verify_RejectsIndexBeyondTree() public view {
        bytes32[4] memory l = _leaves();
        bytes32 root = _root(l);
        assertTrue(outbox.verify(root, l[1], 1, _proof(l, 1)), unicode"위치 1");
        assertFalse(outbox.verify(root, l[1], 5, _proof(l, 1)), unicode"잎이 네 개인데 위치가 5");
    }

    // ---------- 제출 ----------

    function test_Propose_StoresRootAndTime() public {
        bytes32 root = _root(_leaves());
        assertEq(_propose(root), 0, unicode"첫 번호는 0");
        _at(START + 100);
        assertEq(_propose(bytes32(uint256(1))), 1, unicode"다음 번호는 1");
        Outbox.Proposal memory p = outbox.proposalOf(0);
        assertEq(p.root, root, unicode"루트");
        assertEq(p.proposedAt, START, unicode"제출한 시각");
        assertFalse(p.rejected, unicode"처음에는 무효가 아니다");
    }

    function test_Propose_RejectsOutsiderAndZero() public {
        vm.expectRevert(abi.encodeWithSelector(Outbox.NotProposer.selector, ALICE));
        vm.prank(ALICE);
        outbox.propose(bytes32(uint256(1)));
        vm.expectRevert(Outbox.ZeroRoot.selector);
        vm.prank(PROPOSER);
        outbox.propose(bytes32(0));
    }

    // ---------- 이의 제기 기간 ----------

    function test_Withdraw_RevertsInsidePeriod() public {
        bytes32[4] memory l = _leaves();
        uint256 id = _propose(_root(l));
        bytes32[] memory proof = _proof(l, 0);
        _at(START + PERIOD - 1);
        vm.expectRevert(
            abi.encodeWithSelector(Outbox.StillInChallengePeriod.selector, START + PERIOD - 1, START + PERIOD)
        );
        outbox.withdraw(id, 0, ALICE, 1 ether, 0, proof);
    }

    function test_Withdraw_WorksExactlyAtEnd() public {
        bytes32[4] memory l = _leaves();
        uint256 id = _propose(_root(l));
        _at(START + PERIOD);
        outbox.withdraw(id, 0, ALICE, 1 ether, 0, _proof(l, 0));
        assertEq(ALICE.balance, 1 ether, unicode"끝나는 시각부터 출금된다");
        assertTrue(outbox.claimed(l[0]), unicode"출금한 잎으로 적힌다");
    }

    function test_Reject_BoundaryDoesNotOverlapWithdraw() public {
        uint256 a = _propose(bytes32(uint256(1)));
        uint256 b = _propose(bytes32(uint256(2)));
        _at(START + PERIOD - 1);
        vm.prank(CHALLENGER);
        outbox.reject(a);
        assertTrue(outbox.proposalOf(a).rejected, unicode"끝나기 1초 전까지는 무효로 만들 수 있다");
        _at(START + PERIOD);
        vm.expectRevert(abi.encodeWithSelector(Outbox.ChallengePeriodOver.selector, START + PERIOD, START + PERIOD));
        vm.prank(CHALLENGER);
        outbox.reject(b);
    }

    function test_Reject_OnlyChallengerOnlyOnce() public {
        uint256 id = _propose(bytes32(uint256(1)));
        vm.expectRevert(abi.encodeWithSelector(Outbox.NotChallenger.selector, PROPOSER));
        vm.prank(PROPOSER);
        outbox.reject(id);
        vm.expectRevert(abi.encodeWithSelector(Outbox.UnknownProposal.selector, uint256(9)));
        vm.prank(CHALLENGER);
        outbox.reject(9);
        vm.prank(CHALLENGER);
        outbox.reject(id);
        vm.expectRevert(abi.encodeWithSelector(Outbox.ProposalRejected.selector, id));
        vm.prank(CHALLENGER);
        outbox.reject(id);
    }

    function test_Withdraw_RevertsOnRejectedRoot() public {
        bytes32[4] memory l = _leaves();
        uint256 id = _propose(_root(l));
        vm.prank(CHALLENGER);
        outbox.reject(id);
        bytes32[] memory proof = _proof(l, 0);
        _at(START + PERIOD);
        vm.expectRevert(abi.encodeWithSelector(Outbox.ProposalRejected.selector, id));
        outbox.withdraw(id, 0, ALICE, 1 ether, 0, proof);
    }

    // ---------- 출금 ----------

    function test_Withdraw_AllLeaves() public {
        bytes32[4] memory l = _leaves();
        uint256 id = _propose(_root(l));
        _at(START + PERIOD + 1);
        for (uint256 i = 0; i < 4; i++) {
            outbox.withdraw(id, i, i % 2 == 0 ? ALICE : BOB, (i + 1) * 1 ether, i, _proof(l, i));
        }
        assertEq(ALICE.balance, 4 ether, unicode"앨리스 1 + 3");
        assertEq(BOB.balance, 6 ether, unicode"밥 2 + 4");
        assertEq(address(outbox).balance, 90 ether, unicode"나간 만큼 준다");
    }

    function test_Withdraw_RejectsChangedContent() public {
        bytes32[4] memory l = _leaves();
        uint256 id = _propose(_root(l));
        bytes32[] memory proof = _proof(l, 0);
        _at(START + PERIOD);
        vm.expectRevert(Outbox.InvalidProof.selector);
        outbox.withdraw(id, 0, ALICE, 2 ether, 0, proof);
        vm.expectRevert(Outbox.InvalidProof.selector);
        outbox.withdraw(id, 0, BOB, 1 ether, 0, proof);
        vm.expectRevert(abi.encodeWithSelector(Outbox.UnknownProposal.selector, uint256(1)));
        outbox.withdraw(1, 0, ALICE, 1 ether, 0, proof);
    }

    function test_Withdraw_OnceEvenAcrossRoots() public {
        // 두 번째 루트에도 앨리스의 0번 출금이 그대로 들어 있다.
        bytes32[4] memory l = _leaves();
        uint256 first = _propose(_root(l));
        bytes32[4] memory l2 = _leaves();
        l2[3] = _leaf(4, BOB, 9 ether);
        uint256 second = _propose(_root(l2));
        bytes32[] memory p1 = _proof(l, 0);
        bytes32[] memory p2 = _proof(l2, 0);
        _at(START + PERIOD);
        outbox.withdraw(first, 0, ALICE, 1 ether, 0, p1);
        vm.expectRevert(abi.encodeWithSelector(Outbox.AlreadyClaimed.selector, l[0]));
        outbox.withdraw(first, 0, ALICE, 1 ether, 0, p1);
        vm.expectRevert(abi.encodeWithSelector(Outbox.AlreadyClaimed.selector, l[0]));
        outbox.withdraw(second, 0, ALICE, 1 ether, 0, p2);
        assertEq(ALICE.balance, 1 ether, unicode"한 번만 받는다");
    }

    function test_Withdraw_ReentrantRecipientGetsPaidOnce() public {
        GreedyRecipient greedy = new GreedyRecipient();
        bytes32[4] memory l = _leaves();
        l[2] = _leaf(2, address(greedy), 3 ether);
        uint256 id = _propose(_root(l));
        bytes32[] memory proof = _proof(l, 2);
        greedy.arm(outbox, abi.encodeCall(Outbox.withdraw, (id, 2, address(greedy), 3 ether, 2, proof)));
        _at(START + PERIOD);
        outbox.withdraw(id, 2, address(greedy), 3 ether, 2, proof);
        assertFalse(greedy.secondCallSucceeded(), unicode"받는 도중의 두 번째 출금은 거부된다");
        assertEq(address(greedy).balance, 3 ether, unicode"한 번만 받는다");
    }

    function test_Withdraw_SendFailureKeepsClaim() public {
        // 이 테스트 컨트랙트는 ETH 를 받지 않는다.
        bytes32[4] memory l = _leaves();
        l[1] = _leaf(1, address(this), 2 ether);
        uint256 id = _propose(_root(l));
        bytes32[] memory proof = _proof(l, 1);
        _at(START + PERIOD);
        vm.expectRevert(Outbox.SendFailed.selector);
        outbox.withdraw(id, 1, address(this), 2 ether, 1, proof);
        assertFalse(outbox.claimed(l[1]), unicode"보내지 못했으면 출금한 것으로 적지 않는다");
    }
}
