// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Outbox — 이의 제기 기간이 있는 출금함 (11주차 01)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류와 이벤트 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract Outbox {
    struct Proposal {
        bytes32 root;
        uint256 proposedAt;
        bool rejected;
    }

    /// 상태 루트를 제출하는 주소
    address public immutable proposer;
    /// 틀린 루트를 무효로 만드는 주소 (사기 증명 대신 쓰는 단순한 장치)
    address public immutable challenger;
    /// 이의 제기 기간 (초)
    uint256 public immutable challengePeriod;

    Proposal[] internal _proposals;
    /// 이미 출금한 잎
    mapping(bytes32 => bool) public claimed;

    error NotProposer(address caller);
    error NotChallenger(address caller);
    error ZeroRoot();
    error UnknownProposal(uint256 id);
    error ProposalRejected(uint256 id);
    error ChallengePeriodOver(uint256 nowTime, uint256 endsAt);
    error StillInChallengePeriod(uint256 nowTime, uint256 endsAt);
    error AlreadyClaimed(bytes32 leaf);
    error InvalidProof();
    error SendFailed();

    event Proposed(uint256 indexed id, bytes32 root, uint256 endsAt);
    event Rejected(uint256 indexed id);
    event Withdrawn(bytes32 indexed leaf, address indexed recipient, uint256 amount);

    // ---------- 완성된 부분 (고치지 않는다) ----------

    constructor(address proposer_, address challenger_, uint256 challengePeriod_) {
        proposer = proposer_;
        challenger = challenger_;
        challengePeriod = challengePeriod_;
    }

    /// 출금에 쓸 ETH 를 받는다.
    receive() external payable {}

    function proposalOf(uint256 id) external view returns (Proposal memory) {
        if (id >= _proposals.length) revert UnknownProposal(id);
        return _proposals[id];
    }

    // ---------- 채울 함수 ----------

    /// TODO: 출금 한 건의 잎 해시. README 의 공식(접두어 0x00)을 따른다.
    function leafOf(uint256 nonce, address recipient, uint256 amount) public pure returns (bytes32) {
        revert("TODO: leafOf");
    }

    /// TODO: 잎, 위치, 증명으로 루트를 다시 계산해 root 와 같은지 답한다. 되돌리지 않는다.
    function verify(bytes32 root, bytes32 leaf, uint256 index, bytes32[] calldata proof) public pure returns (bool) {
        revert("TODO: verify");
    }

    /// TODO: 새 상태 루트를 제출하고 번호(0 부터)를 돌려준다.
    function propose(bytes32 root) external returns (uint256 id) {
        revert("TODO: propose");
    }

    /// TODO: 이의 제기 기간 안에 틀린 루트를 무효로 만든다.
    function reject(uint256 id) external {
        revert("TODO: reject");
    }

    /// TODO: 기간이 끝난 루트와 머클 증명으로 출금한다. 누가 불러도 recipient 가 받는다.
    function withdraw(
        uint256 id,
        uint256 nonce,
        address recipient,
        uint256 amount,
        uint256 index,
        bytes32[] calldata proof
    ) external {
        revert("TODO: withdraw");
    }
}
