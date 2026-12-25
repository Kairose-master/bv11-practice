// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice forge-std 없이 쓰는 최소 테스트 도우미.
/// forge-std 를 받으려면 네트워크(git submodule)가 필요해서, 채점에 필요한 것만 직접 정의한다.
/// cheatcode 시그니처는 Foundry 의 Vm 인터페이스와 같다.
interface Vm {
    struct Wallet {
        address addr;
        uint256 publicKeyX;
        uint256 publicKeyY;
        uint256 privateKey;
    }

    struct Log {
        bytes32[] topics;
        bytes data;
        address emitter;
    }

    function addr(uint256 privateKey) external pure returns (address);
    function sign(uint256 privateKey, bytes32 digest) external pure returns (uint8 v, bytes32 r, bytes32 s);
    function createWallet(uint256 privateKey) external returns (Wallet memory);
    function load(address target, bytes32 slot) external view returns (bytes32 data);
    function prank(address msgSender) external;
    function prank(address msgSender, address txOrigin) external;
    function deal(address account, uint256 newBalance) external;
    function chainId(uint256 newChainId) external;
    function expectRevert() external;
    function expectRevert(bytes4 revertData) external;
    function expectRevert(bytes calldata revertData) external;
    function recordLogs() external;
    function getRecordedLogs() external returns (Log[] memory logs);
    function expectEmit(bool checkTopic1, bool checkTopic2, bool checkTopic3, bool checkData) external;
    function expectEmit(bool checkTopic1, bool checkTopic2, bool checkTopic3, bool checkData, address emitter)
        external;
}

abstract contract MiniTest {
    bool public IS_TEST = true;

    Vm internal constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));

    function assertTrue(bool cond, string memory why) internal pure {
        require(cond, why);
    }

    function assertFalse(bool cond, string memory why) internal pure {
        require(!cond, why);
    }

    function assertEq(uint256 a, uint256 b, string memory why) internal pure {
        require(a == b, why);
    }

    function assertEq(bytes32 a, bytes32 b, string memory why) internal pure {
        require(a == b, why);
    }

    function assertEq(address a, address b, string memory why) internal pure {
        require(a == b, why);
    }

    function assertEq(string memory a, string memory b, string memory why) internal pure {
        require(keccak256(bytes(a)) == keccak256(bytes(b)), why);
    }

    function assertNotEq(bytes32 a, bytes32 b, string memory why) internal pure {
        require(a != b, why);
    }

    function assertNotEq(address a, address b, string memory why) internal pure {
        require(a != b, why);
    }
}
