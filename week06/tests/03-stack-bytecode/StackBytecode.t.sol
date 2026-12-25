// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {MiniTest} from "./MiniTest.sol";
import {StackBytecode} from "../src/StackBytecode.sol";

// 생성자는 제출한 바이트열을 그대로 배포한다.
contract RuntimeHost {
    constructor(bytes memory code) {
        assembly {
            return(add(code, 32), mload(code))
        }
    }
}

contract StackBytecodeTest is MiniTest {
    function deploy() internal returns (address target) {
        bytes memory code = new StackBytecode().runtime();
        assertTrue(code.length > 0, "empty runtime");
        target = address(new RuntimeHost(code));
    }

    function run(address target) internal {
        (bool ok,) = target.call("");
        assertTrue(ok, "runtime reverted");
    }

    function test_StoreFive() public {
        address target = deploy();
        run(target);
        assertEq(uint256(vm.load(target, bytes32(0))), 5, "slot 0 after first call");
    }

    function test_RepeatCall() public {
        address target = deploy();
        run(target);
        run(target);
        assertEq(uint256(vm.load(target, bytes32(0))), 5, "slot 0 after second call");
    }
}
