// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SpendPolicy — 허용, 확인, 거부를 답하는 정책 (15단원 02)
contract SpendPolicy {
    enum Answer {
        Allow,
        Ask,
        Deny
    }

    enum Reason {
        None,
        NoRule,
        UnknownPayee,
        OverPerTx,
        OverPerDay,
        NeedsHuman
    }

    struct Rule {
        uint256 perTx;
        uint256 perDay;
        uint256 askAbove;
    }

    struct Slot {
        uint256 hour;
        uint256 amount;
    }

    address public immutable owner;
    address public immutable agent;
    mapping(bytes32 => Rule) public rules;
    mapping(bytes32 => mapping(address => bool)) public payeeOk;
    /// 분류 → 24칸
    mapping(bytes32 => Slot[24]) public slots;
    /// 승인 열쇠 → 남은 횟수
    mapping(bytes32 => uint256) public approvals;

    error NotOwner();
    error NotAgent();
    error Denied(Reason reason);
    error ApprovalNeeded();

    event Recorded(bytes32 indexed category, address indexed payee, uint256 amount, bool byHuman);

    constructor(address agent_) {
        owner = msg.sender;
        agent = agent_;
    }

    // ---------- 완성된 함수 ----------

    function setRule(bytes32 category, uint256 perTx, uint256 perDay, uint256 askAbove) external {
        if (msg.sender != owner) revert NotOwner();
        rules[category] = Rule(perTx, perDay, askAbove);
    }

    function setPayee(bytes32 category, address payee, bool ok) external {
        if (msg.sender != owner) revert NotOwner();
        payeeOk[category][payee] = ok;
    }

    function approvalKey(bytes32 category, address payee, uint256 amount) public pure returns (bytes32) {
        return keccak256(abi.encode(category, payee, amount));
    }

    // ---------- 채울 함수 ----------

    /// TODO: 지금 칸과 앞 23칸의 합.
    function spentLastDay(bytes32 category) public view returns (uint256 sum) {
        revert("TODO: spentLastDay");
    }

    /// TODO: 판단 순서표를 그대로 옮긴다.
    function decide(bytes32 category, address payee, uint256 amount) public view returns (Answer, Reason) {
        revert("TODO: decide");
    }

    /// TODO: 사람이 지출 한 건을 승인한다.
    function approveOnce(bytes32 category, address payee, uint256 amount) external {
        revert("TODO: approveOnce");
    }

    /// TODO: 판단을 통과한 지출을 적는다.
    function record(bytes32 category, address payee, uint256 amount) external {
        revert("TODO: record");
    }
}
