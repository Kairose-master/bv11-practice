// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title PermitToken — 서명으로 승인하는 토큰 (8단원 02)
contract PermitToken {
    string public constant name = "BV Permit";
    string public constant version = "1";
    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 public constant PERMIT_TYPEHASH =
        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)");
    /// secp256k1 위수의 절반. 이보다 큰 s 는 같은 서명의 다른 모양이다.
    uint256 internal constant HALF_ORDER = 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    mapping(address => uint256) public nonces;

    error PermitExpired();
    error InvalidSignature();

    event Transfer(address indexed from, address indexed to, uint256 amount);
    event Approval(address indexed owner, address indexed spender, uint256 amount);

    constructor(address to, uint256 amount) {
        balanceOf[to] = amount;
        emit Transfer(address(0), to, amount);
    }

    // ---------- 완성된 함수 ----------

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
        return true;
    }

    // ---------- 채울 함수 ----------

    /// TODO: 지금 체인과 이 토큰에 묶인 도메인 구분자.
    function DOMAIN_SEPARATOR() public view returns (bytes32) {
        revert("TODO: DOMAIN_SEPARATOR");
    }

    /// TODO: 서명을 확인하고 허용량을 적는다.
    function permit(address owner, address spender, uint256 value, uint256 deadline, uint8 v, bytes32 r, bytes32 s)
        external
    {
        revert("TODO: permit");
    }
}
