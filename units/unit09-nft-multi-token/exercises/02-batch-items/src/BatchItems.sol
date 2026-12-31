// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC1155Receiver {
    function onERC1155Received(address operator, address from, uint256 id, uint256 amount, bytes calldata data)
        external
        returns (bytes4);
    function onERC1155BatchReceived(
        address operator,
        address from,
        uint256[] calldata ids,
        uint256[] calldata amounts,
        bytes calldata data
    ) external returns (bytes4);
}

/// @title BatchItems — 종류마다 수량이 있는 장부 (9단원 02)
contract BatchItems {
    /// 번호 → 주소 → 수량
    mapping(uint256 => mapping(address => uint256)) internal _balance;
    mapping(address => mapping(address => bool)) public isApprovedForAll;

    error LengthMismatch();
    error NotAuthorized();
    error ZeroAddress();
    error InsufficientBalance(uint256 id);
    error UnsafeReceiver();

    event TransferSingle(
        address indexed operator, address indexed from, address indexed to, uint256 id, uint256 amount
    );
    event TransferBatch(
        address indexed operator, address indexed from, address indexed to, uint256[] ids, uint256[] amounts
    );
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

    // ---------- 완성된 함수 ----------

    /// 연습용 발행. 누구나 부를 수 있다.
    function mint(address to, uint256 id, uint256 amount) external {
        _balance[id][to] += amount;
        emit TransferSingle(msg.sender, address(0), to, id, amount);
    }

    function balanceOf(address owner, uint256 id) public view returns (uint256) {
        return _balance[id][owner];
    }

    function setApprovalForAll(address op, bool ok) external {
        isApprovedForAll[msg.sender][op] = ok;
        emit ApprovalForAll(msg.sender, op, ok);
    }

    // ---------- 채울 함수 ----------

    /// TODO: 여러 사람의 여러 번호 수량을 한 번에 읽는다.
    function balanceOfBatch(address[] calldata owners, uint256[] calldata ids)
        external
        view
        returns (uint256[] memory out)
    {
        revert("TODO: balanceOfBatch");
    }

    /// TODO: 한 종류를 옮긴다.
    function safeTransferFrom(address from, address to, uint256 id, uint256 amount, bytes calldata data) external {
        revert("TODO: safeTransferFrom");
    }

    /// TODO: 여러 종류를 한 번에 옮긴다.
    function safeBatchTransferFrom(
        address from,
        address to,
        uint256[] calldata ids,
        uint256[] calldata amounts,
        bytes calldata data
    ) external {
        revert("TODO: safeBatchTransferFrom");
    }

    /// TODO: 지원하는 인터페이스인지 답한다.
    function supportsInterface(bytes4 id) external pure returns (bool) {
        revert("TODO: supportsInterface");
    }
}
