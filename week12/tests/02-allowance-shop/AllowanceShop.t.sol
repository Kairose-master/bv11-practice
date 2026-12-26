// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {IERC20} from "../src/IERC20.sol";
import {Token} from "../src/Token.sol";
import {Shop} from "../src/Shop.sol";

/// 되돌리지 않고 거짓만 돌려주는 토큰
contract FalseToken is IERC20 {
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    function transfer(address, uint256) external pure returns (bool) {
        return false;
    }

    function approve(address, uint256) external pure returns (bool) {
        return false;
    }

    function transferFrom(address, address, uint256) external pure returns (bool) {
        return false;
    }
}

contract AllowanceShopTest is MiniTest {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event Bought(address indexed buyer, uint256 price);

    address internal constant A = address(uint160(uint256(keccak256("bv11.week12.a"))));
    address internal constant B = address(uint160(uint256(keccak256("bv11.week12.b"))));
    address internal constant S = address(uint160(uint256(keccak256("bv11.week12.s"))));
    address internal constant T = address(uint160(uint256(keccak256("bv11.week12.t"))));

    Token internal token;

    function setUp() public {
        vm.prank(A);
        token = new Token(300);
    }

    function _approve(address spender, uint256 amount) internal {
        vm.prank(A);
        assertTrue(token.approve(spender, amount), unicode"approve 는 참을 돌려준다");
    }

    function test_Transfer_MovesBalance() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(A, B, 80);
        vm.prank(A);
        assertTrue(token.transfer(B, 80), unicode"참을 돌려준다");
        assertEq(token.balanceOf(A), 220, unicode"보낸 쪽");
        assertEq(token.balanceOf(B), 80, unicode"받은 쪽");
        assertEq(token.totalSupply(), 300, unicode"총공급량은 그대로");
    }

    function test_Transfer_ToSelfKeepsBalance() public {
        vm.prank(A);
        token.transfer(A, 100);
        assertEq(token.balanceOf(A), 300, unicode"자기에게 보내도 그대로");
    }

    function test_Transfer_ZeroAmountStillEmits() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(B, A, 0);
        vm.prank(B);
        assertTrue(token.transfer(A, 0), unicode"0 도 정상적인 전송이다");
    }

    function test_Transfer_RevertsWhenShort() public {
        vm.expectRevert(abi.encodeWithSelector(Token.InsufficientBalance.selector, uint256(300), uint256(301)));
        vm.prank(A);
        token.transfer(B, 301);
    }

    function test_Transfer_RejectsZeroAddress() public {
        vm.expectRevert(Token.ZeroAddress.selector);
        vm.prank(A);
        token.transfer(address(0), 1);
    }

    function test_Approve_OnlyChangesAllowance() public {
        vm.expectEmit(true, true, false, true, address(token));
        emit Approval(A, S, 100);
        _approve(S, 100);
        assertEq(token.allowance(A, S), 100, unicode"한도가 적힌다");
        assertEq(token.balanceOf(A), 300, unicode"잔액은 그대로다");
        assertEq(token.balanceOf(S), 0, unicode"승인만으로 받는 것은 없다");
    }

    function test_Approve_ReplacesAndRevokes() public {
        _approve(S, 100);
        _approve(S, 40);
        assertEq(token.allowance(A, S), 40, unicode"더하지 않고 바꾼다");
        _approve(S, 0);
        assertEq(token.allowance(A, S), 0, unicode"0 으로 회수한다");
        vm.expectRevert(abi.encodeWithSelector(Token.InsufficientAllowance.selector, uint256(0), uint256(1)));
        vm.prank(S);
        token.transferFrom(A, B, 1);
    }

    function test_TransferFrom_UsesUpAllowance() public {
        _approve(S, 100);
        _approve(T, 50);
        vm.expectEmit(true, true, false, true, address(token));
        emit Transfer(A, B, 30);
        vm.prank(S);
        assertTrue(token.transferFrom(A, B, 30), unicode"참을 돌려준다");
        assertEq(token.balanceOf(A), 270, unicode"소유자 잔액");
        assertEq(token.balanceOf(B), 30, unicode"받는 쪽 잔액");
        assertEq(token.allowance(A, S), 70, unicode"쓴 만큼 줄어든다");
        vm.prank(S);
        token.transferFrom(A, B, 50);
        assertEq(token.balanceOf(A), 220, unicode"나누어 쓸 수 있다");
        assertEq(token.allowance(A, S), 20, unicode"남은 한도");
        assertEq(token.allowance(A, T), 50, unicode"다른 권한자의 한도는 그대로다");
    }

    function test_TransferFrom_RevertsOverAllowance() public {
        _approve(S, 30);
        vm.expectRevert(abi.encodeWithSelector(Token.InsufficientAllowance.selector, uint256(30), uint256(31)));
        vm.prank(S);
        token.transferFrom(A, B, 31);
    }

    function test_TransferFrom_AllowanceIsNotBalance() public {
        _approve(S, 1_000);
        vm.expectRevert(abi.encodeWithSelector(Token.InsufficientBalance.selector, uint256(300), uint256(301)));
        vm.prank(S);
        token.transferFrom(A, B, 301);
        assertEq(token.allowance(A, S), 1_000, unicode"실패하면 한도도 그대로다");
    }

    function test_TransferFrom_AllowanceHasDirection() public {
        // S 가 A 에게 한도를 주었다고 해서 S 가 A 의 토큰을 옮길 수 있는 것은 아니다.
        vm.prank(S);
        token.approve(A, 100);
        vm.expectRevert(abi.encodeWithSelector(Token.InsufficientAllowance.selector, uint256(0), uint256(10)));
        vm.prank(S);
        token.transferFrom(A, S, 10);
    }

    function test_Buy_TakesExactPriceOnce() public {
        Shop shop = new Shop(token, 120);
        _approve(address(shop), 120);
        vm.expectEmit(true, false, false, true, address(shop));
        emit Bought(A, 120);
        vm.prank(A);
        shop.buy();
        assertTrue(shop.bought(A), unicode"구매가 적힌다");
        assertEq(token.balanceOf(address(shop)), 120, unicode"가게가 값을 받는다");
        assertEq(token.allowance(A, address(shop)), 0, unicode"필요한 만큼만 승인하면 남는 한도가 없다");
        vm.expectRevert(abi.encodeWithSelector(Shop.AlreadyBought.selector, A));
        vm.prank(A);
        shop.buy();
    }

    function test_Buy_FalseReturnIsFailure() public {
        Shop shop = new Shop(new FalseToken(), 120);
        vm.expectRevert(Shop.PaymentFailed.selector);
        vm.prank(A);
        shop.buy();
        assertFalse(shop.bought(A), unicode"값을 못 받았으면 구매도 없다");
    }

    function testFuzz_TransferFrom_ConservesSupply(uint256 allowed, uint256 amount) public {
        allowed = allowed % 400;
        amount = amount % 400;
        _approve(S, allowed);
        vm.prank(S);
        (bool ok,) = address(token).call(abi.encodeCall(token.transferFrom, (A, B, amount)));
        assertTrue(ok == (amount <= allowed && amount <= 300), unicode"한도와 잔액 안에서만 성공한다");
        assertEq(token.balanceOf(A) + token.balanceOf(B), 300, unicode"합은 언제나 총공급량");
    }
}
