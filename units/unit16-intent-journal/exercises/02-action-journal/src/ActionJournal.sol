// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ActionJournal — 이어진 행동 기록과 검토 (16단원 02)
contract ActionJournal {
    struct Entry {
        bytes32 kind;
        bytes32 payloadHash;
        uint256 at;
    }

    address public immutable agent;
    address public immutable reviewer;
    uint256 public immutable maxUnreviewed;

    uint256 public count;
    uint256 public reviewed;
    bool public halted;
    mapping(uint256 => bytes32) public hashAt;

    error SelfReview();
    error NotAgent();
    error NotReviewer();
    error JournalHalted();
    error EmptyPayload();
    error ReviewOverdue();
    error BadRange();
    error Mismatch();

    event Appended(uint256 indexed seq, bytes32 indexed kind, bytes32 payloadHash, uint256 at);
    event Reviewed(uint256 upTo, bool ok);

    constructor(address agent_, address reviewer_, uint256 maxUnreviewed_) {
        if (agent_ == reviewer_) revert SelfReview();
        agent = agent_;
        reviewer = reviewer_;
        maxUnreviewed = maxUnreviewed_;
        hashAt[0] = keccak256(abi.encode(block.chainid, address(this)));
    }

    /// TODO: 한 일을 앞 기록에 이어 적는다.
    function append(bytes32 kind, bytes32 payloadHash) external returns (uint256 seq) {
        revert("TODO: append");
    }

    /// TODO: 원문이 실제 기록과 같은지 답한다.
    function verify(uint256 from, Entry[] calldata entries) public view returns (bool) {
        revert("TODO: verify");
    }

    /// TODO: 검토하지 않은 첫 기록부터 검토한다.
    function review(Entry[] calldata entries, bool ok) external {
        revert("TODO: review");
    }

    /// TODO: 멈춘 기록부를 다시 연다.
    function resume() external {
        revert("TODO: resume");
    }
}
