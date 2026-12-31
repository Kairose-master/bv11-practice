// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title PolicyGuard — 정책과 멈춤 장치 (캡스톤 02)
contract PolicyGuard {
    address public immutable deployer;
    address public immutable owner;
    address public immutable guardian;

    address public desk;
    bool public halted;
    uint256 public capacity;
    uint256 public level;
    uint256 public lastAt;
    /// 운용처 → 한 번에 넣을 수 있는 금액. 0 이면 막힌 곳이다.
    mapping(address => uint256) public venueCap;
    /// 에이전트 → 이 시각 전까지 일할 수 있다
    mapping(address => uint256) public agentUntil;

    error NotAllowed();
    error DeskAlreadySet();
    error NotDesk();
    error Halted();
    error AgentExpired();
    error VenueBlocked();
    error OverPerMove();
    error OverBudget(uint256 available);

    event Consumed(address indexed agent, address indexed venue, uint256 amount, uint256 left);
    event HaltChanged(address indexed by, bool halted);

    constructor(address owner_, address guardian_, uint256 capacity_) {
        deployer = msg.sender;
        owner = owner_;
        guardian = guardian_;
        capacity = capacity_;
        level = capacity_;
        lastAt = block.timestamp;
    }

    // ---------- 완성된 함수 ----------

    function setDesk(address desk_) external {
        if (msg.sender != deployer) revert NotAllowed();
        if (desk != address(0)) revert DeskAlreadySet();
        desk = desk_;
    }

    function setVenueCap(address venue, uint256 perMove) external {
        if (msg.sender != owner) revert NotAllowed();
        venueCap[venue] = perMove;
    }

    function setAgent(address agent, uint256 until) external {
        if (msg.sender != owner) revert NotAllowed();
        agentUntil[agent] = until;
    }

    // ---------- 채울 함수 ----------

    /// TODO: 지금 물통에 있는 양.
    function available() public view returns (uint256) {
        revert("TODO: available");
    }

    /// TODO: 정책을 확인하고 한도를 쓴다.
    function consume(address agent, address venue, uint256 amount) external {
        revert("TODO: consume");
    }

    /// TODO: 새 이동을 멈춘다.
    function halt() external {
        revert("TODO: halt");
    }

    /// TODO: 다시 연다.
    function resume() external {
        revert("TODO: resume");
    }

    /// TODO: 지금까지의 양을 정리하고 최대치를 바꾼다.
    function setCapacity(uint256 next) external {
        revert("TODO: setCapacity");
    }
}
