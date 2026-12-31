// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/IntentExecutor.sol";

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

// take: 가져갈 양, give: 줄 양, claim: 줬다고 말하는 양
contract Venue {
    uint256 public take;
    uint256 public give;
    uint256 public claim;

    function set(uint256 t, uint256 g, uint256 c) external {
        take = t;
        give = g;
        claim = c;
    }

    function swap(address a, address b, uint256) external returns (uint256) {
        IERC20(a).transferFrom(msg.sender, address(this), take);
        IERC20(b).transfer(msg.sender, give);
        return claim;
    }
}

contract IntentExecutorTest is UnitTest {
    IntentExecutor internal x;
    Coin internal usd;
    Coin internal eth;
    Venue internal v;
    uint256 internal constant KEY = 0xA11CE;
    address internal owner;
    address internal bot = who("bot");

    function setUp() public {
        vmx.warp(1_000);
        x = new IntentExecutor();
        usd = new Coin();
        eth = new Coin();
        v = new Venue();
        v.set(100, 95, 95);
        owner = vm.addr(KEY);
        usd.mint(owner, 1_000);
        eth.mint(address(v), 1_000);
        vm.prank(owner);
        usd.approve(address(x), 1_000);
    }

    function _it(uint256 nonce) internal view returns (SwapIntent memory) {
        return SwapIntent(owner, bot, address(usd), address(eth), 100, 90, nonce, 2_000);
    }

    // 채점용으로 따로 계산한 다이제스트
    function _digest(SwapIntent memory i, uint256 chain, address where) internal pure returns (bytes32) {
        bytes32 d = keccak256(
            abi.encode(
                keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
                keccak256("BV Intent"),
                keccak256("1"),
                chain,
                where
            )
        );
        bytes32 t = keccak256(
            "SwapIntent(address owner,address agent,address tokenIn,address tokenOut,uint256 amountIn,uint256 minOut,uint256 nonce,uint256 deadline)"
        );
        return keccak256(abi.encodePacked(hex"1901", d, keccak256(abi.encode(t, i))));
    }

    function _sign(SwapIntent memory i) internal view returns (bytes memory) {
        return signed(KEY, _digest(i, block.chainid, address(x)));
    }

    function _run(SwapIntent memory i, bytes memory sig) internal returns (uint256) {
        vm.prank(bot);
        return x.execute(i, sig, IVenue(address(v)));
    }

    function test_Digest_MatchesStandard() public {
        SwapIntent memory i = _it(3);
        assertEq(x.digestOf(i), _digest(i, block.chainid, address(x)), "EIP-712");
        vm.chainId(999);
        assertEq(x.digestOf(i), _digest(i, 999, address(x)), unicode"체인이 바뀌면 달라진다");
    }

    function test_Execute_DeliversToOwner() public {
        SwapIntent memory i = _it(1);
        assertEq(_run(i, _sign(i)), 95, unicode"받은 양");
        assertEq(eth.balanceOf(owner), 95, unicode"주인이 받는다");
        assertEq(usd.balanceOf(owner), 900, unicode"주인이 냈다");
        assertEq(usd.allowance(address(x), address(v)), 0, unicode"허용이 남지 않는다");
        assertTrue(x.isUsed(owner, 1), unicode"쓴 번호");
    }

    function test_Execute_MeasuresInsteadOfTrusting() public {
        SwapIntent memory i = _it(1);
        v.set(100, 89, 95); // 95 를 줬다고 말하고 89 만 준다
        bytes memory sig = _sign(i);
        vm.expectRevert(abi.encodeWithSelector(IntentExecutor.TooLittleOut.selector, uint256(89)));
        _run(i, sig);
        v.set(100, 90, 0); // 낮게 말해도 실제로 받은 양을 본다
        assertEq(_run(i, sig), 90, unicode"딱 바닥");
    }

    function test_Execute_IgnoresStrayTokens() public {
        eth.mint(address(x), 50);
        usd.mint(address(x), 7);
        SwapIntent memory i = _it(1);
        v.set(100, 45, 45);
        bytes memory sig = _sign(i);
        vm.expectRevert(abi.encodeWithSelector(IntentExecutor.TooLittleOut.selector, uint256(45)));
        _run(i, sig);
        v.set(100, 95, 95);
        assertEq(_run(i, sig), 95, unicode"늘어난 만큼만");
        assertEq(eth.balanceOf(address(x)), 50, unicode"남의 토큰은 그대로");
        assertEq(usd.balanceOf(address(x)), 7, unicode"남의 토큰은 그대로");
    }

    function test_Execute_ReturnsLeftoverAndClearsAllowance() public {
        SwapIntent memory i = _it(1);
        v.set(60, 95, 95);
        _run(i, _sign(i));
        assertEq(usd.balanceOf(owner), 940, unicode"남은 40 을 돌려받는다");
        assertEq(usd.allowance(address(x), address(v)), 0, unicode"덜 쓴 허용도 지운다");
    }

    function test_Nonce_OnceAndUnordered() public {
        SwapIntent memory i = _it(300);
        bytes memory sig = _sign(i);
        _run(i, sig);
        vm.expectRevert(IntentExecutor.NonceUsed.selector);
        _run(i, sig);
        i = _it(299);
        _run(i, _sign(i));
        assertFalse(x.isUsed(owner, 44), unicode"300 - 256 은 다른 번호다");
        assertFalse(x.isUsed(bot, 300), unicode"사람마다 따로");
    }

    function test_Cancel_OnlyOwn() public {
        SwapIntent memory i = _it(5);
        bytes memory sig = _sign(i);
        vm.prank(bot);
        x.cancel(5);
        assertFalse(x.isUsed(owner, 5), unicode"남의 번호는 그대로");
        vm.prank(owner);
        x.cancel(5);
        vm.prank(owner);
        x.cancel(5);
        vm.expectRevert(IntentExecutor.NonceUsed.selector);
        _run(i, sig);
    }

    function test_Execute_AgentAndDeadline() public {
        SwapIntent memory i = _it(1);
        bytes memory sig = _sign(i);
        vm.expectRevert(IntentExecutor.WrongAgent.selector);
        x.execute(i, sig, IVenue(address(v)));
        vmx.warp(2_001);
        vm.expectRevert(IntentExecutor.IntentExpired.selector);
        _run(i, sig);
        vmx.warp(2_000);
        _run(i, sig);
    }

    function test_Signature_BindsEveryField() public {
        SwapIntent memory i = _it(1);
        bytes memory sig = _sign(i);
        i.minOut = 1;
        vm.expectRevert(IntentExecutor.BadSignature.selector);
        _run(i, sig);
        i = _it(1);
        i.amountIn = 1_000;
        vm.expectRevert(IntentExecutor.BadSignature.selector);
        _run(i, sig);
        i = _it(2);
        vm.expectRevert(IntentExecutor.BadSignature.selector);
        _run(i, sig);
        i = _it(1);
        sig = signed(KEY, _digest(i, block.chainid, address(0xBEEF)));
        vm.expectRevert(IntentExecutor.BadSignature.selector);
        _run(i, sig);
    }

    function test_Signature_ZeroOwner() public {
        SwapIntent memory i = _it(1);
        i.owner = address(0);
        vm.expectRevert(IntentExecutor.BadSignature.selector);
        _run(i, new bytes(65));
    }

    function test_SameToken() public {
        SwapIntent memory i = _it(1);
        i.tokenOut = address(usd);
        bytes memory sig = _sign(i);
        vm.expectRevert(IntentExecutor.SameToken.selector);
        _run(i, sig);
    }
}
