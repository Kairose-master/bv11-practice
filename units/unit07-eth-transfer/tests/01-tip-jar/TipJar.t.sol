// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/TipJar.sol";

contract Greedy {
    TipJar public jar;
    uint256 public reentered;

    function set(TipJar j) external {
        jar = j;
    }

    receive() external payable {
        try jar.release(address(this)) {
            reentered++;
        } catch {}
    }
}

contract Refuser {
    bool public open;

    function setOpen(bool v) external {
        open = v;
    }

    receive() external payable {
        require(open);
    }
}

contract TipJarTest is UnitTest {
    event Tipped(address indexed from, uint256 amount);

    address internal a = who("a");
    address internal b = who("b");
    TipJar internal jar;

    function _jar(address x, uint256 sx, address y, uint256 sy) internal returns (TipJar) {
        address[] memory p = new address[](2);
        uint256[] memory s = new uint256[](2);
        (p[0], p[1], s[0], s[1]) = (x, y, sx, sy);
        return new TipJar(p, s);
    }

    function setUp() public {
        jar = _jar(a, 60, b, 40);
        vm.deal(address(this), 1_000 ether);
    }

    function _tip(uint256 n) internal {
        (bool ok,) = address(jar).call{value: n}("");
        assertTrue(ok, unicode"팁은 받아야 한다");
    }

    function test_Receive_EmitsTipped() public {
        vm.expectEmit(true, false, false, true, address(jar));
        emit Tipped(address(this), 5);
        _tip(5);
    }

    function test_Fallback_RejectsUnknownCall() public {
        (bool ok, bytes memory err) = address(jar).call{value: 1}(abi.encodeWithSignature("tip()"));
        assertFalse(ok, unicode"모르는 함수");
        assertEq(bytes32(bytes4(err)), bytes32(TipJar.UnknownCall.selector), unicode"까닭을 알려 준다");
    }

    function test_Due_FollowsShares() public {
        _tip(100);
        assertEq(jar.due(a), 60, "60%");
        assertEq(jar.due(b), 40, "40%");
        assertEq(jar.due(who("x")), 0, unicode"몫이 없는 사람");
    }

    function test_Release_ThenMoreTips() public {
        _tip(100);
        jar.release(a);
        assertEq(a.balance, 60, unicode"먼저 60");
        assertEq(jar.due(b), 40, unicode"B 의 몫은 줄지 않는다");
        _tip(50);
        assertEq(jar.due(a), 30, unicode"150 의 60% 에서 받은 60 을 뺀다");
        assertEq(jar.due(b), 60, unicode"150 의 40%");
        jar.release(a);
        jar.release(b);
        assertEq(a.balance, 90, unicode"A 합계");
        assertEq(b.balance, 60, unicode"B 합계");
    }

    function test_Release_NothingTwice() public {
        _tip(100);
        jar.release(a);
        vm.expectRevert(TipJar.NothingDue.selector);
        jar.release(a);
    }

    function test_Release_ReentryGetsNothingMore() public {
        Greedy g = new Greedy();
        jar = _jar(address(g), 50, b, 50);
        g.set(jar);
        _tip(100);
        jar.release(address(g));
        assertEq(address(g).balance, 50, unicode"자기 몫만");
        assertEq(g.reentered(), 0, unicode"다시 부르기는 실패");
        assertEq(jar.due(b), 50, unicode"다른 사람의 몫은 그대로");
    }

    function test_Release_FailedSendKeepsClaim() public {
        Refuser r = new Refuser();
        jar = _jar(address(r), 50, b, 50);
        _tip(100);
        vm.expectRevert(TipJar.SendFailed.selector);
        jar.release(address(r));
        jar.release(b);
        assertEq(b.balance, 50, unicode"한 사람이 거절해도 다른 사람은 받는다");
        r.setOpen(true);
        jar.release(address(r));
        assertEq(address(r).balance, 50, unicode"나중에 다시 받을 수 있다");
    }

    function testFuzz_Release_NeverOverpays(uint96 x, uint96 y) public {
        vm.deal(address(this), uint256(x) + y);
        _tip(x);
        if (jar.due(a) > 0) jar.release(a);
        _tip(y);
        assertTrue(jar.due(a) + jar.due(b) <= address(jar).balance, unicode"줄 돈은 가진 돈 이하");
    }
}
