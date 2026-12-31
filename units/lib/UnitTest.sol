// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";

/// @notice 확장 단원 테스트가 더 쓰는 cheatcode. 시그니처는 Foundry 의 Vm 인터페이스와 같다.
interface VmMore {
    function warp(uint256 timestamp) external;
    function roll(uint256 blockNumber) external;
    function setNonce(address account, uint64 nonce) external;
    function startPrank(address msgSender) external;
    function stopPrank() external;
    function store(address target, bytes32 slot, bytes32 value) external;
    function computeCreateAddress(address deployer, uint256 nonce) external pure returns (address);
    function computeCreate2Address(bytes32 salt, bytes32 initCodeHash, address deployer)
        external
        pure
        returns (address);
}

/// @notice 확장 단원 공용 테스트 도우미. lib/MiniTest.sol 위에 시간 이동과 이름 붙인 주소를 더한다.
abstract contract UnitTest is MiniTest {
    VmMore internal constant vmx = VmMore(address(uint160(uint256(keccak256("hevm cheat code")))));

    /// 이름에서 만든 테스트용 주소
    function who(string memory name) internal pure returns (address) {
        return address(uint160(uint256(keccak256(bytes(name)))));
    }

    /// 65바이트(r, s, v) 서명
    function signed(uint256 key, bytes32 digest) internal pure returns (bytes memory) {
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(key, digest);
        return abi.encodePacked(r, s, v);
    }
}
