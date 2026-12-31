// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/AgentDesk.sol";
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

// 가짜 금고: 부른 값만 적는다
contract FakeVault {
    IERC20 public token;
    uint256 public pulled;
    uint256 public settledPrincipal;
    uint256 public settledReturned;

    constructor(IERC20 t) {
        token = t;
    }

    function pull(uint256 n) external {
        pulled += n;
        token.transfer(msg.sender, n);
    }

    function settle(uint256 p, uint256 r) external {
        settledPrincipal += p;
        settledReturned += r;
        token.transferFrom(msg.sender, address(this), r);
    }
}

// 가짜 정책: 막으라고 하면 막는다
contract FakeGuard {
    error Blocked();

    bool public blocked;
    uint256 public total;
    address public lastAgent;
    address public lastVenue;

    function setBlocked(bool b) external {
        blocked = b;
    }

    function consume(address agent, address venue, uint256 n) external {
        if (blocked) revert Blocked();
        total += n;
        lastAgent = agent;
        lastVenue = venue;
    }
}

contract FakeVenue {
    IERC20 internal t;
    uint256 public skim; // 덜 가져가는 양
    int256 public pnl; // 돌려줄 때 더하거나 빼는 양
    uint256 public lie; // 돌려줬다고 말하는 양

    constructor(IERC20 t_) {
        t = t_;
    }

    function set(uint256 s, int256 p, uint256 l) external {
        skim = s;
        pnl = p;
        lie = l;
    }

    function enter(uint256 n) external {
        t.transferFrom(msg.sender, address(this), n - skim);
    }

    function exit(uint256 p) external returns (uint256) {
        t.transfer(msg.sender, uint256(int256(p) + pnl));
        return lie;
    }
}

contract AgentDeskTest is UnitTest {
    Coin internal t;
    FakeVault internal v;
    FakeGuard internal g;
    FakeVenue internal venue;
    AgentDesk internal d;
    uint256 internal constant KEY = 0xB0B;
    address internal owner;
    address internal bot = who("bot");

    function setUp() public {
        vmx.warp(1_000);
        owner = vm.addr(KEY);
        t = new Coin();
        v = new FakeVault(IERC20(address(t)));
        g = new FakeGuard();
        venue = new FakeVenue(IERC20(address(t)));
        d = new AgentDesk(owner, ICapVault(address(v)), IPolicyGuard(address(g)));
        t.mint(address(v), 100_000);
        t.mint(address(venue), 100_000);
    }

    function _m(uint256 salt) internal view returns (Mandate memory) {
        return Mandate(bot, address(venue), 5_000, 100, 9_000, salt);
    }

    // 채점용으로 따로 계산한 다이제스트
    function _digest(Mandate memory m) internal view returns (bytes32) {
        bytes32 dom = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("BV Agent Desk"),
                keccak256("1"),
                block.chainid,
                address(d)
            )
        );
        bytes32 h = keccak256(
            "Mandate(address agent,address venue,uint256 maxTotal,uint256 maxLossBps,uint256 deadline,uint256 salt)"
        );
        return keccak256(abi.encodePacked(hex"1901", dom, keccak256(abi.encode(h, m))));
    }

    function _open(Mandate memory m, uint256 n) internal returns (uint256) {
        bytes memory sig = signed(KEY, _digest(m));
        vm.prank(bot);
        return d.open(m, sig, n, "why");
    }

    function _openFails(Mandate memory m, uint256 n, bytes4 err) internal {
        bytes memory sig = signed(KEY, _digest(m));
        vm.expectRevert(err);
        vm.prank(bot);
        d.open(m, sig, n, "why");
    }

    function _close(address by, uint256 id) internal returns (uint256) {
        vm.prank(by);
        return d.close(id, "done");
    }

    function test_Digest_MatchesStandard() public {
        assertEq(d.mandateDigest(_m(7)), _digest(_m(7)), "EIP-712");
        vm.chainId(999);
        assertEq(d.mandateDigest(_m(7)), _digest(_m(7)), unicode"체인을 따라간다");
    }

    function test_Open_MovesThroughEveryPart() public {
        assertEq(_open(_m(1), 3_000), 1, unicode"첫 번호");
        assertEq(v.pulled(), 3_000, unicode"금고에서 나왔다");
        assertEq(g.total(), 3_000, unicode"정책에 물었다");
        assertEq(g.lastAgent(), bot, unicode"누가");
        assertEq(g.lastVenue(), address(venue), unicode"어디에");
        assertEq(t.balanceOf(address(venue)), 103_000, unicode"운용처로 갔다");
        assertEq(t.balanceOf(address(d)), 0, unicode"창구에 남지 않는다");
        assertEq(t.allowance(address(d), address(venue)), 0, unicode"허용이 남지 않는다");
        (address a, address where, uint256 p, uint256 loss, bool isOpen) = d.positions(1);
        assertTrue(a == bot && where == address(venue) && p == 3_000 && loss == 100 && isOpen, unicode"포지션");
    }

    function test_Mandate_TotalIsCumulative() public {
        _open(_m(1), 3_000);
        _openFails(_m(1), 2_001, AgentDesk.OverMandate.selector);
        _close(bot, 1);
        _openFails(_m(1), 2_001, AgentDesk.OverMandate.selector); // 닫아도 돌아오지 않는다
        _open(_m(1), 2_000);
        _open(_m(2), 5_000); // 다른 위임장은 따로 센다
        assertEq(d.usedOf(_digest(_m(1))), 5_000, unicode"모두 합친 양");
    }

    function test_Open_ChecksMandate() public {
        Mandate memory m = _m(1);
        bytes memory sig = signed(KEY, _digest(m));
        vm.expectRevert(AgentDesk.WrongAgent.selector);
        d.open(m, sig, 1, "why");
        m.maxTotal = 1_000_000;
        vm.expectRevert(AgentDesk.BadSignature.selector);
        vm.prank(bot);
        d.open(m, sig, 1, "why");
        sig = signed(0xBAD, _digest(m));
        vm.expectRevert(AgentDesk.BadSignature.selector);
        vm.prank(bot);
        d.open(m, sig, 1, "why");
        vmx.warp(9_001);
        _openFails(_m(1), 1, AgentDesk.MandateExpired.selector);
        vmx.warp(9_000);
        _open(_m(1), 1);
    }

    function test_Revoke_StopsOpenNotClose() public {
        _open(_m(1), 1_000);
        bytes32 h = _digest(_m(1));
        vm.expectRevert(AgentDesk.NotOwner.selector);
        vm.prank(bot);
        d.revoke(h);
        vm.prank(owner);
        d.revoke(h);
        _openFails(_m(1), 1, AgentDesk.MandateRevoked.selector);
        assertEq(_close(bot, 1), 1_000, unicode"닫는 길은 열려 있다");
    }

    function test_Guard_BlocksOpenNotClose() public {
        _open(_m(1), 1_000);
        g.setBlocked(true);
        _openFails(_m(1), 1, FakeGuard.Blocked.selector);
        assertEq(d.usedOf(_digest(_m(1))), 1_000, unicode"실패한 시도는 세지 않는다");
        _close(bot, 1);
        assertEq(v.settledPrincipal(), 1_000, unicode"멈춘 동안에도 정리된다");
    }

    function test_Close_MeasuresBalance() public {
        _open(_m(1), 1_000);
        venue.set(0, 50, 9_999); // 1,050 을 주고 9,999 라고 말한다
        assertEq(_close(bot, 1), 1_050, unicode"실제로 늘어난 만큼");
        assertEq(v.settledPrincipal(), 1_000, unicode"원금");
        assertEq(v.settledReturned(), 1_050, unicode"돌아온 양");
        assertEq(t.balanceOf(address(d)), 0, unicode"창구에 남지 않는다");
        vm.expectRevert(AgentDesk.NotOpen.selector);
        _close(bot, 1);
        vm.expectRevert(AgentDesk.NotOpen.selector);
        _close(bot, 2);
    }

    function test_Close_StrayTokensDoNotHideLoss() public {
        _open(_m(1), 1_000);
        t.mint(address(d), 500);
        venue.set(0, -11, 1_000);
        vm.expectRevert(abi.encodeWithSelector(AgentDesk.LossNeedsOwner.selector, uint256(989)));
        _close(bot, 1);
    }

    function test_Close_LossLimit() public {
        _open(_m(1), 1_050); // 1% 까지: 1039.5 를 올린 1,040 이상
        venue.set(0, -11, 0);
        vm.expectRevert(abi.encodeWithSelector(AgentDesk.LossNeedsOwner.selector, uint256(1_039)));
        _close(bot, 1);
        assertEq(_close(owner, 1), 1_039, unicode"주인은 받아들일 수 있다");
        venue.set(0, 0, 0);
        _open(_m(1), 1_050);
        venue.set(0, -10, 0);
        assertEq(_close(bot, 2), 1_040, unicode"허용 범위 안");
    }

    function test_Close_OnlyAgentOrOwner() public {
        _open(_m(1), 1_000);
        vm.expectRevert(AgentDesk.WrongAgent.selector);
        _close(who("x"), 1);
    }

    function test_Open_VenueMustTakeAll() public {
        venue.set(1, 0, 0);
        _openFails(_m(1), 1_000, AgentDesk.VenueMismatch.selector);
    }

    function test_Journal_ChainsOpenAndClose() public {
        _open(_m(1), 1_000);
        bytes32 h =
            keccak256(abi.encode(bytes32(0), bytes32("open"), uint256(1), uint256(1_000), bytes32("why"), uint256(1_000)));
        assertEq(d.head(), h, unicode"여는 기록");
        vmx.warp(2_000);
        venue.set(0, 5, 0);
        _close(bot, 1);
        h = keccak256(abi.encode(h, bytes32("close"), uint256(1), uint256(1_005), bytes32("done"), uint256(2_000)));
        assertEq(d.head(), h, unicode"닫는 기록은 돌아온 양");
    }
}
