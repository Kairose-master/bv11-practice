// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice 서명자 한 명의 서명
struct Sig {
    uint8 v;
    bytes32 r;
    bytes32 s;
}

/// @notice 체인을 건너는 메시지 하나. 원 체인에서 잠글 때 만들어지고 그 뒤로 바뀌지 않는다.
struct Message {
    uint256 sourceChainId;
    address sourceBridge;
    uint256 destChainId;
    address destBridge;
    uint256 nonce;
    address sender;
    address recipient;
    uint256 amount;
    uint256 deadline;
}

/// @title Bridge — 잠금·발행 브리지와 환불 (9주차 02)
/// @notice README.md 의 조건을 읽고 TODO 표시가 있는 함수를 채운다.
///         상수, 상태 변수, 함수 이름과 인자, 반환 타입, 오류와 이벤트 선언은 고치지 않는다.
///         필요하면 internal 함수를 더 만들어도 된다.
/// @dev 두 체인이 함께 쓰는 부분: 상대편 주소, 메시지 해시, 서명 확인.
abstract contract BridgeBase {
    bytes32 public constant MINT_TAG = keccak256("BV11 BRIDGE MINT");
    bytes32 public constant REFUND_TAG = keccak256("BV11 BRIDGE REFUND");

    address public immutable deployer;
    /// 승인에 필요한 서로 다른 서명자의 수 (M)
    uint256 public immutable threshold;
    mapping(address => bool) public isSigner;

    /// 상대편 체인과 브리지 주소
    uint256 public peerChainId;
    address public peerBridge;

    error BadSetup();
    error NotEnoughSignatures(uint256 have, uint256 need);
    error NotSigner(address recovered);
    error DuplicateSigner(address signer);

    // ---------- 완성된 부분 (고치지 않는다) ----------

    constructor(address[] memory signers, uint256 threshold_) {
        if (threshold_ == 0 || threshold_ > signers.length) revert BadSetup();
        for (uint256 i = 0; i < signers.length; i++) {
            if (signers[i] == address(0) || isSigner[signers[i]]) revert BadSetup();
            isSigner[signers[i]] = true;
        }
        deployer = msg.sender;
        threshold = threshold_;
    }

    /// 배포한 주소가 상대편을 한 번만 정한다.
    function connect(uint256 chainId, address bridge) external {
        if (msg.sender != deployer || peerBridge != address(0) || bridge == address(0)) revert BadSetup();
        peerChainId = chainId;
        peerBridge = bridge;
    }

    function messageId(Message memory m) public pure returns (bytes32) {
        return keccak256(abi.encode(m));
    }

    /// 서명자가 발행을 승인할 때 서명하는 값
    function mintDigest(bytes32 id) public pure returns (bytes32) {
        return keccak256(abi.encode(MINT_TAG, id));
    }

    /// 서명자가 "도착 체인에서 발행되지 않았고 앞으로도 발행될 수 없다" 를 확인하고 서명하는 값
    function refundDigest(bytes32 id) public pure returns (bytes32) {
        return keccak256(abi.encode(REFUND_TAG, id));
    }

    // ---------- 채울 함수 ----------

    /// TODO: digest 에 서로 다른 서명자가 threshold 명 이상 서명했는지 확인한다. 아니면 되돌린다.
    function _requireQuorum(bytes32 digest, Sig[] calldata sigs) internal view {
        revert("TODO: _requireQuorum");
    }
}

/// @notice 원 체인 쪽. ETH 를 잠그고, 발행되지 못한 메시지를 환불한다.
contract SourceBridge is BridgeBase {
    enum Status {
        None,
        Locked,
        Refunded
    }

    /// 마지막으로 쓴 메시지 번호. 첫 메시지는 1번이다.
    uint256 public lastNonce;
    mapping(uint256 => Status) public statusOf;
    mapping(uint256 => Message) internal _messages;

    error ZeroAmount();
    error ZeroRecipient();
    error DeadlinePassed(uint256 nowTime, uint256 deadline);
    error NotLocked(uint256 nonce);
    error TooEarly(uint256 nowTime, uint256 deadline);
    error SendFailed();

    event Locked(bytes32 indexed id, uint256 indexed nonce, address indexed sender);
    event Refunded(bytes32 indexed id, uint256 indexed nonce, address indexed sender);

    constructor(address[] memory signers, uint256 threshold_) BridgeBase(signers, threshold_) {}

    function messageOf(uint256 nonce) external view returns (Message memory) {
        return _messages[nonce];
    }

    /// TODO: 보낸 ETH 를 잠그고 메시지를 만들어 저장한다. 메시지 번호를 돌려준다.
    function lock(address recipient, uint256 deadline) external payable returns (uint256 nonce) {
        revert("TODO: lock");
    }

    /// TODO: 기한이 지났고 서명자들이 미발행을 확인한 메시지의 ETH 를 보낸 사람에게 돌려준다.
    function refund(uint256 nonce, Sig[] calldata sigs) external {
        revert("TODO: refund");
    }
}

/// @notice 도착 체인 쪽. 서명자들이 승인한 메시지만큼 래핑 토큰(장부)을 발행한다.
contract DestinationBridge is BridgeBase {
    mapping(address => uint256) public balanceOf;
    uint256 public totalSupply;
    /// 이미 발행한 메시지
    mapping(bytes32 => bool) public processed;

    error WrongRoute();
    error AlreadyProcessed(bytes32 id);
    error Expired(uint256 nowTime, uint256 deadline);

    event Minted(bytes32 indexed id, address indexed recipient, uint256 amount);

    constructor(address[] memory signers, uint256 threshold_) BridgeBase(signers, threshold_) {}

    /// TODO: 메시지의 경로, 재처리 여부, 기한, 서명을 확인하고 수취인에게 발행한다.
    function mint(Message calldata m, Sig[] calldata sigs) external {
        revert("TODO: mint");
    }
}
