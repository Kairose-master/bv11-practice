// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Payments — 멱등 키 결제 (4주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상태 변수, 구조체, 이벤트, 오류 선언, 함수 이름과 인자는 고치지 않는다.
///         modifier 와 내부 함수는 필요하면 얼마든지 더해도 된다.
contract Payments {
    /// 한 번 처리한 결제의 기록. id 가 0 이면 아직 처리한 적 없는 키다.
    struct Payment {
        uint256 id;
        address to;
        uint256 amount;
    }

    uint256 public paymentCount; // 지금까지 처리한 결제 수. 결제 번호는 1 부터 붙는다
    mapping(address => uint256) public balanceOf; // 결제자별 맡긴 잔액(wei)
    mapping(address => mapping(bytes32 => Payment)) public payments; // 결제자 => 멱등 키 => 기록

    event Deposited(address indexed from, uint256 amount);
    event Paid(address indexed payer, bytes32 indexed key, uint256 indexed id, address to, uint256 amount);

    error ZeroKey();
    error ZeroAddress();
    error ZeroAmount();
    error KeyReused(bytes32 key, uint256 id);
    error InsufficientBalance(uint256 balance, uint256 requested);
    error TransferFailed();

    /// TODO: 보낸 ETH 를 호출자의 잔액에 더한다.
    function deposit() external payable {
        revert("TODO: deposit");
    }

    /// TODO: 호출자의 잔액에서 amount 를 to 에게 보낸다. 같은 key 로 다시 오면 처음 결과를 돌려준다.
    function pay(bytes32 key, address to, uint256 amount) external returns (uint256 id) {
        revert("TODO: pay");
    }
}
