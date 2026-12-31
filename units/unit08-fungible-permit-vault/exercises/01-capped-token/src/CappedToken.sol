// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title CappedToken — 상한과 소각이 있는 ERC-20 (8단원 01)
contract CappedToken {
    string public constant name = "BV Capped";
    string public constant symbol = "BVC";
    uint8 public constant decimals = 18;

    uint256 public immutable cap;
    address public immutable minter;
    uint256 public totalSupply;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    error NotMinter();
    error CapExceeded();
    error ZeroAddress();
    error InsufficientBalance();
    error InsufficientAllowance();

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(address indexed owner, address indexed spender, uint256 amount);

    constructor(uint256 cap_) {
        cap = cap_;
        minter = msg.sender;
    }

    /// TODO: 상한 안에서 발행한다.
    function mint(address to, uint256 amount) external {
        revert("TODO: mint");
    }

    /// TODO: 내 토큰을 보낸다.
    function transfer(address to, uint256 amount) external returns (bool) {
        revert("TODO: transfer");
    }

    /// (완성되어 있다) 허용량을 적는다.
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    /// TODO: 허용받은 만큼 남의 토큰을 보낸다.
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        revert("TODO: transferFrom");
    }

    /// TODO: 내 토큰을 없앤다.
    function burn(uint256 amount) external {
        revert("TODO: burn");
    }

    /// TODO: 허용받은 만큼 남의 토큰을 없앤다.
    function burnFrom(address from, uint256 amount) external {
        revert("TODO: burnFrom");
    }
}
