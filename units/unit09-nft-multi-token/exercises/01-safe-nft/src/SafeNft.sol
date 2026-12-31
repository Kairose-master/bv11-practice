// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IERC721Receiver {
    function onERC721Received(address operator, address from, uint256 id, bytes calldata data)
        external
        returns (bytes4);
}

/// @title SafeNft — 하나뿐인 물건의 장부 (9단원 01)
contract SafeNft {
    mapping(uint256 => address) internal _ownerOf;
    mapping(address => uint256) public balanceOf;
    mapping(uint256 => address) public getApproved;
    mapping(address => mapping(address => bool)) public isApprovedForAll;

    error NoSuchToken();
    error NotAuthorized();
    error WrongOwner();
    error ZeroAddress();
    error UnsafeReceiver();

    event Transfer(address indexed from, address indexed to, uint256 indexed id);
    event Approval(address indexed owner, address indexed approved, uint256 indexed id);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);

    // ---------- 완성된 함수 ----------

    /// 연습용 발행. 누구나 부를 수 있다.
    function mint(address to, uint256 id) external {
        require(_ownerOf[id] == address(0) && to != address(0), "mint");
        _ownerOf[id] = to;
        balanceOf[to]++;
        emit Transfer(address(0), to, id);
    }

    function ownerOf(uint256 id) public view returns (address owner) {
        owner = _ownerOf[id];
        if (owner == address(0)) revert NoSuchToken();
    }

    // ---------- 채울 함수 ----------

    /// TODO: 물건 하나를 옮길 권한을 준다.
    function approve(address to, uint256 id) external {
        revert("TODO: approve");
    }

    /// (완성되어 있다) 내 물건 전체를 다룰 권한을 준다.
    function setApprovalForAll(address op, bool ok) external {
        isApprovedForAll[msg.sender][op] = ok;
        emit ApprovalForAll(msg.sender, op, ok);
    }

    /// TODO: 물건을 옮긴다. 상대가 받을 수 있는지는 묻지 않는다.
    function transferFrom(address from, address to, uint256 id) public {
        revert("TODO: transferFrom");
    }

    /// TODO: 옮긴 다음 상대가 받을 수 있는지 확인한다.
    function safeTransferFrom(address from, address to, uint256 id, bytes calldata data) external {
        revert("TODO: safeTransferFrom");
    }

    /// TODO: 지원하는 인터페이스인지 답한다.
    function supportsInterface(bytes4 id) external pure returns (bool) {
        revert("TODO: supportsInterface");
    }
}
