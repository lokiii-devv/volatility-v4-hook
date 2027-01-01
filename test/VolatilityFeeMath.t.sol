// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {VolatilityFeeMath} from "../src/VolatilityFeeMath.sol";

contract VolatilityFeeMathTest is Test {
    function test_EwmaUsesConfiguredAlpha() public pure {
        assertEq(VolatilityFeeMath.nextEwma(100, 300, 5_000), 200);
    }

    function test_EwmaAtFullAlphaUsesCurrentObservation() public pure {
        assertEq(VolatilityFeeMath.nextEwma(type(uint32).max, 42, 10_000), 42);
    }

    function test_SameNetTickMovementDependsOnSwapSamplingFrequency() public pure {
        // A single 100-tick observation and ten consecutive 10-tick observations
        // describe the same monotonic net movement, but per-swap EWMA weights differ.
        uint32 oneObservation = VolatilityFeeMath.nextEwma(0, 100, 5_000);
        uint32 tenObservations;
        for (uint256 i; i < 10; ++i) {
            tenObservations = VolatilityFeeMath.nextEwma(tenObservations, 10, 5_000);
        }

        assertEq(oneObservation, 50);
        assertEq(tenObservations, 9);
        assertNotEq(oneObservation, tenObservations);
    }

    function test_AbsoluteTickDeltaHandlesBothDirections() public pure {
        assertEq(VolatilityFeeMath.absTickDelta(-100, 100), 200);
        assertEq(VolatilityFeeMath.absTickDelta(100, -100), 200);
    }

    function test_AbsoluteTickDeltaAtInt24BoundsDoesNotOverflow() public pure {
        assertEq(
            VolatilityFeeMath.absTickDelta(type(int24).min, type(int24).max),
            type(uint24).max
        );
    }

    function test_FeeSurchargeIsCapped() public pure {
        uint24 fee = VolatilityFeeMath.feePips(3_000, 100, 10_000, 1_000);
        assertEq(fee, 13_000);
        assertLe(fee, 13_000);
    }

    function test_MaximumConfiguredSurchargeCapsMaximumInput() public pure {
        uint24 fee = VolatilityFeeMath.feePips(
            999_999, type(uint24).max, 1, type(uint32).max
        );
        assertEq(fee, 1_000_000);
    }

    function testFuzz_EwmaStaysBetweenInputs(uint32 previous, uint24 delta, uint16 alpha) public {
        alpha = uint16(bound(alpha, 1, 10_000));
        uint32 next = VolatilityFeeMath.nextEwma(previous, delta, alpha);
        assertLe(next, previous > delta ? previous : delta);
        assertGe(next, previous < delta ? previous : delta);
    }

    function testFuzz_FeeNeverExceedsConfiguredCap(
        uint24 baseFee,
        uint24 perTick,
        uint24 maxSurcharge,
        uint32 ewma
    ) public {
        baseFee = uint24(bound(baseFee, 0, 1_000_000));
        maxSurcharge = uint24(bound(maxSurcharge, 0, 1_000_000 - baseFee));
        uint24 fee = VolatilityFeeMath.feePips(baseFee, perTick, maxSurcharge, ewma);
        assertLe(fee, baseFee + maxSurcharge);
    }

    function callNextEwma(uint32 previous, uint24 delta, uint16 alpha)
        external
        pure
        returns (uint32)
    {
        return VolatilityFeeMath.nextEwma(previous, delta, alpha);
    }

    function callFeePips(
        uint24 baseFee,
        uint24 perTick,
        uint24 maxSurcharge,
        uint32 ewma
    ) external pure returns (uint24) {
        return VolatilityFeeMath.feePips(baseFee, perTick, maxSurcharge, ewma);
    }

    function test_RevertsOnZeroAlpha() public {
        vm.expectRevert(VolatilityFeeMath.InvalidAlpha.selector);
        this.callNextEwma(1, 2, 0);
    }

    function test_RevertsWhenBaseFeePlusMaxSurchargeExceedsProtocolMax() public {
        vm.expectRevert(VolatilityFeeMath.FeeConfigurationTooHigh.selector);
        this.callFeePips(1_000_000, 1, 1, 100);
    }
}
