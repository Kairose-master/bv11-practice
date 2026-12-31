// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/CommitDraw.sol";

contract CommitDrawTest is UnitTest {
    CommitDraw internal d;
    address internal a = who("a");
    address internal b = who("b");
    address internal c = who("c");

    // 커밋 1,000 ~ 1,099, 공개 1,100 ~ 1,199
    function setUp() public {
        vmx.warp(1_000);
        d = new CommitDraw(100, 100);
        vm.deal(a, 10 ether);
        vm.deal(b, 10 ether);
        vm.deal(c, 10 ether);
    }

    function _hash(address x, bytes32 secret) internal view returns (bytes32) {
        return keccak256(abi.encode(x, secret, address(d)));
    }

    function _commit(address x, bytes32 h) internal {
        vm.prank(x);
        d.commit{value: 1 ether}(h);
    }

    function _reveal(address x, bytes32 secret) internal {
        vm.prank(x);
        d.reveal(secret);
    }

    function _three() internal {
        _commit(a, _hash(a, "sa"));
        _commit(b, _hash(b, "sb"));
        _commit(c, _hash(c, "sc"));
        vmx.warp(1_100);
    }

    function test_Commit_Rules() public {
        _commit(a, _hash(a, "sa"));
        assertEq(d.joined(), 1, unicode"한 명");
        bytes32 h = _hash(b, "sb");
        vm.expectRevert(CommitDraw.WrongStake.selector);
        vm.prank(b);
        d.commit{value: 0.5 ether}(h);
        vm.expectRevert(CommitDraw.AlreadyJoined.selector);
        _commit(a, h);
        vm.expectRevert(CommitDraw.WrongReveal.selector);
        _commit(b, 0);
        vmx.warp(1_100);
        vm.expectRevert(CommitDraw.WrongPhase.selector);
        _commit(b, h);
    }

    function test_Reveal_OnlyInWindow() public {
        _commit(a, _hash(a, "sa"));
        vmx.warp(1_099);
        vm.expectRevert(CommitDraw.WrongPhase.selector);
        _reveal(a, "sa");
        vmx.warp(1_200);
        vm.expectRevert(CommitDraw.WrongPhase.selector);
        _reveal(a, "sa");
        vmx.warp(1_199);
        _reveal(a, "sa");
        assertTrue(d.revealed(a), unicode"마지막 순간");
    }

    function test_Reveal_ChecksSecretAndOnce() public {
        _three();
        vm.expectRevert(CommitDraw.WrongReveal.selector);
        _reveal(a, "xx");
        _reveal(a, "sa");
        vm.expectRevert(CommitDraw.NothingToReveal.selector);
        _reveal(a, "sa");
        vm.expectRevert(CommitDraw.NothingToReveal.selector);
        _reveal(who("x"), "sa");
    }

    function test_Copycat_CannotReveal() public {
        bytes32 h = _hash(a, "sa");
        _commit(a, h);
        _commit(b, h); // 남의 해시를 그대로 복사
        vmx.warp(1_100);
        _reveal(a, "sa");
        vm.expectRevert(CommitDraw.WrongReveal.selector);
        _reveal(b, "sa");
    }

    function test_Draw_UsesOnlyRevealed() public {
        _three();
        _reveal(b, "sb");
        _reveal(a, "sa");
        vm.expectRevert(CommitDraw.WrongPhase.selector);
        d.draw();
        vmx.warp(1_200);
        d.draw();
        bytes32 seed = bytes32("sa") ^ bytes32("sb");
        assertEq(d.seed(), seed, unicode"씨앗은 공개된 비밀의 XOR");
        address want = uint256(keccak256(abi.encode(seed))) % 2 == 0 ? b : a;
        assertEq(d.winner(), want, unicode"공개한 순서의 명단에서 뽑는다");
        assertEq(d.claimable(want), 1 ether, unicode"공개하지 않은 사람의 보증금");
        vm.expectRevert(CommitDraw.AlreadyDrawn.selector);
        d.draw();
    }

    function test_Refund_RevealersOnly() public {
        _three();
        _reveal(a, "sa");
        vm.expectRevert(CommitDraw.WrongPhase.selector);
        vm.prank(a);
        d.refund();
        vmx.warp(1_200);
        vm.prank(a);
        d.refund();
        assertEq(a.balance, 10 ether, unicode"공개한 사람은 돌려받는다");
        vm.expectRevert(CommitDraw.NothingToRefund.selector);
        vm.prank(a);
        d.refund();
        vm.expectRevert(CommitDraw.NothingToRefund.selector);
        vm.prank(c);
        d.refund();
    }

    function test_Prize_PaysOnceAndEmptiesContract() public {
        _three();
        _reveal(a, "sa");
        vmx.warp(1_200);
        d.draw();
        vmx.startPrank(a);
        d.claimPrize();
        d.refund();
        vm.expectRevert(CommitDraw.NothingToRefund.selector);
        d.claimPrize();
        vmx.stopPrank();
        assertEq(a.balance, 12 ether, unicode"보증금과 상금 2");
        assertEq(address(d).balance, 0, unicode"남는 돈이 없다");
    }

    function test_Draw_NeedsSomeone() public {
        _three();
        vmx.warp(1_200);
        vm.expectRevert(CommitDraw.NobodyRevealed.selector);
        d.draw();
    }
}
