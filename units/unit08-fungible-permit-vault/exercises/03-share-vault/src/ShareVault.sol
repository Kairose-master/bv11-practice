// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Asset} from "./Asset.sol";

/// @title ShareVault — 몫을 주는 금고 (8단원 03)
contract ShareVault {
    uint256 public constant VIRTUAL_SHARES = 1_000;
    uint256 public constant VIRTUAL_ASSETS = 1;

    Asset public immutable asset;
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;

    error ZeroShares();
    error NotEnoughShares();

    constructor(Asset asset_) {
        asset = asset_;
    }

    /// 금고가 가진 자산. 완성되어 있다.
    function totalAssets() public view returns (uint256) {
        return asset.balanceOf(address(this));
    }

    /// TODO: 자산을 몫으로 바꾼 값.
    function toShares(uint256 assets, bool roundUp) public view returns (uint256) {
        revert("TODO: toShares");
    }

    /// TODO: 몫을 자산으로 바꾼 값.
    function toAssets(uint256 shares, bool roundUp) public view returns (uint256) {
        revert("TODO: toAssets");
    }

    /// TODO: 자산을 넣고 몫을 받는다.
    function deposit(uint256 assets) external returns (uint256 shares) {
        revert("TODO: deposit");
    }

    /// TODO: 몫을 정하고 필요한 자산을 낸다.
    function mint(uint256 shares) external returns (uint256 assets) {
        revert("TODO: mint");
    }

    /// TODO: 자산을 정하고 필요한 몫을 없앤다.
    function withdraw(uint256 assets) external returns (uint256 shares) {
        revert("TODO: withdraw");
    }

    /// TODO: 몫을 없애고 자산을 받는다.
    function redeem(uint256 shares) external returns (uint256 assets) {
        revert("TODO: redeem");
    }
}
