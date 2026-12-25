// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {NestedSlots} from "../src/NestedSlots.sol";

/// 슬롯을 대조할 대상. 상태 변수는 선언 순서대로 슬롯 0~5 에 놓인다.
contract Book {
    struct Position {
        uint128 amount;
        uint64 since;
        bool active;
        address owner;
        uint256 debt;
    }

    uint256 internal count; // 슬롯 0
    mapping(address => mapping(address => uint256)) internal allowance; // 슬롯 1
    mapping(uint256 => mapping(address => uint256)) internal balances; // 슬롯 2
    mapping(address => Position) internal positions; // 슬롯 3
    Position[] internal list; // 슬롯 4
    mapping(uint256 => uint256[]) internal history; // 슬롯 5

    function approve(address owner, address spender, uint256 v) external {
        allowance[owner][spender] = v;
    }

    function setBalance(uint256 id, address account, uint256 v) external {
        balances[id][account] = v;
    }

    function setPosition(address key, uint128 amount, uint64 since, bool active, address owner, uint256 debt)
        external
    {
        positions[key] = Position(amount, since, active, owner, debt);
    }

    function pushPosition(uint128 amount, uint64 since, bool active, address owner, uint256 debt) external {
        list.push(Position(amount, since, active, owner, debt));
        count = list.length;
    }

    function pushHistory(uint256 key, uint256 v) external {
        history[key].push(v);
    }
}

contract NestedSlotsTest is MiniTest {
    NestedSlots internal ns;
    Book internal book;

    address internal constant ALICE = address(0xA11CE);
    address internal constant BOB = address(0xB0B);

    uint256 internal constant ALLOWANCE = 1;
    uint256 internal constant BALANCES = 2;
    uint256 internal constant POSITIONS = 3;
    uint256 internal constant LIST = 4;
    uint256 internal constant HISTORY = 5;

    function setUp() public {
        ns = new NestedSlots();
        book = new Book();
    }

    function _load(bytes32 slot) internal view returns (uint256) {
        return uint256(vm.load(address(book), slot));
    }

    /// 계산한 위치에서 필드 값을 읽는다.
    function _mapField(address key, uint256 fieldIndex) internal view returns (uint256) {
        (bytes32 slot, uint256 off, uint256 size) = ns.mappingStructField(key, POSITIONS, fieldIndex);
        return ns.extract(vm.load(address(book), slot), off, size);
    }

    function _listField(uint256 index, uint256 fieldIndex) internal view returns (uint256) {
        (bytes32 slot, uint256 off, uint256 size) = ns.structArrayField(LIST, index, fieldIndex);
        return ns.extract(vm.load(address(book), slot), off, size);
    }

    // ---------- 중첩 매핑 ----------

    function test_Nested_Spec() public view {
        bytes32 innerBase = keccak256(abi.encode(ALICE, ALLOWANCE));
        assertEq(
            ns.nestedSlot(ALICE, BOB, ALLOWANCE),
            keccak256(abi.encode(BOB, innerBase)),
            unicode"keccak256(h(inner) ‖ keccak256(h(outer) ‖ p))"
        );
    }

    function test_Nested_MatchesStorage() public {
        book.approve(ALICE, BOB, 111);
        book.approve(BOB, ALICE, 222);
        assertEq(_load(ns.nestedSlot(ALICE, BOB, ALLOWANCE)), 111, unicode"allowance[ALICE][BOB]");
        assertEq(_load(ns.nestedSlot(BOB, ALICE, ALLOWANCE)), 222, unicode"키 순서를 바꾸면 다른 슬롯이다");
    }

    function testFuzz_Nested_MatchesStorage(address owner, address spender, uint256 v) public {
        book.approve(owner, spender, v);
        assertEq(_load(ns.nestedSlot(owner, spender, ALLOWANCE)), v, unicode"실제 스토리지와 같아야 한다");
    }

    function test_NestedById_MatchesStorage() public {
        book.setBalance(7, ALICE, 70);
        book.setBalance(8, ALICE, 80);
        book.setBalance(7, BOB, 71);
        assertEq(_load(ns.nestedSlotById(7, ALICE, BALANCES)), 70, unicode"balances[7][ALICE]");
        assertEq(_load(ns.nestedSlotById(8, ALICE, BALANCES)), 80, unicode"balances[8][ALICE]");
        assertEq(_load(ns.nestedSlotById(7, BOB, BALANCES)), 71, unicode"balances[7][BOB]");
    }

    function test_Nested_BaseSlotChangesLocation() public view {
        assertNotEq(
            ns.nestedSlot(ALICE, BOB, ALLOWANCE),
            ns.nestedSlot(ALICE, BOB, ALLOWANCE + 1),
            unicode"기준 슬롯이 다르면 위치도 다르다"
        );
    }

    // ---------- 구조체 필드 ----------

    function _expectField(uint256 fieldIndex, uint256 wantSlot, uint256 wantByte, uint256 wantSize) internal view {
        (uint256 slotOffset, uint256 byteOffset, uint256 sizeBytes) = ns.positionField(fieldIndex);
        assertEq(slotOffset, wantSlot, unicode"필드의 슬롯 순번");
        assertEq(byteOffset, wantByte, unicode"슬롯 안 바이트 위치");
        assertEq(sizeBytes, wantSize, unicode"필드 크기");
    }

    function test_PositionField_Table() public view {
        _expectField(0, 0, 0, 16); // amount
        _expectField(1, 0, 16, 8); // since
        _expectField(2, 0, 24, 1); // active
        _expectField(3, 1, 0, 20); // owner
        _expectField(4, 2, 0, 32); // debt
    }

    function test_PositionField_RevertsOnBadField() public {
        vm.expectRevert(abi.encodeWithSelector(NestedSlots.BadField.selector, uint256(5)));
        ns.positionField(5);
    }

    function test_MappingStruct_MatchesStorage() public {
        book.setPosition(ALICE, 1000, 1_700_000_000, true, BOB, 42);
        assertEq(_mapField(ALICE, 0), 1000, "amount");
        assertEq(_mapField(ALICE, 1), 1_700_000_000, "since");
        assertEq(_mapField(ALICE, 2), 1, "active");
        assertEq(_mapField(ALICE, 3), uint256(uint160(BOB)), "owner");
        assertEq(_mapField(ALICE, 4), 42, "debt");
    }

    function test_MappingStruct_StartIsMappingSlot() public view {
        (bytes32 slot,,) = ns.mappingStructField(ALICE, POSITIONS, 0);
        assertEq(slot, keccak256(abi.encode(ALICE, POSITIONS)), unicode"구조체는 매핑 값의 슬롯에서 시작한다");
        (bytes32 debtSlot,,) = ns.mappingStructField(ALICE, POSITIONS, 4);
        assertEq(uint256(debtSlot), uint256(slot) + 2, unicode"debt 는 시작 슬롯 + 2");
    }

    function testFuzz_MappingStruct_Debt(address key, uint128 amount, uint256 debt) public {
        book.setPosition(key, amount, 5, false, key, debt);
        assertEq(_mapField(key, 4), debt, "debt");
        assertEq(_mapField(key, 0), amount, "amount");
        assertEq(_mapField(key, 2), 0, "active");
    }

    // ---------- 구조체 배열 ----------

    function test_StructArray_FirstElement() public {
        book.pushPosition(11, 12, true, ALICE, 15);
        assertEq(_listField(0, 0), 11, "amount");
        assertEq(_listField(0, 1), 12, "since");
        assertEq(_listField(0, 2), 1, "active");
        assertEq(_listField(0, 3), uint256(uint160(ALICE)), "owner");
        assertEq(_listField(0, 4), 15, "debt");
    }

    function test_StructArray_LaterElements() public {
        book.pushPosition(11, 12, true, ALICE, 15);
        book.pushPosition(21, 22, false, BOB, 25);
        book.pushPosition(31, 32, true, ALICE, 35);
        assertEq(_listField(1, 0), 21, unicode"둘째 원소 amount");
        assertEq(_listField(1, 3), uint256(uint160(BOB)), unicode"둘째 원소 owner");
        assertEq(_listField(1, 4), 25, unicode"둘째 원소 debt");
        assertEq(_listField(2, 0), 31, unicode"셋째 원소 amount");
        assertEq(_listField(2, 1), 32, unicode"셋째 원소 since");
        assertEq(_listField(2, 4), 35, unicode"셋째 원소 debt");
    }

    // ---------- 매핑 안의 동적 배열 ----------

    function test_MappingArray_LengthSlot() public {
        book.pushHistory(9, 500);
        book.pushHistory(9, 600);
        book.pushHistory(9, 700);
        assertEq(_load(ns.mappingArrayLengthSlot(9, HISTORY)), 3, unicode"매핑 값의 슬롯에는 배열 길이");
        assertEq(_load(ns.mappingArrayLengthSlot(10, HISTORY)), 0, unicode"쓰지 않은 키의 길이는 0");
    }

    function test_MappingArray_ElementSlot_MatchesStorage() public {
        book.pushHistory(9, 500);
        book.pushHistory(9, 600);
        book.pushHistory(9, 700);
        book.pushHistory(10, 900);
        assertEq(_load(ns.mappingArrayElementSlot(9, HISTORY, 0)), 500, "history[9][0]");
        assertEq(_load(ns.mappingArrayElementSlot(9, HISTORY, 1)), 600, "history[9][1]");
        assertEq(_load(ns.mappingArrayElementSlot(9, HISTORY, 2)), 700, "history[9][2]");
        assertEq(_load(ns.mappingArrayElementSlot(10, HISTORY, 0)), 900, "history[10][0]");
    }

    // ---------- 슬롯 값에서 필드 꺼내기 ----------

    function test_Extract_Vectors() public view {
        // 하위부터: 16바이트 값, 8바이트 값, 1바이트 값
        bytes32 word = bytes32((uint256(1) << 192) | (uint256(0xBEEF) << 128) | uint256(0x1234));
        assertEq(ns.extract(word, 0, 16), 0x1234, unicode"하위 16바이트");
        assertEq(ns.extract(word, 16, 8), 0xBEEF, unicode"바이트 16부터 8바이트");
        assertEq(ns.extract(word, 24, 1), 1, unicode"바이트 24 한 바이트");
        assertEq(ns.extract(word, 0, 32), uint256(word), unicode"슬롯 전체");
        assertEq(ns.extract(bytes32(type(uint256).max), 31, 1), 0xFF, unicode"최상위 바이트");
    }

    function test_Extract_RevertsOnBadRange() public {
        vm.expectRevert(abi.encodeWithSelector(NestedSlots.BadRange.selector, uint256(0), uint256(0)));
        ns.extract(bytes32(0), 0, 0);
        vm.expectRevert(abi.encodeWithSelector(NestedSlots.BadRange.selector, uint256(13), uint256(20)));
        ns.extract(bytes32(0), 13, 20);
        vm.expectRevert(abi.encodeWithSelector(NestedSlots.BadRange.selector, uint256(0), uint256(33)));
        ns.extract(bytes32(0), 0, 33);
    }
}
