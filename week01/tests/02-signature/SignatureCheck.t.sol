// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest, Vm} from "./MiniTest.sol";
import {SignatureCheck} from "../src/SignatureCheck.sol";

contract SignatureCheckTest is MiniTest {
    uint256 internal constant N = 0xFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141;

    // secp256k1 기준점 G 의 좌표. 개인키 1 의 공개키가 곧 G 다.
    uint256 internal constant GX = 0x79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798;
    uint256 internal constant GY = 0x483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8;

    // 테스트 전용 개인키. 실제 자산이 있는 키가 아니다.
    uint256 internal constant ALICE_PK = 0xA11CE;
    uint256 internal constant BOB_PK = 0xB0B;

    SignatureCheck internal sc;
    bytes32 internal digest;

    function setUp() public {
        sc = new SignatureCheck();
        digest = keccak256("bv11 week01 signature test");
    }

    /// vm.sign 결과를 낮은 s 형태로 맞춘다(구현에 따라 높은 s 가 나와도 테스트가 흔들리지 않게).
    function _sign(uint256 pk, bytes32 d) internal pure returns (uint8 v, bytes32 r, bytes32 s) {
        (v, r, s) = vm.sign(pk, d);
        if (uint256(s) > N / 2) {
            s = bytes32(N - uint256(s));
            v = 55 - v; // 27 <-> 28
        }
    }

    // ---------- addressFromPublicKey ----------

    function test_Address_KeyOneVector() public view {
        bytes memory pub = abi.encodePacked(GX, GY);
        assertEq(sc.addressFromPublicKey(pub), vm.addr(1), unicode"개인키 1 의 공개키(G)로 만든 주소가 틀렸다");
    }

    function test_Address_MatchesWallet() public {
        Vm.Wallet memory w = vm.createWallet(BOB_PK);
        bytes memory pub = abi.encodePacked(w.publicKeyX, w.publicKeyY);
        assertEq(sc.addressFromPublicKey(pub), w.addr, unicode"공개키 해시의 마지막 20바이트가 주소다");
    }

    function testFuzz_Address_MatchesVmAddr(uint256 pk) public {
        pk = (pk % (N - 1)) + 1;
        Vm.Wallet memory w = vm.createWallet(pk);
        bytes memory pub = abi.encodePacked(w.publicKeyX, w.publicKeyY);
        assertEq(sc.addressFromPublicKey(pub), vm.addr(pk), unicode"임의의 키에서도 주소가 같아야 한다");
    }

    function test_Address_RevertsOnWrongLength() public {
        bytes memory pub = abi.encodePacked(GX, GY);
        bytes memory prefixed = bytes.concat(bytes1(0x04), pub); // 65바이트 (0x04 접두어 포함 형식)
        vm.expectRevert(abi.encodeWithSelector(SignatureCheck.InvalidPublicKeyLength.selector, 65));
        sc.addressFromPublicKey(prefixed);

        bytes memory compressed = bytes.concat(bytes1(0x02), bytes32(GX)); // 33바이트 (압축 형식)
        vm.expectRevert(abi.encodeWithSelector(SignatureCheck.InvalidPublicKeyLength.selector, 33));
        sc.addressFromPublicKey(compressed);
    }

    // ---------- recover ----------

    function test_Recover_ReturnsSigner() public view {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        assertEq(sc.recover(digest, v, r, s), vm.addr(ALICE_PK), unicode"서명한 계정의 주소가 복원되어야 한다");
    }

    function test_Recover_OtherDigestGivesOtherAddress() public view {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        bytes32 other = keccak256("bv11 week01 signature test (edited)");
        assertNotEq(sc.recover(other, v, r, s), vm.addr(ALICE_PK), unicode"메시지가 바뀌면 같은 주소가 나오면 안 된다");
    }

    function test_Recover_RevertsWhenEcrecoverFails() public {
        // r = s = 0 이면 ecrecover 는 address(0) 을 돌려준다.
        vm.expectRevert(SignatureCheck.InvalidSignature.selector);
        sc.recover(digest, 27, bytes32(0), bytes32(0));
    }

    function test_Recover_RevertsOnBadV() public {
        (, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        vm.expectRevert(SignatureCheck.InvalidSignature.selector);
        sc.recover(digest, 0, r, s);
        vm.expectRevert(SignatureCheck.InvalidSignature.selector);
        sc.recover(digest, 29, r, s);
    }

    function test_Recover_RejectsHighS() public {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        bytes32 highS = bytes32(N - uint256(s));
        uint8 flippedV = 55 - v;
        // 같은 서명의 "쌍둥이". ecrecover 만 쓰면 이것도 Alice 로 복원된다.
        assertEq(ecrecover(digest, flippedV, r, highS), vm.addr(ALICE_PK), unicode"전제: 쌍둥이 서명도 ecrecover 는 통과한다");
        vm.expectRevert(SignatureCheck.InvalidSignature.selector);
        sc.recover(digest, flippedV, r, highS);
    }

    // ---------- isSignedBy ----------

    function test_IsSignedBy_TrueForSigner() public view {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        assertTrue(sc.isSignedBy(digest, v, r, s, vm.addr(ALICE_PK)), unicode"Alice 의 서명이면 true");
    }

    function test_IsSignedBy_FalseForOtherAccount() public view {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        assertFalse(sc.isSignedBy(digest, v, r, s, vm.addr(BOB_PK)), unicode"Bob 의 서명이 아니면 false");
    }

    function test_IsSignedBy_ZeroAddressIsNeverSigner() public view {
        // 깨진 서명은 ecrecover 에서 address(0) 이 된다. expected 가 0 이라고 해서 true 가 되면 안 된다.
        assertFalse(
            sc.isSignedBy(digest, 27, bytes32(0), bytes32(0), address(0)),
            unicode"깨진 서명과 address(0) 을 같은 것으로 보면 안 된다"
        );
    }

    function test_IsSignedBy_FalseOnGarbageWithoutRevert() public view {
        (uint8 v, bytes32 r, bytes32 s) = _sign(ALICE_PK, digest);
        bytes32 highS = bytes32(N - uint256(s));
        assertFalse(sc.isSignedBy(digest, 55 - v, r, highS, vm.addr(ALICE_PK)), unicode"높은 s 서명은 false");
        assertFalse(sc.isSignedBy(digest, 99, r, s, vm.addr(ALICE_PK)), unicode"v 가 27/28 이 아니면 false");
    }
}
