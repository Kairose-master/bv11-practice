// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
}

interface IVenue {
    /// amountIn 까지 가져가고 tokenOut 을 호출자에게 보낸다. 돌려주는 값은 거래소의 주장이다.
    function swap(address tokenIn, address tokenOut, uint256 amountIn) external returns (uint256 claimed);
}

struct SwapIntent {
    address owner;
    address agent;
    address tokenIn;
    address tokenOut;
    uint256 amountIn;
    uint256 minOut;
    uint256 nonce;
    uint256 deadline;
}

/// @title IntentExecutor — 서명된 의도 안에서만 바꾸는 실행기 (16단원 01)
contract IntentExecutor {
    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 public constant INTENT_TYPEHASH = keccak256(
        "SwapIntent(address owner,address agent,address tokenIn,address tokenOut,uint256 amountIn,uint256 minOut,uint256 nonce,uint256 deadline)"
    );
    uint256 internal constant HALF_ORDER = 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;

    mapping(address => mapping(uint256 => uint256)) public usedBits;

    error WrongAgent();
    error IntentExpired();
    error NonceUsed();
    error BadSignature();
    error SameToken();
    error TooLittleOut(uint256 received);

    event IntentExecuted(address indexed owner, uint256 indexed nonce, address venue, uint256 received);

    // ---------- 완성된 함수 ----------

    function _recover(bytes32 digest, bytes calldata sig) internal pure returns (address) {
        if (sig.length != 65) return address(0);
        bytes32 r = bytes32(sig[0:32]);
        bytes32 s = bytes32(sig[32:64]);
        if (uint256(s) > HALF_ORDER) return address(0);
        return ecrecover(digest, uint8(sig[64]), r, s);
    }

    // ---------- 채울 함수 ----------

    /// TODO: 주인이 서명할 다이제스트.
    function digestOf(SwapIntent calldata it) public view returns (bytes32) {
        revert("TODO: digestOf");
    }

    /// TODO: 쓰거나 취소한 번호인지.
    function isUsed(address owner, uint256 nonce) public view returns (bool) {
        revert("TODO: isUsed");
    }

    /// TODO: 호출자의 번호를 못 쓰게 한다.
    function cancel(uint256 nonce) external {
        revert("TODO: cancel");
    }

    /// TODO: 의도를 확인하고, 바꾸고, 결과를 잔액으로 잰다.
    function execute(SwapIntent calldata it, bytes calldata sig, IVenue venue) external returns (uint256 received) {
        revert("TODO: execute");
    }

}
