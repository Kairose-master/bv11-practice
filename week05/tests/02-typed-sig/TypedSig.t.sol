// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {TypedSig} from "../src/TypedSig.sol";

contract TypedSigTest is MiniTest {
    // 테스트 전용 개인키. 실제 자산이 있는 키가 아니다.
    uint256 internal constant ALICE_PK = 0xA11CE;
    uint256 internal constant BOB_PK = 0xB0B;
    address internal constant RELAYER = address(0xC0FFEE);
    uint256 internal constant OTHER_CHAIN = 5;

    // README 에 적힌 형식 문자열과 공식을 테스트 쪽에서 따로 계산한다.
    bytes32 internal constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 internal constant TRANSFER_TYPEHASH =
        keccak256("Transfer(address from,address to,uint256 amount,uint256 nonce)");

    TypedSig internal ts;
    address internal alice;
    address internal bob;

    function setUp() public {
        alice = vm.addr(ALICE_PK);
        bob = vm.addr(BOB_PK);
        ts = new TypedSig();
        _fund(ts, alice, 2 ether);
    }

    function _fund(TypedSig t, address who, uint256 amount) internal {
        vm.deal(who, amount);
        vm.prank(who);
        t.deposit{value: amount}();
    }

    function _domain(address verifying, uint256 chain) internal pure returns (bytes32) {
        return keccak256(
            abi.encode(DOMAIN_TYPEHASH, keccak256("BV11 TypedSig"), keccak256("1"), chain, verifying)
        );
    }

    function _structHash(address from, address to, uint256 amount, uint256 nonce) internal pure returns (bytes32) {
        return keccak256(abi.encode(TRANSFER_TYPEHASH, from, to, amount, nonce));
    }

    function _digest(address verifying, uint256 chain, address from, address to, uint256 amount, uint256 nonce)
        internal
        pure
        returns (bytes32)
    {
        return keccak256(abi.encodePacked(hex"1901", _domain(verifying, chain), _structHash(from, to, amount, nonce)));
    }

    /// alice 의 잔액을 bob 에게 보내는 Transfer 에 pk 로 서명한다.
    function _sig(uint256 pk, address verifying, uint256 chain, uint256 amount, uint256 nonce)
        internal
        view
        returns (uint8 v, bytes32 r, bytes32 s)
    {
        return vm.sign(pk, _digest(verifying, chain, alice, bob, amount, nonce));
    }

    // ---------- 도메인 ----------

    function test_Domain_SeparatorMatchesSpec() public view {
        assertEq(
            ts.domainSeparator(),
            _domain(address(ts), block.chainid),
            unicode"도메인 구분자는 이름·버전·chainId·검증 컨트랙트 주소를 abi.encode 해 해시한 값"
        );
    }

    function test_Domain_FollowsChainId() public {
        bytes32 before = ts.domainSeparator();
        vm.chainId(OTHER_CHAIN);
        bytes32 afterFork = ts.domainSeparator();
        assertEq(afterFork, _domain(address(ts), OTHER_CHAIN), unicode"도메인에는 지금 체인의 chainId 가 들어간다");
        assertNotEq(afterFork, before, unicode"chainId 가 바뀌면 도메인 구분자도 바뀐다");
    }

    function test_Domain_DiffersPerContract() public {
        TypedSig other = new TypedSig();
        assertNotEq(other.domainSeparator(), ts.domainSeparator(), unicode"같은 코드라도 컨트랙트 주소가 다르면 도메인이 다르다");
    }

    // ---------- 해시 ----------

    function test_Hash_StructHashMatchesSpec() public view {
        assertEq(
            ts.hashTransfer(alice, bob, 1 ether, 0),
            _structHash(alice, bob, 1 ether, 0),
            unicode"구조체 해시는 형식 해시와 필드를 abi.encode 해 해시한 값"
        );
        assertEq(ts.hashTransfer(alice, bob, 1 ether, 7), _structHash(alice, bob, 1 ether, 7), unicode"논스도 구조체 해시에 들어간다");
    }

    function test_Hash_DigestMatchesSpec() public view {
        assertEq(
            ts.transferDigest(alice, bob, 1 ether, 0),
            _digest(address(ts), block.chainid, alice, bob, 1 ether, 0),
            unicode"digest = keccak256(0x1901 ‖ 도메인 구분자 ‖ 구조체 해시)"
        );
    }

    // ---------- transferWithSig: 성공 ----------

    function test_Transfer_MovesBalanceAndBumpsNonce() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 1 ether, 0);
        vm.prank(RELAYER);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);
        assertEq(ts.balanceOf(alice), 1 ether, unicode"보낸 쪽 잔액이 줄어야 한다");
        assertEq(ts.balanceOf(bob), 1 ether, unicode"받는 쪽 잔액이 늘어야 한다");
        assertEq(ts.balanceOf(RELAYER), 0, unicode"제출한 사람의 잔액은 그대로");
        assertEq(ts.nonces(alice), 1, unicode"성공하면 보낸 쪽 논스가 1 늘어야 한다");
    }

    function test_Transfer_NextNonceSignatureWorks() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 0.5 ether, 0);
        ts.transferWithSig(alice, bob, 0.5 ether, v, r, s);
        (v, r, s) = _sig(ALICE_PK, address(ts), block.chainid, 0.5 ether, 1);
        ts.transferWithSig(alice, bob, 0.5 ether, v, r, s);
        assertEq(ts.balanceOf(bob), 1 ether, unicode"논스 0, 1 서명이 차례로 통과해야 한다");
        assertEq(ts.nonces(alice), 2, unicode"논스는 2");
    }

    // ---------- transferWithSig: 재사용과 다른 도메인 ----------

    function test_Transfer_ReplayRejected() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 1 ether, 0);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);
        assertEq(ts.balanceOf(bob), 1 ether, unicode"같은 서명은 한 번만 쓰인다");
    }

    function test_Transfer_RejectsOtherChain() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 1 ether, 0);
        vm.chainId(OTHER_CHAIN);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);

        (v, r, s) = _sig(ALICE_PK, address(ts), OTHER_CHAIN, 1 ether, 0);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);
        assertEq(ts.balanceOf(bob), 1 ether, unicode"지금 체인용으로 서명한 것은 통과한다");
    }

    function test_Transfer_RejectsOtherContract() public {
        TypedSig other = new TypedSig();
        _fund(other, alice, 2 ether);
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 1 ether, 0);

        vm.expectRevert(TypedSig.InvalidSignature.selector);
        other.transferWithSig(alice, bob, 1 ether, v, r, s);

        ts.transferWithSig(alice, bob, 1 ether, v, r, s);
        assertEq(ts.balanceOf(bob), 1 ether, unicode"서명한 컨트랙트에서는 통과한다");
        assertEq(other.balanceOf(bob), 0, unicode"다른 컨트랙트에서는 옮겨지지 않는다");
    }

    // ---------- transferWithSig: 서명 검사 ----------

    function test_Transfer_RejectsWrongSigner() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(BOB_PK, address(ts), block.chainid, 1 ether, 0);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 1 ether, v, r, s);

        // 서명 검사가 잔액 검사보다 먼저다.
        (v, r, s) = _sig(BOB_PK, address(ts), block.chainid, 3 ether, 0);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 3 ether, v, r, s);
    }

    function test_Transfer_RejectsTamperedFields() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 1 ether, 0);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 2 ether, v, r, s);
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, RELAYER, 1 ether, v, r, s);
        assertEq(ts.balanceOf(alice), 2 ether, unicode"금액이나 수취인을 바꾸면 옮겨지지 않는다");
    }

    function test_Transfer_GarbageSignatureReverts() public {
        // r = s = 0 이면 ecrecover 는 address(0) 을 돌려준다.
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(alice, bob, 1 ether, 27, bytes32(0), bytes32(0));
        // from 이 address(0) 이어도 깨진 서명이 통과하면 안 된다.
        vm.expectRevert(TypedSig.InvalidSignature.selector);
        ts.transferWithSig(address(0), bob, 0, 27, bytes32(0), bytes32(0));
    }

    // ---------- transferWithSig: 다른 사전조건 ----------

    function test_Transfer_RevertsOnZeroTo() public {
        // 수취인 검사가 가장 먼저다. 서명이 깨져 있어도 ZeroAddress 가 나온다.
        vm.expectRevert(TypedSig.ZeroAddress.selector);
        ts.transferWithSig(alice, address(0), 1 ether, 27, bytes32(0), bytes32(0));
    }

    function test_Transfer_InsufficientBalanceKeepsNonce() public {
        (uint8 v, bytes32 r, bytes32 s) = _sig(ALICE_PK, address(ts), block.chainid, 3 ether, 0);
        vm.expectRevert(abi.encodeWithSelector(TypedSig.InsufficientBalance.selector, 2 ether, 3 ether));
        ts.transferWithSig(alice, bob, 3 ether, v, r, s);
        assertEq(ts.nonces(alice), 0, unicode"실패한 요청은 논스를 쓰지 않는다");
    }
}
