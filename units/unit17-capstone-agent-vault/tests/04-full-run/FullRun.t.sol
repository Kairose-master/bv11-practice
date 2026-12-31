// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/AgentDesk.sol";
import "../src/PolicyGuard.sol";
import "../src/CapVault.sol";
import "../src/Launch.sol";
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

contract Venue {
    IERC20 internal t;
    uint256 public backBps = 10_000; // 원금의 몇 % 를 돌려주나

    constructor(IERC20 t_) {
        t = t_;
    }

    function setBack(uint256 bps) external {
        backBps = bps;
    }

    function enter(uint256 n) external {
        t.transferFrom(msg.sender, address(this), n);
    }

    function exit(uint256 p) external returns (uint256) {
        t.transfer(msg.sender, p * backBps / 10_000);
        return type(uint256).max;
    }
}

abstract contract Stage is UnitTest {
    uint256 internal constant KEY = 0xB0B;
    uint256 internal constant T0 = 1_000_000;
    Coin internal t;
    Venue internal venue;
    Launch internal l;
    address internal owner;
    address internal guardian = who("guardian");
    address internal bot = who("bot");
    address internal a = who("a");
    address internal b = who("b");

    function _build() internal {
        vmx.warp(T0);
        owner = vm.addr(KEY);
        t = new Coin();
        venue = new Venue(IERC20(address(t)));
        t.mint(address(venue), 1_000_000);
        l = new Launch(IERC20(address(t)), owner, guardian, 2_000, 6_000);
        vmx.startPrank(owner);
        l.guard().setVenueCap(address(venue), 3_000);
        l.guard().setAgent(bot, T0 + 30 days);
        vmx.stopPrank();
        address[2] memory p = [a, b];
        for (uint256 i = 0; i < 2; i++) {
            t.mint(p[i], 100_000);
            address v = address(l.vault());
            vm.prank(p[i]);
            t.approve(v, type(uint256).max);
        }
    }

    function _mandate(uint256 maxTotal) internal view returns (Mandate memory) {
        return Mandate(bot, address(venue), maxTotal, 100, T0 + 30 days, 1);
    }

    // 정책과 위임장의 규칙은 앞 문제에서 확인했으므로 여기서는 창구의 다이제스트를 쓴다
    function _open(uint256 maxTotal, uint256 n) internal returns (uint256) {
        Mandate memory m = _mandate(maxTotal);
        AgentDesk d = l.desk();
        bytes memory sig = signed(KEY, d.mandateDigest(m));
        vm.prank(bot);
        return d.open(m, sig, n, "plan");
    }

    function _close(address by, uint256 id) internal returns (uint256) {
        AgentDesk d = l.desk();
        vm.prank(by);
        return d.close(id, "done");
    }

    function _deposit(address x, uint256 n) internal {
        CapVault v = l.vault();
        vm.prank(x);
        v.deposit(n);
    }

    function _redeemAll(address x) internal returns (uint256) {
        CapVault v = l.vault();
        uint256 s = v.sharesOf(x);
        vm.prank(x);
        return v.redeem(s);
    }
}

contract FullRunTest is Stage {
    function setUp() public {
        _build();
    }

    function test_Launch_WiresEverything() public {
        assertEq(l.vault().desk(), address(l.desk()), unicode"금고 → 창구");
        assertEq(l.guard().desk(), address(l.desk()), unicode"정책 → 창구");
        assertEq(l.desk().owner(), owner, unicode"창구의 주인");
        assertEq(l.guard().guardian(), guardian, unicode"지킴이");
        assertTrue(l.healthy(), unicode"처음부터 건강하다");
        vm.expectRevert(Launch.BadRoles.selector);
        new Launch(IERC20(address(t)), owner, owner, 0, 0);
        vm.expectRevert(Launch.BadRoles.selector);
        new Launch(IERC20(address(t)), owner, address(0), 0, 0);
    }

    function test_Day_WithProfit() public {
        _deposit(a, 6_000);
        _deposit(b, 4_000);
        _open(5_000, 3_000);
        assertEq(l.openPrincipal(), 3_000, unicode"나가 있는 원금");
        assertTrue(l.healthy(), unicode"운용 중에도 건강하다");
        vmx.warp(T0 + 1 days);
        venue.setBack(10_200);
        assertEq(_close(bot, 1), 3_060, unicode"2% 이익");
        assertEq(l.openPrincipal(), 0, unicode"모두 닫혔다");
        assertEq(_redeemAll(a), 6_035, unicode"6,000 의 몫 (내림)");
        assertEq(_redeemAll(b), 4_024, unicode"4,000 의 몫 (내림)");
        assertTrue(l.healthy(), unicode"끝까지 건강하다");
    }

    function test_Day_WithLoss_OwnerDecides() public {
        _deposit(a, 6_000);
        _deposit(b, 4_000);
        _open(5_000, 3_000);
        venue.setBack(5_000);
        AgentDesk d = l.desk();
        vm.expectRevert(abi.encodeWithSelector(AgentDesk.LossNeedsOwner.selector, uint256(1_500)));
        vm.prank(bot);
        d.close(1, "done");
        assertTrue(l.healthy(), unicode"거절된 마감은 흔적이 없다");
        _close(owner, 1);
        assertEq(l.vault().totalAssets(), 8_500, unicode"손실이 드러난다");
        assertEq(_redeemAll(a), 5_100, unicode"같은 비율");
        assertEq(_redeemAll(b), 3_400, unicode"같은 비율");
    }

    function test_Halt_KeepsExitOpen() public {
        _deposit(a, 10_000);
        _open(6_000, 3_000);
        PolicyGuard g = l.guard();
        vm.prank(guardian);
        g.halt();
        Mandate memory m = _mandate(6_000);
        AgentDesk d = l.desk();
        bytes memory sig = signed(KEY, d.mandateDigest(m));
        vm.expectRevert(PolicyGuard.Halted.selector);
        vm.prank(bot);
        d.open(m, sig, 1, "plan");
        _close(bot, 1);
        assertEq(_redeemAll(a), 10_000, unicode"모두 나갈 수 있다");
    }

    function test_FooledAgent_WorstDay() public {
        _deposit(a, 10_000);
        venue.setBack(9_900); // 허용된 1% 를 매번 잃는 운용처
        for (uint256 i = 0; i < 2; i++) {
            _close(bot, _open(1_000_000, 3_000));
        }
        Mandate memory m = _mandate(1_000_000);
        AgentDesk d = l.desk();
        bytes memory sig = signed(KEY, d.mandateDigest(m));
        vm.expectRevert(abi.encodeWithSelector(PolicyGuard.OverBudget.selector, uint256(0)));
        vm.prank(bot);
        d.open(m, sig, 1, "again");
        assertEq(l.vault().totalAssets(), 9_940, unicode"하루 한도의 1% 만 잃는다");
        assertEq(t.balanceOf(bot), 0, unicode"에이전트가 가져간 것은 없다");
    }

    function test_Reserve_HoldsAcrossParts() public {
        _deposit(a, 3_000);
        Mandate memory m = _mandate(9_000);
        AgentDesk d = l.desk();
        bytes memory sig = signed(KEY, d.mandateDigest(m));
        vm.expectRevert(CapVault.ReserveBroken.selector);
        vm.prank(bot);
        d.open(m, sig, 2_401, "plan");
        assertEq(l.guard().available(), 6_000, unicode"실패하면 한도도 돌아온다");
        _open(9_000, 2_400);
        assertTrue(l.healthy(), unicode"80% 까지");
    }

    function test_Healthy_TellsWhenBroken() public {
        _deposit(a, 5_000);
        assertTrue(l.healthy(), unicode"정상");
        t.mint(address(l.desk()), 1);
        assertFalse(l.healthy(), unicode"창구에 남은 토큰");
        AgentDesk d = l.desk();
        vm.prank(address(d));
        t.transfer(a, 1);
        assertTrue(l.healthy(), unicode"다시 정상");
        CapVault v = l.vault();
        vm.prank(address(d));
        v.pull(100); // 포지션 없이 나간 돈
        vm.prank(address(d));
        t.transfer(a, 100);
        assertFalse(l.healthy(), unicode"장부와 포지션이 다르다");
    }
}

// 무작위 순서로 부르는 손
contract Hands is Stage {
    uint256 public deposited;
    uint256 public withdrawn;
    uint256 public opened;

    constructor() {
        _build();
    }

    function launch() external view returns (Launch) {
        return l;
    }

    function coin() external view returns (Coin) {
        return t;
    }

    function agent() external view returns (address) {
        return bot;
    }

    function deposit(bool first, uint256 n) external {
        n = 1 + n % 5_000;
        _deposit(first ? a : b, n);
        deposited += n;
    }

    function redeem(bool first, uint256 n) external {
        CapVault v = l.vault();
        address x = first ? a : b;
        uint256 s = v.sharesOf(x);
        if (s == 0) return;
        vm.prank(x);
        withdrawn += v.redeem(1 + n % s);
    }

    function open(uint256 n) external {
        _open(1_000_000, 1 + n % 3_000);
        opened++;
    }

    function close(uint256 id, uint256 back) external {
        uint256 n = l.desk().positionCount();
        if (n == 0) return;
        venue.setBack(9_800 + back % 401); // -2% ~ +2%
        _close(back % 2 == 0 ? bot : owner, 1 + id % n);
    }

    function flip(bool stop) external {
        PolicyGuard g = l.guard();
        vm.prank(owner);
        if (stop) g.halt();
        else g.resume();
    }

    function pass(uint256 n) external {
        vmx.warp(block.timestamp + n % 6 hours);
    }
}

contract FullRunInvariantTest is UnitTest {
    Hands internal h;
    address[] internal targets;

    function setUp() public {
        h = new Hands();
        targets.push(address(h));
    }

    // Foundry 가 무작위로 부를 대상
    function targetContracts() public view returns (address[] memory) {
        return targets;
    }

    function invariant_SystemStaysHealthy() public view {
        assertTrue(h.launch().healthy(), unicode"언제나 건강하다");
    }

    function invariant_AgentHoldsNothing() public view {
        assertEq(h.coin().balanceOf(h.agent()), 0, unicode"에이전트는 돈을 갖지 못한다");
    }

    function invariant_BooksMatchTokens() public view {
        CapVault v = h.launch().vault();
        assertEq(h.coin().balanceOf(address(v)), v.idle(), unicode"장부와 잔액이 같다");
        assertTrue(v.totalShares() >= v.sharesOf(who("a")), unicode"지분 합");
        assertEq(v.totalShares(), v.sharesOf(who("a")) + v.sharesOf(who("b")), unicode"지분의 합이 맞다");
    }

    // 무작위 순서가 실제로 일을 하는지 확인하는 고정 순서
    function test_Hands_CanReachEveryStep() public {
        h.deposit(true, 4_999);
        h.open(999);
        h.close(0, 200);
        h.redeem(true, 10);
        h.flip(true);
        h.flip(false);
        h.pass(100);
        assertTrue(h.opened() == 1 && h.withdrawn() > 0, unicode"모든 단계를 지났다");
    }
}
