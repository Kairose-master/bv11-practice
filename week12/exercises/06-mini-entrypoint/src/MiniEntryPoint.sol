// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IAccount, IPaymaster, UserOp} from "./Interfaces.sol";

/// @title MiniEntryPoint — 검증과 실행을 나누는 진입점 (12주차 06)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 함수 이름과 인자, 오류와 이벤트 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract MiniEntryPoint {
    /// 진입점에 맡긴 예치금. 수수료는 여기서 나간다.
    mapping(address => uint256) public depositOf;
    /// 계정마다 다음에 쓸 순번
    mapping(address => uint256) public nonceOf;

    error ZeroBeneficiary();
    error BadNonce(uint256 index, uint256 expected);
    error SignatureFailed(uint256 index);
    error PaymasterRejected(uint256 index);
    error DepositTooLow(uint256 index, uint256 have, uint256 need);
    error PayoutFailed();

    event OpHandled(bytes32 indexed opHash, address indexed sender, address payer, bool success);

    /// account 의 예치금을 늘린다. (완성된 함수)
    function depositTo(address account) external payable {
        depositOf[account] += msg.value;
    }

    /// TODO: 계정이 서명할 해시. 체인 번호와 이 컨트랙트의 주소에 묶인다.
    function opHash(UserOp calldata op) public view returns (bytes32) {
        revert("TODO: opHash");
    }

    /// TODO: 작업을 모두 검증한 다음 차례로 실행하고, 수수료 합계를 beneficiary 에게 보낸다.
    function handleOps(UserOp[] calldata ops, address payable beneficiary) external {
        revert("TODO: handleOps");
    }
}
