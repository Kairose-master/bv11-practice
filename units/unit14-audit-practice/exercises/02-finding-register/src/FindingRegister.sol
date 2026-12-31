// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title FindingRegister — 발견을 끝까지 따라가는 기록부 (14단원 02)
contract FindingRegister {
    enum State {
        None,
        Open,
        Fixed,
        Verified,
        Accepted
    }

    struct Finding {
        uint8 severity;
        State state;
        bytes32 proofHash;
        bytes32 patchHash;
    }

    uint8 public constant LOW = 1;
    uint8 public constant MEDIUM = 2;
    uint8 public constant HIGH = 3;
    uint8 public constant CRITICAL = 4;

    address public immutable auditor;
    address public immutable developer;
    uint256 public count;
    /// 배포를 막고 있는 발견의 수
    uint256 public blocking;
    mapping(uint256 => Finding) public findings;
    mapping(bytes32 => uint256) public idOfTitle;

    error BadScore();
    error NotAuditor();
    error NotDeveloper();
    error ProofRequired();
    error ReasonRequired();
    error Duplicate(uint256 id);
    error WrongState();
    error CannotAccept();

    constructor(address auditor_, address developer_) {
        auditor = auditor_;
        developer = developer_;
    }

    /// TODO: 영향과 가능성으로 등급을 정한다.
    function severityOf(uint8 impact, uint8 likelihood) public pure returns (uint8) {
        revert("TODO: severityOf");
    }

    /// TODO: 증명이 있는 발견을 등록한다.
    function submit(bytes32 titleHash, uint8 impact, uint8 likelihood, bytes32 proofHash)
        external
        returns (uint256 id)
    {
        revert("TODO: submit");
    }

    /// TODO: 개발자가 고쳤다고 알린다.
    function fix(uint256 id, bytes32 patchHash) external {
        revert("TODO: fix");
    }

    /// TODO: 까닭을 남기고 위험을 받아들인다.
    function accept(uint256 id, bytes32 reasonHash) external {
        revert("TODO: accept");
    }

    /// TODO: 감사자가 고친 것을 다시 확인한다.
    function recheck(uint256 id, bool ok) external {
        revert("TODO: recheck");
    }

    /// TODO: 배포를 막는 발견이 없는지 답한다.
    function canShip() external view returns (bool) {
        revert("TODO: canShip");
    }
}
