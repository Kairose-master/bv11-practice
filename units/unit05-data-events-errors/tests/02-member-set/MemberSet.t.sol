// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/MemberSet.sol";

contract MemberSetTest is UnitTest {
    event Added(address indexed who);
    event Removed(address indexed who);

    MemberSet internal m;
    address internal a = who("a");
    address internal b = who("b");
    address internal c = who("c");
    address internal d = who("d");

    function setUp() public {
        m = new MemberSet();
    }

    function _four() internal {
        m.add(a);
        m.add(b);
        m.add(c);
        m.add(d);
    }

    function _consistent() internal view {
        for (uint256 i = 0; i < m.size(); i++) {
            assertEq(m.slotOf(m.list(i)), i + 1, unicode"자리 기록이 맞는다");
        }
    }

    function test_Add_StoresInOrder() public {
        vm.expectEmit(true, false, false, true, address(m));
        emit Added(a);
        m.add(a);
        m.add(b);
        assertEq(m.size(), 2, unicode"두 명");
        assertTrue(m.contains(a), unicode"첫 사람도 있다");
        assertFalse(m.contains(c), unicode"넣지 않은 사람");
        _consistent();
    }

    function test_Add_Rejects() public {
        m.add(a);
        vm.expectRevert(MemberSet.AlreadyMember.selector);
        m.add(a);
        vm.expectRevert(MemberSet.ZeroAddress.selector);
        m.add(address(0));
    }

    function test_Remove_MovesLastIntoHole() public {
        _four();
        vm.expectEmit(true, false, false, true, address(m));
        emit Removed(b);
        m.remove(b);
        assertEq(m.size(), 3, unicode"세 명");
        assertEq(m.list(1), d, unicode"마지막 사람이 옮겨 온다");
        assertFalse(m.contains(b), unicode"빠졌다");
        _consistent();
        m.remove(d);
        assertTrue(m.contains(c), unicode"다른 사람은 그대로");
        assertFalse(m.contains(d), unicode"옮겨진 사람을 빼도 맞는다");
        _consistent();
    }

    function test_Remove_LastAndOnly() public {
        m.add(a);
        m.remove(a);
        assertEq(m.size(), 0, unicode"비었다");
        assertEq(m.slotOf(a), 0, unicode"자리 기록도 지운다");
        m.add(a);
        assertEq(m.size(), 1, unicode"다시 넣을 수 있다");
    }

    function test_Remove_RejectsMissing() public {
        m.add(a);
        vm.expectRevert(MemberSet.NotMember.selector);
        m.remove(b);
    }

    function test_Page_ReadsPieces() public {
        _four();
        address[] memory p = m.page(1, 2);
        assertEq(p.length, 2, unicode"두 명");
        assertEq(p[0], b, unicode"두 번째");
        assertEq(p[1], c, unicode"세 번째");
    }

    function test_Page_StopsAtEnd() public {
        _four();
        assertEq(m.page(3, 10).length, 1, unicode"남은 한 명만");
        assertEq(m.page(4, 10).length, 0, unicode"끝");
        assertEq(m.page(99, 10).length, 0, unicode"끝을 넘음");
        assertEq(m.page(0, type(uint256).max).length, 4, unicode"아주 큰 limit");
        assertEq(m.page(1, type(uint256).max).length, 3, unicode"더해서 넘치지 않는다");
    }

    function testFuzz_StaysConsistent(uint256 seed) public {
        address[4] memory p = [a, b, c, d];
        for (uint256 i = 0; i < 24; i++) {
            seed = uint256(keccak256(abi.encode(seed)));
            address x = p[seed % 4];
            if (m.contains(x)) m.remove(x);
            else m.add(x);
            _consistent();
        }
    }
}
