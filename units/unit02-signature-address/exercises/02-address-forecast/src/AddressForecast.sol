// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title AddressForecast — 배포 전에 주소 계산하기 (2단원 02)
contract AddressForecast {
    error NonceTooLarge();

    /// TODO: CREATE 로 만들어질 주소. 논스의 크기에 따라 네 경우를 나눈다.
    function forCreate(address deployer, uint256 nonce) external pure returns (address) {
        revert("TODO: forCreate");
    }

    /// TODO: CREATE2 로 만들어질 주소.
    function forCreate2(address deployer, bytes32 salt, bytes32 initCodeHash) external pure returns (address) {
        revert("TODO: forCreate2");
    }

    /// TODO: 코드가 없는 주소인지 본다.
    function isFree(address target) external view returns (bool) {
        revert("TODO: isFree");
    }
}
