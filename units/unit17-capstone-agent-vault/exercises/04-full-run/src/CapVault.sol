// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "./Interfaces.sol";

/// @title CapVault — 창구가 있는 금고 (캡스톤 01)
contract CapVault {
    uint256 internal constant BPS = 10_000;

    IERC20 public immutable token;
    address public immutable deployer;
    /// 총자산 가운데 금고에 남겨야 하는 비율 (10,000 = 100%)
    uint256 public immutable reserveBps;

    address public desk;
    uint256 public idle;
    uint256 public deployed;
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;

    error NotDeployer();
    error DeskAlreadySet();
    error ZeroShares();
    error ZeroAssets();
    error NotEnoughShares();
    error NotEnoughIdle();
    error NotDesk();
    error ReserveBroken();
    error BadPrincipal();

    event Deposited(address indexed from, uint256 assets, uint256 shares);
    event Redeemed(address indexed to, uint256 assets, uint256 shares);
    event Pulled(uint256 amount);
    event Settled(uint256 principal, uint256 returned);

    constructor(IERC20 token_, uint256 reserveBps_) {
        require(reserveBps_ <= BPS);
        token = token_;
        reserveBps = reserveBps_;
        deployer = msg.sender;
    }

    function setDesk(address desk_) external {
        if (msg.sender != deployer) revert NotDeployer();
        if (desk != address(0)) revert DeskAlreadySet();
        desk = desk_;
    }

    /// TODO: 금고 안의 돈과 나가 있는 원금의 합.
    function totalAssets() public view returns (uint256) {
        revert("TODO: totalAssets");
    }

    /// TODO: 토큰을 맡기고 지분을 받는다.
    function deposit(uint256 assets) external returns (uint256 shares) {
        revert("TODO: deposit");
    }

    /// TODO: 지분을 없애고 토큰을 찾는다.
    function redeem(uint256 shares) external returns (uint256 assets) {
        revert("TODO: redeem");
    }

    /// TODO: 최소 보유분을 남기고 창구에 내준다.
    function pull(uint256 amount) external {
        revert("TODO: pull");
    }

    /// TODO: 원금을 정리하고 돌아온 만큼 장부에 더한다.
    function settle(uint256 principal, uint256 returned) external {
        revert("TODO: settle");
    }
}
