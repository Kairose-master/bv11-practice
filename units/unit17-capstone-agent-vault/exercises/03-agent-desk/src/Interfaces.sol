// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// 캡스톤의 부품들이 서로를 부르는 방법. 바꾸지 않는다.

interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
}

interface ICapVault {
    function token() external view returns (IERC20);
    /// 창구가 amount 를 가져간다.
    function pull(uint256 amount) external;
    /// 원금 principal 에 대해 returned 가 돌아왔다고 알린다. 금고가 창구에서 returned 를 가져간다.
    function settle(uint256 principal, uint256 returned) external;
}

interface IPolicyGuard {
    /// 이 이동이 정책 안인지 확인하고 한도를 쓴다. 밖이면 되돌린다.
    function consume(address agent, address venue, uint256 amount) external;
}

interface IVenue {
    /// 호출자에게서 amount 를 가져간다.
    function enter(uint256 amount) external;
    /// 호출자가 넣은 원금 principal 을 정리해 토큰을 돌려보낸다. 돌려주는 값은 운용처의 주장이다.
    function exit(uint256 principal) external returns (uint256 claimed);
}
