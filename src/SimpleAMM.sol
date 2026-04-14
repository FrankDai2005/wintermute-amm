// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title SimpleAMM - A minimal constant-product AMM (x * y = k)
/// @author FrankDai2005
/// @notice Built as part of Wintermute DeFi internship application
contract SimpleAMM {
    // Token balances in the pool
    uint256 public reserveA;
    uint256 public reserveB;
    
    // Track liquidity provider shares
    uint256 public totalShares;
    mapping(address => uint256) public shares;

    event LiquidityAdded(address indexed provider, uint256 amountA, uint256 amountB, uint256 sharesMinted);
    event LiquidityRemoved(address indexed provider, uint256 amountA, uint256 amountB, uint256 sharesBurned);
    event Swap(address indexed trader, bool aToB, uint256 amountIn, uint256 amountOut);

    /// @notice Add liquidity to the pool
    /// @param amountA Amount of token A to deposit
    /// @param amountB Amount of token B to deposit
    function addLiquidity(uint256 amountA, uint256 amountB) external {
        require(amountA > 0 && amountB > 0, "Amounts must be > 0");

        uint256 newShares;
        if (totalShares == 0) {
            // First deposit: shares = sqrt(amountA * amountB)
            newShares = sqrt(amountA * amountB);
        } else {
            // Subsequent deposits: proportional to existing pool
            uint256 shareA = (amountA * totalShares) / reserveA;
            uint256 shareB = (amountB * totalShares) / reserveB;
            newShares = shareA < shareB ? shareA : shareB;
        }

        require(newShares > 0, "Shares must be > 0");

        reserveA += amountA;
        reserveB += amountB;
        totalShares += newShares;
        shares[msg.sender] += newShares;

        emit LiquidityAdded(msg.sender, amountA, amountB, newShares);
    }

    /// @notice Remove liquidity from the pool
    /// @param sharesToBurn Number of shares to redeem
    function removeLiquidity(uint256 sharesToBurn) external {
        require(sharesToBurn > 0 && sharesToBurn <= shares[msg.sender], "Invalid shares");

        uint256 amountA = (sharesToBurn * reserveA) / totalShares;
        uint256 amountB = (sharesToBurn * reserveB) / totalShares;

        shares[msg.sender] -= sharesToBurn;
        totalShares -= sharesToBurn;
        reserveA -= amountA;
        reserveB -= amountB;

        emit LiquidityRemoved(msg.sender, amountA, amountB, sharesToBurn);
    }

    /// @notice Swap tokens using constant product formula (x * y = k)
    /// @param aToB True = swap A for B, False = swap B for A
    /// @param amountIn Amount of input token
    /// @return amountOut Amount of output token received
    function swap(bool aToB, uint256 amountIn) external returns (uint256 amountOut) {
        require(amountIn > 0, "Amount must be > 0");
        require(reserveA > 0 && reserveB > 0, "Pool is empty");

        // 0.3% fee (same as Uniswap V2)
        uint256 amountInWithFee = amountIn * 997;

        if (aToB) {
            // dy = (y * dx_fee) / (x * 1000 + dx_fee)
            amountOut = (reserveB * amountInWithFee) / (reserveA * 1000 + amountInWithFee);
            reserveA += amountIn;
            reserveB -= amountOut;
        } else {
            amountOut = (reserveA * amountInWithFee) / (reserveB * 1000 + amountInWithFee);
            reserveB += amountIn;
            reserveA -= amountOut;
        }

        require(amountOut > 0, "Insufficient output");
        emit Swap(msg.sender, aToB, amountIn, amountOut);
    }

    /// @notice Get a swap quote without executing
    /// @param aToB Direction of swap
    /// @param amountIn Input amount
    /// @return amountOut Expected output amount
    function getQuote(bool aToB, uint256 amountIn) external view returns (uint256 amountOut) {
        require(reserveA > 0 && reserveB > 0, "Pool is empty");
        uint256 amountInWithFee = amountIn * 997;
        if (aToB) {
            amountOut = (reserveB * amountInWithFee) / (reserveA * 1000 + amountInWithFee);
        } else {
            amountOut = (reserveA * amountInWithFee) / (reserveB * 1000 + amountInWithFee);
        }
    }

    /// @notice Get current pool price (reserveB / reserveA)
    function getPrice() external view returns (uint256 priceNumerator, uint256 priceDenominator) {
        return (reserveB, reserveA);
    }

    /// @dev Integer square root using Babylonian method
    function sqrt(uint256 x) internal pure returns (uint256) {
        if (x == 0) return 0;
        uint256 z = (x + 1) / 2;
        uint256 y = x;
        while (z < y) {
            y = z;
            z = (x / z + z) / 2;
        }
        return y;
    }
}
