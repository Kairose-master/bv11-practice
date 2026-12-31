// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {UnitTest} from "./UnitTest.sol";
import "../src/AddressForecast.sol";

contract Child {
    uint256 public x;

    constructor(uint256 x_) {
        x = x_;
    }
}

contract Maker {
    function make(uint256 x) external returns (address) {
        return address(new Child(x));
    }

    function make2(uint256 x, bytes32 salt) external returns (address) {
        return address(new Child{salt: salt}(x));
    }
}

contract AddressForecastTest is UnitTest {
    AddressForecast internal f = new AddressForecast();
    address internal eoa = who("deployer");

    function _deployAt(uint64 nonce) internal returns (address made) {
        vmx.setNonce(eoa, nonce);
        vm.prank(eoa);
        made = address(new Child(1));
    }

    function test_Create_FirstDeployment() public {
        assertEq(f.forCreate(eoa, 0), _deployAt(0), unicode"논스 0");
    }

    function test_Create_OneByteNonce() public {
        assertEq(f.forCreate(eoa, 1), _deployAt(1), unicode"논스 1");
        assertEq(f.forCreate(eoa, 127), _deployAt(127), unicode"논스 127");
    }

    function test_Create_LongNonce() public {
        assertEq(f.forCreate(eoa, 128), _deployAt(128), unicode"논스 128");
        assertEq(f.forCreate(eoa, 255), _deployAt(255), unicode"논스 255");
        assertEq(f.forCreate(eoa, 256), _deployAt(256), unicode"논스 256");
    }

    function testFuzz_Create_MatchesFoundry(address d, uint16 n) public view {
        assertEq(f.forCreate(d, n), vmx.computeCreateAddress(d, n), unicode"모든 두 바이트 논스");
    }

    function test_Create_RejectsHugeNonce() public {
        f.forCreate(eoa, 65_535);
        vm.expectRevert(AddressForecast.NonceTooLarge.selector);
        f.forCreate(eoa, 65_536);
    }

    function test_Create_ContractNonceStartsAtOne() public {
        Maker m = new Maker();
        assertEq(m.make(1), f.forCreate(address(m), 1), unicode"새 컨트랙트의 첫 논스는 1");
        assertEq(m.make(1), f.forCreate(address(m), 2), unicode"그다음은 2");
    }

    function test_Create2_BindsSaltAndConstructorArgs() public {
        Maker m = new Maker();
        bytes32 h7 = keccak256(abi.encodePacked(type(Child).creationCode, abi.encode(uint256(7))));
        assertEq(m.make2(7, "s"), f.forCreate2(address(m), "s", h7), unicode"실제 배포 주소");
        bytes32 h8 = keccak256(abi.encodePacked(type(Child).creationCode, abi.encode(uint256(8))));
        assertNotEq(f.forCreate2(address(m), "s", h8), f.forCreate2(address(m), "s", h7), unicode"인자가 다르면 다른 주소");
    }

    function test_IsFree_ChangesAfterDeployment() public {
        address next = f.forCreate(eoa, 3);
        assertTrue(f.isFree(next), unicode"배포 전");
        _deployAt(3);
        assertFalse(f.isFree(next), unicode"배포 뒤");
    }
}
