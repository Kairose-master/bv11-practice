// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title Presale — 선판매 (14단원 01)
/// @notice 명세는 문제 README 에 있다. 이 코드에는 명세와 어긋나는 결함이 있다. TODO: 찾아서 고친다.
contract Presale {
    address public immutable owner;
    uint256 public immutable softCap;
    uint256 public immutable hardCap;
    uint256 public immutable endTime;
    uint256 public immutable tokensPerEth;

    address public treasury;
    uint256 public raised;
    bool public finalized;
    mapping(address => uint256) public paidBy;
    mapping(address => uint256) public tokensOf;

    error NotOwner();
    error ZeroAddress();
    error Closed();
    error NotClosed();
    error ZeroAmount();
    error CapExceeded();
    error SoftCapNotMet();
    error SoftCapMet();
    error AlreadyFinalized();
    error NotFinalized();
    error NothingToClaim();
    error NothingToRefund();
    error SendFailed();

    event Bought(address indexed buyer, uint256 paid);
    event Finalized(address indexed treasury, uint256 amount);

    constructor(address treasury_, uint256 softCap_, uint256 hardCap_, uint256 duration, uint256 tokensPerEth_) {
        owner = msg.sender;
        treasury = treasury_;
        softCap = softCap_;
        hardCap = hardCap_;
        endTime = block.timestamp + duration;
        tokensPerEth = tokensPerEth_;
    }

    function setTreasury(address to) external {
        if (to == address(0)) revert ZeroAddress();
        treasury = to;
    }

    function buy() external payable {
        if (block.timestamp >= endTime) revert Closed();
        if (msg.value == 0) revert ZeroAmount();
        if (raised >= hardCap) revert CapExceeded();
        paidBy[msg.sender] += msg.value;
        raised += msg.value;
        emit Bought(msg.sender, msg.value);
    }

    function tokensFor(uint256 paid) public view returns (uint256) {
        return paid / 1 ether * tokensPerEth;
    }

    function finalize() external {
        if (block.timestamp < endTime) revert NotClosed();
        if (raised < softCap) revert SoftCapNotMet();
        if (finalized) revert AlreadyFinalized();
        finalized = true;
        treasury.call{value: raised}("");
        emit Finalized(treasury, raised);
    }

    function claim() external {
        if (!finalized) revert NotFinalized();
        uint256 paid = paidBy[msg.sender];
        if (paid == 0) revert NothingToClaim();
        tokensOf[msg.sender] += tokensFor(paid);
    }

    function refund() external {
        if (block.timestamp < endTime) revert NotClosed();
        if (raised >= softCap) revert SoftCapMet();
        uint256 paid = paidBy[msg.sender];
        if (paid == 0) revert NothingToRefund();
        (bool ok,) = msg.sender.call{value: paid}("");
        if (!ok) revert SendFailed();
        paidBy[msg.sender] = 0;
    }
}
