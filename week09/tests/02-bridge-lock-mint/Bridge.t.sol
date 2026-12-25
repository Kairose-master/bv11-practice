// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {BridgeBase, SourceBridge, DestinationBridge, Message, Sig} from "../src/Bridge.sol";

interface Clock {
    function warp(uint256 newTimestamp) external;
}

contract BridgeTest is MiniTest {
    event Minted(bytes32 indexed id, address indexed recipient, uint256 amount);

    // 테스트 전용 개인키. 실제 자산이 있는 키가 아니다.
    uint256 internal constant PK1 = 0xA1;
    uint256 internal constant PK2 = 0xA2;
    uint256 internal constant PK3 = 0xA3;
    uint256 internal constant OUTSIDER = 0xBAD;

    // 한 EVM 안에서 chainId 를 바꿔 가며 두 체인을 흉내 낸다.
    uint256 internal constant SRC_CHAIN = 101;
    uint256 internal constant DST_CHAIN = 202;
    uint256 internal constant START = 1_700_000_000;
    uint256 internal constant DEADLINE = START + 1 hours;

    address internal constant ALICE = address(uint160(uint256(keccak256("bv11.week09.alice"))));
    address internal constant BOB = address(uint160(uint256(keccak256("bv11.week09.bob"))));

    SourceBridge internal src;
    DestinationBridge internal dst;

    function setUp() public {
        address[] memory signers = new address[](3);
        signers[0] = vm.addr(PK1);
        signers[1] = vm.addr(PK2);
        signers[2] = vm.addr(PK3);
        src = new SourceBridge(signers, 2);
        dst = new DestinationBridge(signers, 2);
        src.connect(DST_CHAIN, address(dst));
        dst.connect(SRC_CHAIN, address(src));
        vm.deal(ALICE, 10 ether);
        _on(SRC_CHAIN, START);
    }

    // ---------- 도우미 ----------

    function _on(uint256 chain, uint256 time) internal {
        vm.chainId(chain);
        Clock(address(vm)).warp(time);
    }

    function _lock(uint256 amount) internal returns (Message memory m) {
        vm.prank(ALICE);
        uint256 nonce = src.lock{value: amount}(BOB, DEADLINE);
        m = src.messageOf(nonce);
    }

    function _sign(uint256 pk, bytes32 digest) internal pure returns (Sig memory s) {
        (s.v, s.r, s.s) = vm.sign(pk, digest);
    }

    function _two(uint256 a, uint256 b, bytes32 digest) internal pure returns (Sig[] memory sigs) {
        sigs = new Sig[](2);
        sigs[0] = _sign(a, digest);
        sigs[1] = _sign(b, digest);
    }

    function _mintSigs(Message memory m) internal view returns (Sig[] memory) {
        return _two(PK1, PK3, dst.mintDigest(dst.messageId(m)));
    }

    function _refundSigs(Message memory m) internal view returns (Sig[] memory) {
        return _two(PK1, PK3, src.refundDigest(src.messageId(m)));
    }

    // ---------- 잠금 ----------

    function test_Lock_StoresMessage() public {
        Message memory m = _lock(1 ether);
        assertEq(m.sourceChainId, SRC_CHAIN, unicode"원 체인");
        assertEq(m.sourceBridge, address(src), unicode"원 체인 브리지");
        assertEq(m.destChainId, DST_CHAIN, unicode"도착 체인");
        assertEq(m.destBridge, address(dst), unicode"도착 체인 브리지");
        assertEq(m.nonce, 1, unicode"첫 메시지는 1번");
        assertEq(m.sender, ALICE, unicode"보낸 사람");
        assertEq(m.recipient, BOB, unicode"수취인");
        assertEq(m.amount, 1 ether, unicode"수량");
        assertEq(m.deadline, DEADLINE, unicode"기한");
        assertEq(address(src).balance, 1 ether, unicode"ETH 가 잠긴다");
        assertTrue(src.statusOf(1) == SourceBridge.Status.Locked, unicode"상태는 Locked");
    }

    function test_Lock_SameContentGetsNewId() public {
        Message memory a = _lock(1 ether);
        Message memory b = _lock(1 ether);
        assertEq(b.nonce, 2, unicode"번호는 하나씩 는다");
        assertNotEq(src.messageId(a), src.messageId(b), unicode"내용이 같아도 메시지는 다르다");
    }

    function test_Lock_RejectsBadInput() public {
        vm.expectRevert(SourceBridge.ZeroAmount.selector);
        src.lock(BOB, DEADLINE);
        vm.deal(address(this), 1 ether);
        vm.expectRevert(SourceBridge.ZeroRecipient.selector);
        src.lock{value: 1}(address(0), DEADLINE);
        vm.expectRevert(abi.encodeWithSelector(SourceBridge.DeadlinePassed.selector, START, START));
        src.lock{value: 1}(BOB, START);
    }

    // ---------- 발행 ----------

    function test_Mint_WithExactQuorum() public {
        Message memory m = _lock(1 ether);
        bytes32 id = dst.messageId(m);
        Sig[] memory sigs = _mintSigs(m);
        _on(DST_CHAIN, START + 10);
        vm.expectEmit(true, true, false, true, address(dst));
        emit Minted(id, BOB, 1 ether);
        dst.mint(m, sigs);
        assertEq(dst.balanceOf(BOB), 1 ether, unicode"수취인이 받는다");
        assertEq(dst.totalSupply(), 1 ether, unicode"발행량이 잠긴 양과 같다");
        assertTrue(dst.processed(id), unicode"처리한 메시지로 적힌다");
    }

    function test_Mint_AllSignersAnyOrder() public {
        Message memory m = _lock(1 ether);
        bytes32 d = dst.mintDigest(dst.messageId(m));
        Sig[] memory sigs = new Sig[](3);
        sigs[0] = _sign(PK3, d);
        sigs[1] = _sign(PK1, d);
        sigs[2] = _sign(PK2, d);
        _on(DST_CHAIN, START + 10);
        dst.mint(m, sigs);
        assertEq(dst.balanceOf(BOB), 1 ether, unicode"M 보다 많아도, 순서가 달라도 된다");
    }

    function test_Mint_RejectsReplay() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = _mintSigs(m);
        _on(DST_CHAIN, START + 10);
        dst.mint(m, sigs);
        // 다른 서명자 조합을 가져와도 메시지가 같으면 거부한다.
        bytes32 id = dst.messageId(m);
        Sig[] memory other = _two(PK2, PK3, dst.mintDigest(id));
        vm.expectRevert(abi.encodeWithSelector(DestinationBridge.AlreadyProcessed.selector, id));
        dst.mint(m, other);
        assertEq(dst.totalSupply(), 1 ether, unicode"한 번만 발행된다");
    }

    function test_Mint_RejectsTooFewSignatures() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = new Sig[](1);
        sigs[0] = _sign(PK1, dst.mintDigest(dst.messageId(m)));
        _on(DST_CHAIN, START + 10);
        vm.expectRevert(abi.encodeWithSelector(BridgeBase.NotEnoughSignatures.selector, uint256(1), uint256(2)));
        dst.mint(m, sigs);
    }

    function test_Mint_RejectsDuplicateSigner() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = _two(PK1, PK1, dst.mintDigest(dst.messageId(m)));
        _on(DST_CHAIN, START + 10);
        vm.expectRevert(abi.encodeWithSelector(BridgeBase.DuplicateSigner.selector, vm.addr(PK1)));
        dst.mint(m, sigs);
    }

    function test_Mint_RejectsOutsider() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = _two(PK1, OUTSIDER, dst.mintDigest(dst.messageId(m)));
        _on(DST_CHAIN, START + 10);
        vm.expectRevert(abi.encodeWithSelector(BridgeBase.NotSigner.selector, vm.addr(OUTSIDER)));
        dst.mint(m, sigs);
    }

    function test_Mint_RejectsBrokenSignature() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = _mintSigs(m);
        sigs[1].v = 99;
        _on(DST_CHAIN, START + 10);
        vm.expectRevert(abi.encodeWithSelector(BridgeBase.NotSigner.selector, address(0)));
        dst.mint(m, sigs);
    }

    function test_Mint_RejectsWrongRoute() public {
        Message memory good = _lock(1 ether);
        for (uint256 i = 0; i < 4; i++) {
            Message memory m = abi.decode(abi.encode(good), (Message));
            if (i == 0) m.sourceChainId = 999;
            if (i == 1) m.sourceBridge = address(0xBEEF);
            if (i == 2) m.destChainId = 999;
            if (i == 3) m.destBridge = address(0xBEEF);
            // 서명은 바뀐 내용에 맞게 제대로 되어 있다. 경로가 틀렸을 뿐이다.
            Sig[] memory sigs = _mintSigs(m);
            _on(DST_CHAIN, START + 10);
            vm.expectRevert(DestinationBridge.WrongRoute.selector);
            dst.mint(m, sigs);
        }
        assertEq(dst.totalSupply(), 0, unicode"아무것도 발행되지 않는다");
    }

    function test_Mint_DeadlineBoundary() public {
        Message memory a = _lock(1 ether);
        Message memory b = _lock(2 ether);
        Sig[] memory sa = _mintSigs(a);
        Sig[] memory sb = _mintSigs(b);
        _on(DST_CHAIN, DEADLINE);
        dst.mint(a, sa);
        assertEq(dst.totalSupply(), 1 ether, unicode"기한과 같은 시각에는 발행된다");
        _on(DST_CHAIN, DEADLINE + 1);
        vm.expectRevert(abi.encodeWithSelector(DestinationBridge.Expired.selector, DEADLINE + 1, DEADLINE));
        dst.mint(b, sb);
    }

    // ---------- 환불 (보상) ----------

    function test_Refund_AfterDeadlineReturnsEth() public {
        Message memory m = _lock(3 ether);
        Sig[] memory sigs = _refundSigs(m);
        _on(SRC_CHAIN, DEADLINE + 1);
        src.refund(m.nonce, sigs);
        assertEq(ALICE.balance, 10 ether, unicode"누가 불러도 보낸 사람에게 돌아간다");
        assertEq(address(src).balance, 0, unicode"잠긴 ETH 가 풀린다");
        assertTrue(src.statusOf(m.nonce) == SourceBridge.Status.Refunded, unicode"상태는 Refunded");
    }

    function test_Refund_RejectsAtDeadline() public {
        Message memory m = _lock(1 ether);
        Sig[] memory sigs = _refundSigs(m);
        _on(SRC_CHAIN, DEADLINE);
        vm.expectRevert(abi.encodeWithSelector(SourceBridge.TooEarly.selector, DEADLINE, DEADLINE));
        src.refund(m.nonce, sigs);
    }

    function test_Refund_NeedsNonMintConfirmation() public {
        Message memory m = _lock(1 ether);
        Sig[] memory mintSigs = _mintSigs(m);
        _on(DST_CHAIN, START + 10);
        dst.mint(m, mintSigs);

        // 이미 발행된 메시지다. 서명자들은 환불에 서명하지 않으므로 기한이 지나도 환불되지 않는다.
        _on(SRC_CHAIN, DEADLINE + 1);
        Sig[] memory none = new Sig[](0);
        vm.expectRevert(abi.encodeWithSelector(BridgeBase.NotEnoughSignatures.selector, uint256(0), uint256(2)));
        src.refund(m.nonce, none);
        assertEq(address(src).balance, dst.totalSupply(), unicode"잠긴 양과 발행량이 같다");
    }

    function test_Refund_RejectsMintSignatures() public {
        Message memory m = _lock(1 ether);
        Sig[] memory mintSigs = _mintSigs(m);
        _on(SRC_CHAIN, DEADLINE + 1);
        // 다른 값에 대한 서명이라 엉뚱한 주소가 복구된다. 그 주소까지는 정하지 않는다.
        vm.expectRevert();
        src.refund(m.nonce, mintSigs);
        assertTrue(src.statusOf(m.nonce) == SourceBridge.Status.Locked, unicode"발행 승인으로는 환불되지 않는다");
    }

    function test_Refund_OnlyOnceAndOnlyLocked() public {
        Message memory m = _lock(1 ether);
        _lock(1 ether);
        Sig[] memory sigs = _refundSigs(m);
        _on(SRC_CHAIN, DEADLINE + 1);
        src.refund(m.nonce, sigs);
        vm.expectRevert(abi.encodeWithSelector(SourceBridge.NotLocked.selector, m.nonce));
        src.refund(m.nonce, sigs);
        vm.expectRevert(abi.encodeWithSelector(SourceBridge.NotLocked.selector, uint256(99)));
        src.refund(99, sigs);
        assertEq(address(src).balance, 1 ether, unicode"다른 메시지의 ETH 는 그대로다");
    }

    function test_MintAndRefund_NeverBoth() public {
        Message memory m = _lock(1 ether);
        Sig[] memory mintSigs = _mintSigs(m);
        Sig[] memory refundSigs = _refundSigs(m);
        _on(SRC_CHAIN, DEADLINE + 1);
        src.refund(m.nonce, refundSigs);
        // 늦게 도착한 발행 승인은 쓸 수 없다.
        _on(DST_CHAIN, DEADLINE + 1);
        vm.expectRevert(abi.encodeWithSelector(DestinationBridge.Expired.selector, DEADLINE + 1, DEADLINE));
        dst.mint(m, mintSigs);
        assertEq(dst.totalSupply(), 0, unicode"환불된 메시지는 발행되지 않는다");
    }
}
