// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {HashLedger} from "../src/HashLedger.sol";

contract HashLedgerTest is MiniTest {
    event BlockAppended(uint256 indexed index, bytes32 indexed hash, bytes32 prevHash);

    HashLedger internal ledger;

    function setUp() public {
        ledger = new HashLedger();
    }

    function _spec(bytes32 prevHash, string memory data) internal pure returns (bytes32) {
        return keccak256(abi.encode(prevHash, data));
    }

    function _appendThree() internal returns (bytes32 h0, bytes32 h1, bytes32 h2) {
        h0 = ledger.append("genesis");
        h1 = ledger.append("A -> B 10");
        h2 = ledger.append("B -> C 3");
    }

    // ---------- computeHash ----------

    function test_ComputeHash_MatchesSpec() public view {
        string memory data = "meeting at 3";
        assertEq(
            ledger.computeHash(bytes32(0), data),
            _spec(bytes32(0), data),
            unicode"computeHash 가 keccak256(abi.encode(prevHash, data)) 와 다르다"
        );
        bytes32 prev = keccak256("prev");
        assertEq(ledger.computeHash(prev, data), _spec(prev, data), unicode"prevHash 가 0 이 아닐 때도 공식과 같아야 한다");
    }

    function test_ComputeHash_OneCharChangesHash() public view {
        bytes32 a = ledger.computeHash(bytes32(0), "meeting at 3");
        bytes32 b = ledger.computeHash(bytes32(0), "meeting at 4");
        assertNotEq(a, b, unicode"data 가 한 글자 달라지면 hash 도 달라야 한다");
        bytes32 c = ledger.computeHash(bytes32(uint256(1)), "meeting at 3");
        assertNotEq(a, c, unicode"prevHash 가 달라지면 hash 도 달라야 한다");
    }

    // ---------- append / head / getBlock ----------

    function test_Head_EmptyLedgerIsZero() public view {
        assertEq(ledger.head(), bytes32(0), unicode"빈 장부의 head 는 bytes32(0)");
    }

    function test_Append_FirstBlockLinksToZero() public {
        bytes32 h = ledger.append("genesis");
        (bytes32 prevHash, string memory data, bytes32 hash) = ledger.getBlock(0);
        assertEq(prevHash, bytes32(0), unicode"첫 블록의 prevHash 는 bytes32(0)");
        assertEq(data, "genesis", unicode"data 가 그대로 저장되어야 한다");
        assertEq(hash, _spec(bytes32(0), "genesis"), unicode"첫 블록의 hash 공식");
        assertEq(h, hash, unicode"append 의 반환값은 새 블록의 hash");
        assertEq(ledger.head(), h, unicode"head 는 마지막 블록의 hash");
        assertEq(ledger.length(), 1, unicode"블록 개수");
    }

    function test_Append_LinksToPrevious() public {
        (bytes32 h0, bytes32 h1, bytes32 h2) = _appendThree();
        (bytes32 p1,,) = ledger.getBlock(1);
        (bytes32 p2,,) = ledger.getBlock(2);
        assertEq(p1, h0, unicode"블록 1 의 prevHash 는 블록 0 의 hash");
        assertEq(p2, h1, unicode"블록 2 의 prevHash 는 블록 1 의 hash");
        assertEq(h2, _spec(h1, "B -> C 3"), unicode"블록 2 의 hash 공식");
        assertEq(ledger.head(), h2, unicode"head 는 마지막 블록의 hash");
        assertEq(ledger.length(), 3, unicode"블록 개수");
    }

    function test_Append_EmitsBlockAppended() public {
        bytes32 h0 = ledger.append("genesis");
        bytes32 expected = _spec(h0, "second");
        vm.expectEmit(true, true, false, true, address(ledger));
        emit BlockAppended(1, expected, h0);
        ledger.append("second");
    }

    function test_Append_RevertsOnEmptyData() public {
        vm.expectRevert(HashLedger.EmptyData.selector);
        ledger.append("");
    }

    function test_GetBlock_RevertsOutOfRange() public {
        ledger.append("genesis");
        vm.expectRevert(abi.encodeWithSelector(HashLedger.IndexOutOfRange.selector, 1, 1));
        ledger.getBlock(1);
    }

    // ---------- verify ----------

    function test_Verify_EmptyLedgerIsValid() public view {
        (bool ok, uint256 bad) = ledger.verify();
        assertTrue(ok, unicode"빈 장부는 올바른 장부다");
        assertEq(bad, 0, unicode"통과하면 firstBad 는 블록 개수(여기서는 0)");
    }

    function test_Verify_IntactChain() public {
        _appendThree();
        (bool ok, uint256 bad) = ledger.verify();
        assertTrue(ok, unicode"손대지 않은 장부는 통과해야 한다");
        assertEq(bad, 3, unicode"통과하면 firstBad 는 블록 개수");
    }

    function test_Verify_DetectsDataTamper() public {
        _appendThree();
        ledger.tamperData(1, "A -> B 1000");
        (bool ok, uint256 bad) = ledger.verify();
        assertFalse(ok, unicode"데이터를 고친 장부는 실패해야 한다");
        assertEq(bad, 1, unicode"처음 어긋난 블록은 1");
    }

    function test_Verify_DetectsGenesisTamper() public {
        _appendThree();
        ledger.tamperData(0, "genesis!");
        (bool ok, uint256 bad) = ledger.verify();
        assertFalse(ok, unicode"첫 블록을 고친 것도 잡아야 한다");
        assertEq(bad, 0, unicode"처음 어긋난 블록은 0");
    }

    function test_Verify_DetectsRehashedMiddleBlock() public {
        _appendThree();
        // 위조자가 블록 1 의 data 와 hash 를 함께 맞췄다. 블록 1 하나만 보면 앞뒤가 맞는다.
        ledger.tamperAndRehash(1, "A -> B 1000");
        (bool ok, uint256 bad) = ledger.verify();
        assertFalse(ok, unicode"블록 2 의 prevHash 와 어긋나므로 실패해야 한다");
        assertEq(bad, 2, unicode"처음 어긋난 블록은 2 (prevHash 연결이 끊긴 곳)");
    }

    function test_Verify_RehashedLastBlockNeedsTrustedHead() public {
        _appendThree();
        bytes32 recordedHead = ledger.head(); // 장부 밖에 따로 적어 둔 값
        ledger.tamperAndRehash(2, "B -> C 3000");
        (bool ok, uint256 bad) = ledger.verify();
        // 마지막 블록 뒤에는 이어진 블록이 없어서 장부 안의 검사만으로는 드러나지 않는다.
        assertTrue(ok, unicode"마지막 블록만 다시 계산하면 verify 는 통과한다(명세)");
        assertEq(bad, 3, unicode"통과하면 firstBad 는 블록 개수");
        assertNotEq(ledger.head(), recordedHead, unicode"밖에 적어 둔 head 와 비교해야 위조가 드러난다");
    }

    function testFuzz_AppendThenVerify(string calldata a, string calldata b) public {
        if (bytes(a).length == 0 || bytes(b).length == 0) return;
        bytes32 h0 = ledger.append(a);
        bytes32 h1 = ledger.append(b);
        assertEq(h1, _spec(h0, b), unicode"두 번째 블록의 hash 공식");
        (bool ok, uint256 bad) = ledger.verify();
        assertTrue(ok, unicode"정상적으로 붙인 장부는 통과해야 한다");
        assertEq(bad, 2, unicode"블록 개수");
    }
}
