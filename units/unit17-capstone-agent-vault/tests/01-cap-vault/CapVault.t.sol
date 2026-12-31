// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/CapVault.sol";
import "../src/Interfaces.sol";

contract Coin {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function mint(address to, uint256 n) external {
        balanceOf[to] += n;
    }

    function approve(address s, uint256 n) external returns (bool) {
        allowance[msg.sender][s] = n;
        return true;
    }

    function transfer(address to, uint256 n) external returns (bool) {
        balanceOf[msg.sender] -= n;
        balanceOf[to] += n;
        return true;
    }

    function transferFrom(address f, address to, uint256 n) external returns (bool) {
        allowance[f][msg.sender] -= n;
        balanceOf[f] -= n;
        balanceOf[to] += n;
        return true;
    }
}

contract CapVaultTest is UnitTest {
    Coin internal t;
    CapVault internal v;
    address internal a = who("a");
    address internal b = who("b");
    address internal desk = who("desk");

    function setUp() public {
        t = new Coin();
        v = new CapVault(IERC20(address(t)), 2_000); // 20% 는 금고에
        v.setDesk(desk);
        address[3] memory p = [a, b, desk];
        for (uint256 i = 0; i < 3; i++) {
            t.mint(p[i], 100_000);
            vm.prank(p[i]);
            t.approve(address(v), type(uint256).max);
        }
    }

    function _deposit(address x, uint256 n) internal returns (uint256) {
        vm.prank(x);
        return v.deposit(n);
    }

    function _redeem(address x, uint256 n) internal returns (uint256) {
        vm.prank(x);
        return v.redeem(n);
    }

    function _pull(uint256 n) internal {
        vm.prank(desk);
        v.pull(n);
    }

    function _settle(uint256 p, uint256 r) internal {
        vm.prank(desk);
        v.settle(p, r);
    }

    function test_Deposit_AndRedeem() public {
        assertEq(_deposit(a, 6_000), 6_000, unicode"처음은 같은 수");
        assertEq(_deposit(b, 4_000), 4_000, unicode"값이 그대로면 같은 비율");
        assertEq(v.idle(), 10_000, unicode"금고 안");
        assertEq(_redeem(a, 1_000), 1_000, unicode"맡긴 만큼");
        assertEq(t.balanceOf(a), 95_000, unicode"토큰이 돌아온다");
        assertEq(v.totalShares(), 9_000, unicode"지분이 준다");
        vm.expectRevert(CapVault.NotEnoughShares.selector);
        _redeem(a, 5_001);
    }

    function test_Assets_IncludeDeployed() public {
        _deposit(a, 10_000);
        _pull(5_000);
        assertEq(v.totalAssets(), 10_000, unicode"나가 있어도 자산");
        assertEq(v.idle(), 5_000, unicode"금고 안");
        assertEq(v.deployed(), 5_000, unicode"나간 원금");
        assertEq(_deposit(b, 1_000), 1_000, unicode"지분 값은 그대로");
    }

    function test_Pull_KeepsReserve() public {
        _deposit(a, 10_001);
        vm.expectRevert(CapVault.NotDesk.selector);
        v.pull(1);
        vm.expectRevert(CapVault.ZeroAssets.selector);
        _pull(0);
        vm.expectRevert(CapVault.ReserveBroken.selector);
        _pull(8_001); // 최소 보유분은 2000.2 를 올린 2,001
        _pull(8_000);
        vm.expectRevert(CapVault.ReserveBroken.selector);
        _pull(1); // 나눠서 가져가도 총자산 기준
    }

    function test_Pull_AfterRedeemsBelowReserve() public {
        _deposit(a, 10_000);
        _pull(8_000);
        _redeem(a, 1_000); // 출금은 최소 보유분까지도 쓴다
        assertEq(v.idle(), 1_000, unicode"출금은 된다");
        vm.expectRevert(CapVault.ReserveBroken.selector);
        _pull(1);
    }

    function test_Settle_ProfitRaisesShareValue() public {
        _deposit(a, 10_000);
        _pull(5_000);
        _settle(5_000, 7_000);
        assertEq(v.deployed(), 0, unicode"원금이 모두 정리된다");
        assertEq(v.totalAssets(), 12_000, unicode"이익만큼 는다");
        assertEq(_deposit(b, 12_000), 10_000, unicode"비싸진 지분");
    }

    function test_Settle_LossIsShared() public {
        _deposit(a, 6_000);
        _deposit(b, 4_000);
        _pull(5_000);
        _settle(5_000, 3_000);
        assertEq(v.totalAssets(), 8_000, unicode"손실만큼 준다");
        assertEq(v.deployed(), 0, unicode"정리된 원금은 남지 않는다");
        assertEq(_redeem(a, 6_000), 4_800, unicode"같은 비율로 나눈다");
        assertEq(_redeem(b, 4_000), 3_200, unicode"늦게 나가도 같다");
    }

    function test_Settle_Partial() public {
        _deposit(a, 10_000);
        _pull(5_000);
        _settle(2_000, 0); // 모두 잃을 수도 있다
        assertEq(v.deployed(), 3_000, unicode"나머지는 아직 밖");
        assertEq(v.totalAssets(), 8_000, unicode"2,000 손실");
        vm.expectRevert(CapVault.BadPrincipal.selector);
        _settle(3_001, 3_001);
        vm.expectRevert(CapVault.BadPrincipal.selector);
        _settle(0, 5);
        vm.expectRevert(CapVault.NotDesk.selector);
        v.settle(1, 1);
    }

    function test_Redeem_LimitedByIdle() public {
        _deposit(a, 10_000);
        _pull(5_000);
        vm.expectRevert(CapVault.NotEnoughIdle.selector);
        _redeem(a, 5_001);
        _redeem(a, 5_000);
        assertEq(v.idle(), 0, unicode"남은 돈까지는 찾는다");
        assertEq(v.totalAssets(), 5_000, unicode"밖의 돈은 그대로");
    }

    function test_Donation_DoesNotCount() public {
        _deposit(a, 1);
        t.mint(address(v), 10_000);
        assertEq(v.totalAssets(), 1, unicode"그냥 보낸 토큰은 세지 않는다");
        assertEq(_deposit(b, 5_000), 5_000, unicode"뒷사람의 지분이 줄지 않는다");
    }

    function test_Rounding_FavorsVault() public {
        _deposit(a, 10_000);
        _pull(5_000);
        _settle(5_000, 5_005);
        uint256 s = _deposit(b, 1_001);
        assertEq(s, 1_000, unicode"맡길 때 내림");
        assertTrue(_redeem(b, s) <= 1_001, unicode"맡겼다 바로 찾아 이득이 없다");
        vm.expectRevert(CapVault.ZeroShares.selector);
        _deposit(b, 1); // 1 × 10001 / 10006 = 0
        vm.expectRevert(CapVault.ZeroAssets.selector);
        _redeem(b, 0);
    }

    function testFuzz_NoFreeMoney(uint96 x, uint96 y, uint16 gain, bool loss) public {
        uint256 da = 1_000 + uint256(x) % 50_000;
        uint256 db = 1_000 + uint256(y) % 50_000;
        _deposit(a, da);
        _pull(da / 2);
        uint256 g = uint256(gain) % (da / 2);
        _settle(da / 2, loss ? da / 2 - g : da / 2 + g);
        uint256 s = _deposit(b, db);
        assertTrue(_redeem(b, s) <= db, unicode"들어왔다 나가며 벌지 못한다");
        assertEq(t.balanceOf(address(v)), v.idle(), unicode"장부와 잔액이 같다");
    }
}
