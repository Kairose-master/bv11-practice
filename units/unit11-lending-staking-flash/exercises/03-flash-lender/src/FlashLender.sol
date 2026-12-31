// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IFlashBorrower {
    function onFlashLoan(address initiator, uint256 amount, uint256 fee, bytes calldata data)
        external
        payable
        returns (bytes32);
}

/// @title FlashLender — 한 거래 안에서 갚는 ETH 대출 (11단원 03)
contract FlashLender {
    bytes32 public constant MAGIC = keccak256("bv11.flash.ok");
    uint256 public constant FEE_BPS = 9;

    mapping(address => uint256) public depositOf;
    uint256 public totalDeposits;
    uint256 public feesEarned;
    bool public locked;

    error Locked();
    error TooMuch();
    error SendFailed();
    error BadAmount();
    error BadCallback();
    error NotRepaid();

    /// 갚는 길. 완성되어 있다.
    receive() external payable {}

    /// TODO: 수수료. 올림한다.
    function feeFor(uint256 amount) public pure returns (uint256) {
        revert("TODO: feeFor");
    }

    /// TODO: 예치한다. 대출 중에는 받지 않는다.
    function deposit() external payable {
        revert("TODO: deposit");
    }

    /// TODO: 예치한 것을 찾는다. 대출 중에는 내주지 않는다.
    function withdraw(uint256 amount) external {
        revert("TODO: withdraw");
    }

    /// TODO: 빌려주고, 콜백이 끝난 뒤 돌려받았는지 확인한다.
    function flash(IFlashBorrower receiver, uint256 amount, bytes calldata data) external {
        revert("TODO: flash");
    }
}
