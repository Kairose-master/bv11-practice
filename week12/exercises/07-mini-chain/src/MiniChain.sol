// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title MiniChain — 블록을 다시 실행해 확인하는 작은 실행 계층 (12주차 07)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         구조체, 상수, 상태 변수, 함수 이름과 인자, 오류 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
contract MiniChain {
    /// 계정은 0~3번 네 개뿐이다.
    uint256 public constant ACCOUNTS = 4;
    uint256 public constant GAS_PER_TX = 21_000;
    /// 거래 세 건이 들어가는 크기
    uint256 public constant GAS_LIMIT = 63_000;

    struct State {
        uint256[4] nonces;
        uint256[4] balances;
    }

    struct Tx {
        uint256 from;
        uint256 to;
        uint256 amount;
        uint256 nonce;
    }

    struct Payload {
        bytes32 parentHash;
        uint256 number;
        Tx[] txs;
        uint256 gasUsed;
        bytes32 stateRoot;
    }

    /// 합의 클라이언트 역할을 하는 주소 (배포한 주소)
    address public immutable consensus;
    bytes32 public genesisHash;
    /// 정본의 마지막 블록
    bytes32 public head;
    /// 검증을 마친 블록인가
    mapping(bytes32 => bool) public known;
    mapping(bytes32 => uint256) public numberOf;
    mapping(bytes32 => State) internal stateAfter;

    error NotConsensus(address caller);
    error UnknownBlock(bytes32 hash);
    error InvalidTx(uint256 index);
    error OverGasLimit(uint256 gasUsed);
    error WrongNumber(uint256 expected, uint256 got);
    error GasUsedMismatch(uint256 expected, uint256 got);
    error StateRootMismatch(bytes32 expected, bytes32 got);

    constructor(uint256[4] memory balances) {
        consensus = msg.sender;
        State memory s;
        s.balances = balances;
        genesisHash = keccak256(abi.encode("genesis", balances));
        known[genesisHash] = true;
        stateAfter[genesisHash] = s;
        head = genesisHash;
    }

    /// 그 블록까지 실행한 뒤의 상태 (완성된 함수)
    function stateOf(bytes32 hash) public view returns (State memory) {
        if (!known[hash]) revert UnknownBlock(hash);
        return stateAfter[hash];
    }

    /// 블록 해시 (완성된 함수)
    function blockHash(Payload memory p) public pure returns (bytes32) {
        return keccak256(abi.encode(p.parentHash, p.number, keccak256(abi.encode(p.txs)), p.gasUsed, p.stateRoot));
    }

    /// TODO: 상태 루트. keccak256(abi.encode(nonces, balances))
    function stateRoot(State memory s) public pure returns (bytes32) {
        revert("TODO: stateRoot");
    }

    /// TODO: 상태 s 에서 거래를 순서대로 실행한 결과와 쓴 가스.
    function execute(State memory s, Tx[] memory txs) public pure returns (State memory, uint256 gasUsed) {
        revert("TODO: execute");
    }

    /// TODO: parent 위에 올릴 블록을 pool 의 거래로 채운다.
    function buildPayload(bytes32 parent, Tx[] memory pool) external view returns (Payload memory p) {
        revert("TODO: buildPayload");
    }

    /// TODO: 받은 블록을 부모 상태에서 다시 실행해 확인하고 저장한다. 정본은 바꾸지 않는다.
    function newPayload(Payload memory p) external returns (bytes32 hash) {
        revert("TODO: newPayload");
    }

    /// TODO: 합의 클라이언트가 고른 블록을 정본의 마지막으로 삼는다.
    function forkchoiceUpdated(bytes32 hash) external {
        revert("TODO: forkchoiceUpdated");
    }
}
