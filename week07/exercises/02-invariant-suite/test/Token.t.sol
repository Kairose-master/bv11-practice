// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest, Vm} from "./MiniTest.sol";
import {Token} from "../src/Token.sol";

/// forge 가 불변식 테스트에서 무작위로 부르는 대상(핸들러).
/// 토큰을 직접 부르게 두지 않고 이 컨트랙트를 거치게 해서, 누가 토큰을 가질 수 있는지를 행위자 목록으로 묶는다.
contract Handler {
    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    Token public immutable token;
    address public immutable tokenOwner;
    address[] internal _actors;

    constructor(Token token_) {
        token = token_;
        tokenOwner = token_.owner();
        _actors.push(address(0xA11CE));
        _actors.push(address(0xB0B));
        _actors.push(address(0xCA401));
    }

    function actorCount() external view returns (uint256) {
        return _actors.length;
    }

    function actorAt(uint256 i) external view returns (address) {
        return _actors[i];
    }

    /// 무작위 수 하나로 행위자 한 명을 고른다.
    function _actor(uint256 seed) internal view returns (address) {
        return _actors[seed % _actors.length];
    }

    /// 예시: 행위자 한 명에게 발행한다. 금액은 넘침이 나지 않을 범위로 줄인다.
    function mint(uint256 toSeed, uint256 amount) external {
        amount = amount % 1e30;
        vm.prank(tokenOwner);
        token.mint(_actor(toSeed), amount);
    }

    // TODO: burn, transfer, approve, transferFrom 을 부르는 함수를 더한다.
    //       어떤 입력을 걸러 낼지는 신중히 정한다. 걸러 낸 입력은 불변식 테스트가 영영 보지 못한다.
}

contract TokenTest is MiniTest {
    Token internal token;
    Handler internal handler;

    function setUp() public {
        token = new Token();
        handler = new Handler(token);
    }

    /// forge 는 이 함수가 돌려준 주소만 무작위로 부른다.
    function targetContracts() public view returns (address[] memory targets) {
        targets = new address[](1);
        targets[0] = address(handler);
    }

    function test_InitialState() public view {
        assertEq(token.owner(), address(this), "owner");
        assertEq(token.totalSupply(), 0, "initial supply");
    }

    // TODO: 명세 표의 칸마다 단위 테스트나 퍼즈 테스트(인자를 받는 test 함수)를 쓴다.
    // TODO: invariant_ 로 시작하는 함수에 "잔액 합 = 총발행량"을 쓴다.
}
