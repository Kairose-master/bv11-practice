// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title UtxoSet — UTXO 장부 (2주차 03)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         구조체, 상태 변수, 이벤트, 오류 선언, 생성자, isUnspent 는 고치지 않는다.
///         내부 함수는 필요하면 얼마든지 더해도 된다.
contract UtxoSet {
    struct Output {
        address owner; // address(0) 이면 없는 출력
        uint256 amount;
        bool spent;
    }

    struct NewOutput {
        address owner;
        uint256 amount;
    }

    address public immutable issuer; // mint 를 부를 수 있는 유일한 주소
    uint256 public nextId = 1; // 다음에 만들 출력의 번호. 번호는 1 부터 차례로 붙인다
    uint256 public totalMinted; // mint 로 만든 금액의 합
    uint256 public totalFees; // 지금까지 걷힌 수수료의 합

    mapping(uint256 => Output) internal outputs;

    event OutputCreated(uint256 indexed id, address indexed owner, uint256 amount);
    event OutputSpent(uint256 indexed id, address indexed owner);
    event TxApplied(address indexed spender, uint256 sumIn, uint256 sumOut, uint256 fee);

    error NotIssuer(address caller);
    error ZeroAmount();
    error ZeroOwner();
    error NoInputs();
    error NoOutputs();
    error UnknownOutput(uint256 id);
    error AlreadySpent(uint256 id);
    error NotOwner(uint256 id, address caller);
    error InsufficientInput(uint256 sumIn, uint256 sumOut);

    constructor() {
        issuer = msg.sender;
    }

    /// TODO: 발행자만 새 출력을 만든다. 새 출력의 번호를 돌려준다.
    function mint(address to, uint256 amount) external returns (uint256 id) {
        revert("TODO: mint");
    }

    /// TODO: 입력 출력들을 통째로 쓰고 새 출력들을 만든다.
    /// 새 출력 가운데 첫 번째의 번호와 이 거래의 수수료를 돌려준다.
    function spend(uint256[] calldata inputs, NewOutput[] calldata outs)
        external
        returns (uint256 firstNewId, uint256 fee)
    {
        revert("TODO: spend");
    }

    /// TODO: 출력 하나의 세 필드. 없는 번호면 UnknownOutput(id).
    function getOutput(uint256 id) external view returns (address owner, uint256 amount, bool spent) {
        revert("TODO: getOutput");
    }

    function isUnspent(uint256 id) external view returns (bool) {
        Output storage o = outputs[id];
        return o.owner != address(0) && !o.spent;
    }

    /// TODO: who 가 가진 쓰지 않은 출력의 금액 합. 장부에 잔액 칸은 없다.
    function balanceOf(address who) external view returns (uint256 sum) {
        revert("TODO: balanceOf");
    }

    /// TODO: 쓰지 않은 모든 출력의 금액 합.
    function totalUnspent() external view returns (uint256 sum) {
        revert("TODO: totalUnspent");
    }
}
