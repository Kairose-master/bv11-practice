// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ICapVault, IERC20, IPolicyGuard, IVenue} from "./Interfaces.sol";

struct Mandate {
    address agent;
    address venue;
    uint256 maxTotal;
    uint256 maxLossBps;
    uint256 deadline;
    uint256 salt;
}

/// @title AgentDesk — 에이전트가 부르는 유일한 문 (캡스톤 03)
contract AgentDesk {
    struct Position {
        address agent;
        address venue;
        uint256 principal;
        uint256 maxLossBps;
        bool isOpen;
    }

    uint256 internal constant BPS = 10_000;
    uint256 internal constant HALF_ORDER = 0x7FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFF5D576E7357A4501DDFE92F46681B20A0;
    bytes32 public constant DOMAIN_TYPEHASH =
        keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 public constant MANDATE_TYPEHASH = keccak256(
        "Mandate(address agent,address venue,uint256 maxTotal,uint256 maxLossBps,uint256 deadline,uint256 salt)"
    );

    address public immutable owner;
    ICapVault public immutable vault;
    IPolicyGuard public immutable guard;
    IERC20 public immutable token;

    uint256 public positionCount;
    mapping(uint256 => Position) public positions;
    /// 위임장 다이제스트 → 지금까지 연 금액의 합
    mapping(bytes32 => uint256) public usedOf;
    mapping(bytes32 => bool) public revoked;
    /// 마지막 기록의 해시
    bytes32 public head;

    error NotOwner();
    error WrongAgent();
    error MandateExpired();
    error MandateRevoked();
    error BadSignature();
    error OverMandate();
    error NotOpen();
    error VenueMismatch();
    error LossNeedsOwner(uint256 returned);

    event Logged(bytes32 indexed kind, uint256 indexed id, uint256 amount, bytes32 reason, uint256 at);

    constructor(address owner_, ICapVault vault_, IPolicyGuard guard_) {
        owner = owner_;
        vault = vault_;
        guard = guard_;
        token = vault_.token();
    }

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
    function mandateDigest(Mandate calldata m) public view returns (bytes32) {
        revert("TODO: mandateDigest");
    }

    /// TODO: 위임장 안에서 포지션을 연다.
    function open(Mandate calldata m, bytes calldata sig, uint256 amount, bytes32 reason)
        external
        returns (uint256 id)
    {
        revert("TODO: open");
    }

    /// TODO: 포지션을 닫고 돌아온 만큼 금고에 돌려준다.
    function close(uint256 id, bytes32 reason) external returns (uint256 returned) {
        revert("TODO: close");
    }

    /// TODO: 위임장을 거둬들인다.
    function revoke(bytes32 digest) external {
        revert("TODO: revoke");
    }

}
