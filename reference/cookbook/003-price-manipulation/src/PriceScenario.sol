// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// Cookbook targets for the price-manipulation recipe. Teaching examples only. Never deploy.

/// A constant-product pool (x * y = k) for ETH and a token, with a spot-price reader.
/// The spot price is the pool's current ratio, so a single large trade moves it.
contract SpotPool {
    uint256 public ethReserve;
    uint256 public tokenReserve;

    constructor(uint256 tokenReserve_) payable {
        ethReserve = msg.value;
        tokenReserve = tokenReserve_;
    }

    /// Price of one whole token in wei, read from the current reserves.
    function tokenPriceInWei() external view returns (uint256) {
        return (ethReserve * 1e18) / tokenReserve;
    }

    /// Buy tokens with ETH (constant product, no fee for simplicity).
    function buy() external payable returns (uint256 out) {
        uint256 k = ethReserve * tokenReserve;
        uint256 newEth = ethReserve + msg.value;
        out = tokenReserve - (k / newEth);
        ethReserve = newEth;
        tokenReserve -= out;
    }

    /// Sell tokens back for ETH.
    function sell(uint256 tokens) external returns (uint256 out) {
        uint256 k = ethReserve * tokenReserve;
        uint256 newToken = tokenReserve + tokens;
        out = ethReserve - (k / newToken);
        tokenReserve = newToken;
        ethReserve -= out;
        (bool ok,) = msg.sender.call{value: out}("");
        require(ok, "send failed");
    }
}

/// A vault that pays out a reward sized by the pool's spot price at claim time.
/// Reading an instantaneous spot price is the bug the recipe demonstrates.
contract RewardVault {
    SpotPool public immutable pool;
    bool public claimed;

    constructor(SpotPool pool_) payable {
        pool = pool_;
    }

    /// Pays reward = min(balance, 100 token-equivalents at the current spot price).
    function claim() external {
        require(!claimed, "already claimed");
        claimed = true;
        uint256 reward = 100 * pool.tokenPriceInWei();
        if (reward > address(this).balance) reward = address(this).balance;
        (bool ok,) = msg.sender.call{value: reward}("");
        require(ok, "send failed");
    }
}
