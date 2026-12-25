// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {SlotMath} from "../src/SlotMath.sol";

/// 책 장 2 의 계약 X. 상태 변수 순서와 자료형은 책과 같다.
contract LayoutX {
    uint128 internal A;
    uint256 internal B;
    uint128 internal C;
    mapping(uint256 => uint256) internal M;
    uint256[] internal D;
    uint256 internal E;

    function fill() external {
        A = 0xA1;
        B = 0xB2;
        C = 0xC3;
        M[7] = 77;
        D.push(10);
        D.push(20);
        D.push(30);
        E = 0xE5;
    }

    function setM(uint256 key, uint256 value) external {
        M[key] = value;
    }

    function pushD(uint256 value) external {
        D.push(value);
    }
}

/// 책 장 2 의 계약 Y. A 와 C 를 붙여 선언했다.
contract LayoutY {
    uint128 internal A;
    uint128 internal C;
    uint256 internal B;
    mapping(uint256 => uint256) internal M;
    uint256[] internal D;
    uint256 internal E;

    function fill() external {
        A = 0xA1;
        C = 0xC3;
        B = 0xB2;
        M[7] = 77;
        D.push(10);
        D.push(20);
        D.push(30);
        E = 0xE5;
    }
}

/// 주소 키 매핑, 작은 원소 배열, uint128 두 개. 슬롯은 0, 1, 2 다.
contract Extras {
    mapping(address => uint256) internal bal; // 슬롯 0
    uint64[] internal small; // 슬롯 1
    uint128 internal lo; // 슬롯 2 의 하위 16바이트
    uint128 internal hi; // 슬롯 2 의 상위 16바이트

    function setBal(address who, uint256 v) external {
        bal[who] = v;
    }

    function pushSmall(uint64 v) external {
        small.push(v);
    }

    function setPair(uint128 l, uint128 h) external {
        lo = l;
        hi = h;
    }
}

contract SlotMathTest is MiniTest {
    SlotMath internal sm;
    LayoutX internal x;
    LayoutY internal y;
    Extras internal ex;

    address internal constant ALICE = address(0xA11CE);

    function setUp() public {
        sm = new SlotMath();
        x = new LayoutX();
        y = new LayoutY();
        ex = new Extras();
    }

    function _load(address target, uint256 slot) internal view returns (uint256) {
        return uint256(vm.load(target, bytes32(slot)));
    }

    function _loadAt(address target, bytes32 slot) internal view returns (uint256) {
        return uint256(vm.load(target, slot));
    }

    // ---------- 선언 순서와 패킹 ----------

    function test_LayoutX_Slots() public {
        (uint256 a, uint256 b, uint256 c, uint256 m, uint256 d, uint256 e) = sm.layoutX();
        assertEq(a, 0, unicode"X.A 는 슬롯 0");
        assertEq(b, 1, unicode"X.B 는 슬롯 0 의 남은 16바이트에 못 들어가 슬롯 1");
        assertEq(c, 2, unicode"X.C 는 지나간 빈칸으로 돌아가지 않고 슬롯 2");
        assertEq(m, 3, unicode"X.M 의 기준 슬롯 3");
        assertEq(d, 4, unicode"X.D 의 기준 슬롯 4");
        assertEq(e, 5, unicode"X.E 는 슬롯 5");

        // 실제 스토리지와 대조한다
        x.fill();
        assertEq(uint128(_load(address(x), a)), 0xA1, unicode"슬롯 a 의 하위 16바이트에 A");
        assertEq(_load(address(x), b), 0xB2, unicode"슬롯 b 에 B");
        assertEq(uint128(_load(address(x), c)), 0xC3, unicode"슬롯 c 의 하위 16바이트에 C");
        assertEq(_load(address(x), d), 3, unicode"배열 기준 슬롯에는 길이");
        assertEq(_load(address(x), e), 0xE5, unicode"슬롯 e 에 E");
    }

    function test_LayoutY_Slots() public {
        (uint256 a, uint256 b, uint256 c, uint256 m, uint256 d, uint256 e) = sm.layoutY();
        assertEq(a, 0, unicode"Y.A 는 슬롯 0");
        assertEq(c, 0, unicode"Y.C 는 A 와 슬롯 0 을 나눠 쓴다");
        assertEq(b, 1, unicode"Y.B 는 슬롯 1");
        assertEq(m, 2, unicode"앞에서 슬롯 하나를 아껴 M 의 기준 슬롯이 2 가 된다");
        assertEq(d, 3, unicode"Y.D 의 기준 슬롯 3");
        assertEq(e, 4, unicode"Y.E 는 슬롯 4");
        assertEq(sm.cByteOffsetInY(), 16, unicode"Y.C 는 슬롯 0 의 상위 16바이트(바이트 16부터)");

        y.fill();
        uint256 w = _load(address(y), 0);
        assertEq(w, 0xA1 | (uint256(0xC3) << 128), unicode"슬롯 0 = A + 2^128 × C");
        assertEq(_load(address(y), d), 3, unicode"배열 길이");
        assertEq(_load(address(y), e), 0xE5, unicode"E");
    }

    function test_PackTwo_MatchesStorage() public {
        ex.setPair(0x1111, 0x2222);
        assertEq(vm.load(address(ex), bytes32(uint256(2))), sm.packTwo(0x1111, 0x2222), unicode"실제 슬롯 값과 같아야 한다");
    }

    function test_PackTwo_FirstDeclaredIsLow() public view {
        assertEq(sm.packTwo(1, 0), bytes32(uint256(1)), unicode"먼저 선언된 값이 하위 바이트");
        assertEq(sm.packTwo(0, 1), bytes32(uint256(1) << 128), unicode"나중 값은 상위 16바이트");
    }

    function testFuzz_Halves_RoundTrip(uint128 low, uint128 high) public view {
        bytes32 w = sm.packTwo(low, high);
        assertEq(uint256(sm.lowHalf(w)), uint256(low), unicode"하위 절반 왕복");
        assertEq(uint256(sm.highHalf(w)), uint256(high), unicode"상위 절반 왕복");
    }

    // ---------- 매핑 ----------

    function test_MappingSlot_Spec() public view {
        assertEq(sm.mappingSlot(7, 3), keccak256(abi.encode(uint256(7), uint256(3))), unicode"keccak256(h(k) ‖ p): 키가 앞, 기준 슬롯이 뒤");
    }

    function test_MappingSlot_MatchesStorage() public {
        x.fill();
        assertEq(_loadAt(address(x), sm.mappingSlot(7, 3)), 77, unicode"X.M[7] 이 계산한 슬롯에 있다");
    }

    function test_MappingSlot_BaseSlotChangesLocation() public {
        y.fill();
        assertEq(_loadAt(address(y), sm.mappingSlot(7, 2)), 77, unicode"Y 에서는 기준 슬롯 2 로 계산해야 찾는다");
        assertEq(_loadAt(address(y), sm.mappingSlot(7, 3)), 0, unicode"X 의 기준 슬롯으로 계산하면 빈 슬롯");
        assertNotEq(sm.mappingSlot(7, 2), sm.mappingSlot(7, 3), unicode"이름과 키가 같아도 기준 슬롯이 다르면 위치가 다르다");
    }

    function testFuzz_MappingSlot_MatchesStorage(uint256 key, uint256 value) public {
        x.setM(key, value);
        assertEq(_loadAt(address(x), sm.mappingSlot(key, 3)), value, unicode"임의의 키");
    }

    function test_MappingSlotAddr_MatchesStorage() public {
        ex.setBal(ALICE, 500);
        assertEq(_loadAt(address(ex), sm.mappingSlotAddr(ALICE, 0)), 500, unicode"주소 키도 32바이트로 채워 해시한다");
        assertEq(
            sm.mappingSlotAddr(ALICE, 0),
            keccak256(abi.encode(ALICE, uint256(0))),
            unicode"주소는 왼쪽을 0 으로 채운 32바이트"
        );
    }

    // ---------- 동적 배열 ----------

    function test_ArrayDataStart_Spec() public view {
        assertEq(sm.arrayDataStart(4), keccak256(abi.encode(uint256(4))), unicode"원소 영역 시작 = keccak256(p)");
    }

    function test_ArrayElementSlot_MatchesStorage() public {
        x.fill();
        assertEq(_loadAt(address(x), sm.arrayElementSlot(4, 0)), 10, unicode"D[0]");
        assertEq(_loadAt(address(x), sm.arrayElementSlot(4, 1)), 20, unicode"D[1]");
        assertEq(_loadAt(address(x), sm.arrayElementSlot(4, 2)), 30, unicode"D[2]");
    }

    function test_Array_PushDoesNotMoveNextVariable() public {
        x.fill();
        x.pushD(40);
        assertEq(_load(address(x), 4), 4, unicode"길이가 4 로 늘었다");
        assertEq(_loadAt(address(x), sm.arrayElementSlot(4, 3)), 40, unicode"새 원소는 계산한 영역에 들어간다");
        assertEq(_load(address(x), 5), 0xE5, unicode"뒤에 선언된 E 는 그대로 슬롯 5");
    }

    function test_PackedElement_MatchesStorage() public {
        for (uint64 i = 0; i < 6; i++) {
            ex.pushSmall(1000 + i);
        }
        for (uint256 i = 0; i < 6; i++) {
            (bytes32 slot, uint256 off) = sm.packedElement(1, i, 8);
            uint256 word = _loadAt(address(ex), slot);
            assertEq((word >> (off * 8)) & type(uint64).max, 1000 + i, unicode"uint64 원소는 슬롯 하나에 넷씩, 하위 바이트부터");
        }
    }

    function test_PackedElement_Vectors() public view {
        uint256 start = uint256(keccak256(abi.encode(uint256(1))));
        (bytes32 s, uint256 o) = sm.packedElement(1, 5, 8);
        assertEq(uint256(s), start + 1, unicode"uint64 의 5번째: 둘째 슬롯");
        assertEq(o, 8, unicode"그 슬롯의 바이트 8");
        (s, o) = sm.packedElement(1, 3, 32);
        assertEq(uint256(s), start + 3, unicode"32바이트 원소는 한 슬롯에 하나");
        assertEq(o, 0, unicode"바이트 0");
        (s, o) = sm.packedElement(1, 3, 12);
        assertEq(uint256(s), start + 1, unicode"12바이트 원소는 한 슬롯에 둘(남는 8바이트는 비운다)");
        assertEq(o, 12, unicode"둘째 자리는 바이트 12");
        (s, o) = sm.packedElement(1, 33, 1);
        assertEq(uint256(s), start + 1, unicode"1바이트 원소는 한 슬롯에 32개");
        assertEq(o, 1, unicode"33번째는 둘째 슬롯의 바이트 1");
    }

    function test_PackedElement_RevertsOnZeroSize() public {
        vm.expectRevert(abi.encodeWithSelector(SlotMath.BadElementSize.selector, 0));
        sm.packedElement(1, 0, 0);
    }

    function test_PackedElement_RevertsOnTooLarge() public {
        vm.expectRevert(abi.encodeWithSelector(SlotMath.BadElementSize.selector, 33));
        sm.packedElement(1, 0, 33);
    }
}
