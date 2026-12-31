// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

/// @notice Pure arithmetic used by the hook; tick movement is a per-swap proxy, not annualized volatility.
library VolatilityFeeMath {
    uint256 internal constant BPS = 10_000;
    uint24 internal constant MAX_LP_FEE = 1_000_000;

    error InvalidAlpha();
    error FeeConfigurationTooHigh();

    function nextEwma(uint32 previous, uint24 absoluteTickDelta, uint16 alphaBps)
        internal
        pure
        returns (uint32)
    {
        if (alphaBps == 0 || alphaBps > BPS) revert InvalidAlpha();
        uint256 weighted = uint256(previous) * (BPS - alphaBps)
            + uint256(absoluteTickDelta) * alphaBps;
        return uint32(weighted / BPS);
    }

    function feePips(
        uint24 baseFeePips,
        uint24 feePerTickPips,
        uint24 maxSurchargePips,
        uint32 ewmaAbsTickDelta
    ) internal pure returns (uint24 fee) {
        if (uint256(baseFeePips) + maxSurchargePips > MAX_LP_FEE) {
            revert FeeConfigurationTooHigh();
        }
        uint256 surcharge = uint256(ewmaAbsTickDelta) * feePerTickPips;
        if (surcharge > maxSurchargePips) surcharge = maxSurchargePips;
        return uint24(uint256(baseFeePips) + surcharge);
    }

    function absTickDelta(int24 a, int24 b) internal pure returns (uint24) {
        int256 delta = int256(a) - int256(b);
        if (delta < 0) delta = -delta;
        return uint24(uint256(delta));
    }
}
