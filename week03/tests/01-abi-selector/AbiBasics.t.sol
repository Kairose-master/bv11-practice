// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {AbiBasics} from "../src/AbiBasics.sol";

/// 컴파일러가 계산한 선택자(.selector)를 기준값으로 쓰려고 선언만 한다.
interface IToken {
    function transfer(address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address owner) external view returns (uint256);
}

/// 책 장 1 의 예: 매개변수 이름과 반환 타입만 다른 두 선언
interface IF1 {
    function F(uint256 amount, string calldata memo) external returns (bool);
}

interface IF2 {
    function F(uint256 value, string calldata text) external returns (uint256);
}

contract AbiBasicsTest is MiniTest {
    AbiBasics internal abiB;

    address internal constant BOB = address(0xB0B);

    function setUp() public {
        abiB = new AbiBasics();
    }

    /// 책 장 1 의 가상 사례: F(uint256,string,string) 에 7, "ab", "c"
    function _bookCall() internal pure returns (bytes memory) {
        string memory a = "ab";
        string memory b = "c";
        return abi.encodeWithSignature("F(uint256,string,string)", uint256(7), a, b);
    }

    function _call(uint256 x, string memory a, string memory b) internal pure returns (bytes memory) {
        return abi.encodeWithSignature("F(uint256,string,string)", x, a, b);
    }

    function assertEq4(bytes4 a, bytes4 b, string memory why) internal pure {
        require(a == b, why);
    }

    function assertNotEq4(bytes4 a, bytes4 b, string memory why) internal pure {
        require(a != b, why);
    }

    // ---------- selectorOf ----------

    function test_Selector_KnownVectors() public view {
        assertEq4(abiB.selectorOf("transfer(address,uint256)"), bytes4(0xa9059cbb), unicode"transfer 선택자는 0xa9059cbb");
        assertEq4(abiB.selectorOf("transfer(address,uint256)"), IToken.transfer.selector, unicode"컴파일러가 계산한 값과 같다");
        assertEq4(abiB.selectorOf("approve(address,uint256)"), IToken.approve.selector, unicode"approve 선택자");
        assertEq4(abiB.selectorOf("balanceOf(address)"), IToken.balanceOf.selector, unicode"balanceOf 선택자");
    }

    function test_Selector_IsFirst4BytesOfKeccak() public view {
        string memory sig = "F(uint256,string,uint256)";
        assertEq4(abiB.selectorOf(sig), bytes4(keccak256(bytes(sig))), unicode"선택자 = keccak256(서명) 의 앞 4바이트");
    }

    function test_Selector_IgnoresParamNamesAndReturns() public view {
        bytes4 s = abiB.selectorOf("F(uint256,string)");
        assertEq4(s, IF1.F.selector, unicode"매개변수 이름은 서명에 들어가지 않는다");
        assertEq4(s, IF2.F.selector, unicode"반환 타입도 서명에 들어가지 않는다");
    }

    function test_Selector_SpellingMatters() public view {
        // 정규화된 서명이 아니면 다른 선택자가 나온다. 호출하는 쪽이 정규형을 넘겨야 한다.
        assertNotEq4(abiB.selectorOf("transfer(address,uint)"), IToken.transfer.selector, unicode"uint 는 uint256 으로 써야 한다");
        assertNotEq4(abiB.selectorOf("transfer(address, uint256)"), IToken.transfer.selector, unicode"공백도 서명의 일부가 된다");
    }

    // ---------- encodeTransfer ----------

    function test_EncodeTransfer_MatchesEncodeCall() public view {
        bytes memory got = abiB.encodeTransfer(BOB, 1_000);
        bytes memory want = abi.encodeCall(IToken.transfer, (BOB, 1_000));
        assertEq(got.length, 68, unicode"선택자 4 + 주소 32 + 금액 32 = 68바이트");
        assertEq(keccak256(got), keccak256(want), unicode"abi.encodeCall(IToken.transfer, ...) 과 같아야 한다");
    }

    function test_EncodeTransfer_Layout() public view {
        bytes memory got = abiB.encodeTransfer(BOB, 7);
        bytes memory want = abi.encodePacked(bytes4(0xa9059cbb), bytes32(uint256(uint160(BOB))), bytes32(uint256(7)));
        assertEq(keccak256(got), keccak256(want), unicode"주소는 왼쪽을 0 으로 채운 32바이트, 금액도 32바이트");
    }

    // ---------- selectorFromCalldata ----------

    function test_SelectorFromCalldata_ReadsFirst4Bytes() public view {
        bytes memory data = abi.encodeCall(IToken.approve, (BOB, 5));
        assertEq4(abiB.selectorFromCalldata(data), IToken.approve.selector, unicode"호출 자료의 앞 4바이트가 선택자");
        assertEq4(abiB.selectorFromCalldata(hex"a9059cbb"), bytes4(0xa9059cbb), unicode"정확히 4바이트여도 된다");
    }

    function test_SelectorFromCalldata_RevertsWhenShort() public {
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.ShortCalldata.selector, 3));
        abiB.selectorFromCalldata(hex"a9059c");
    }

    function test_SelectorFromCalldata_RevertsWhenEmpty() public {
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.ShortCalldata.selector, 0));
        abiB.selectorFromCalldata("");
    }

    // ---------- wordAt: 머리부와 꼬리부 ----------

    function test_WordAt_BookExample() public view {
        bytes memory data = _bookCall();
        assertEq(data.length, 4 + 224, unicode"인자 영역은 224바이트 (책의 표)");
        assertEq(abiB.wordAt(data, 0), 7, unicode"0~31: 정수 7");
        assertEq(abiB.wordAt(data, 1), 96, unicode"32~63: 첫 문자열 오프셋 96");
        assertEq(abiB.wordAt(data, 2), 160, unicode"64~95: 둘째 문자열 오프셋 160");
        assertEq(abiB.wordAt(data, 3), 2, unicode"96~127: 첫 문자열 길이 2");
        assertEq(abiB.wordAt(data, 4), uint256(bytes32("ab")), unicode"128~159: \"ab\" 와 패딩");
        assertEq(abiB.wordAt(data, 5), 1, unicode"160~191: 둘째 문자열 길이 1");
    }

    function test_WordAt_StaticArgs() public view {
        bytes memory data = abi.encodeCall(IToken.transfer, (BOB, 1_000));
        assertEq(abiB.wordAt(data, 0), uint256(uint160(BOB)), unicode"정적 인자는 머리부에 값 그대로");
        assertEq(abiB.wordAt(data, 1), 1_000, unicode"둘째 인자");
    }

    function test_WordAt_RevertsBeyondArgs() public {
        bytes memory data = _bookCall();
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.WordOutOfBounds.selector, 7, 224));
        abiB.wordAt(data, 7);
    }

    function test_WordAt_RevertsOnShortCalldata() public {
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.ShortCalldata.selector, 2));
        abiB.wordAt(hex"a905", 0);
    }

    // ---------- stringArgAt ----------

    function test_StringArgAt_BookExample() public view {
        bytes memory data = _bookCall();
        assertEq(abiB.stringArgAt(data, 1), "ab", unicode"첫 문자열");
        assertEq(abiB.stringArgAt(data, 2), "c", unicode"둘째 문자열");
    }

    function test_StringArgAt_LongFirstStringMovesOnlySecondOffset() public view {
        string memory longA = "0123456789012345678901234567890123456789"; // 40바이트: 꼬리부 32 + 64
        bytes memory data = _call(7, longA, "c");
        assertEq(abiB.wordAt(data, 0), 7, unicode"정수 7 의 자리는 그대로");
        assertEq(abiB.wordAt(data, 1), 96, unicode"첫 오프셋은 그대로 96");
        assertEq(abiB.wordAt(data, 2), 192, unicode"둘째 오프셋은 96 + 32 + 64 = 192 로 밀린다");
        assertEq(abiB.stringArgAt(data, 1), longA, unicode"긴 문자열도 그대로 꺼낸다");
        assertEq(abiB.stringArgAt(data, 2), "c", unicode"둘째 문자열");
    }

    function test_StringArgAt_PaddingRoomKeepsOffset() public view {
        string memory a32 = "0123456789abcdef0123456789abcdef"; // 32바이트: 패딩 칸 안에 들어간다
        bytes memory data = _call(7, a32, "c");
        assertEq(abiB.wordAt(data, 2), 160, unicode"꼬리부 길이가 같으면 뒤 오프셋도 같다");
        assertEq(abiB.stringArgAt(data, 1), a32, unicode"32바이트 문자열");
    }

    function test_StringArgAt_EmptyString() public view {
        bytes memory data = _call(7, "", "c");
        assertEq(abiB.wordAt(data, 2), 128, unicode"빈 문자열의 꼬리부는 길이 칸 32바이트뿐");
        assertEq(abiB.stringArgAt(data, 1), "", unicode"빈 문자열");
        assertEq(abiB.stringArgAt(data, 2), "c", unicode"둘째 문자열");
    }

    function test_StringArgAt_RevertsOnBadOffset() public {
        bytes memory data = abi.encodePacked(bytes4(0x12345678), abi.encode(uint256(7), uint256(1000)));
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.StringOutOfBounds.selector, 1000, 64));
        abiB.stringArgAt(data, 1);
    }

    function test_StringArgAt_RevertsOnHugeLength() public {
        // 오프셋 32 에 길이 칸이 있고, 길이가 최댓값이다. 오프셋 + 32 + 길이를 먼저 더하면 넘친다.
        bytes memory data = abi.encodePacked(bytes4(0x12345678), abi.encode(uint256(32), type(uint256).max));
        vm.expectRevert(abi.encodeWithSelector(AbiBasics.StringOutOfBounds.selector, 32, 64));
        abiB.stringArgAt(data, 0);
    }

    function testFuzz_StringArgAt_RoundTrip(uint256 x, string calldata a, string calldata b) public view {
        bytes memory data = _call(x, a, b);
        assertEq(abiB.wordAt(data, 0), x, unicode"정수 인자");
        assertEq(abiB.wordAt(data, 1), 96, unicode"첫 오프셋은 언제나 96");
        assertEq(abiB.stringArgAt(data, 1), a, unicode"첫 문자열 왕복");
        assertEq(abiB.stringArgAt(data, 2), b, unicode"둘째 문자열 왕복");
    }

    // ---------- packedId / safeId ----------

    function test_PackedId_LosesBoundary() public view {
        assertEq(abiB.packedId("ab", "c"), abiB.packedId("a", "bc"), unicode"압축 부호화는 경계를 지워 같은 바이트열 \"abc\" 가 된다");
        assertEq(abiB.packedId("ab", "c"), keccak256("abc"), unicode"해시 입력은 \"abc\" 세 바이트");
    }

    function test_SafeId_KeepsBoundary() public view {
        assertNotEq(abiB.safeId("ab", "c"), abiB.safeId("a", "bc"), unicode"표준 부호화는 길이를 남겨 두 조합을 구별한다");
        assertEq(abiB.safeId("ab", "c"), keccak256(abi.encode("ab", "c")), unicode"safeId = keccak256(abi.encode(a, b))");
    }
}
