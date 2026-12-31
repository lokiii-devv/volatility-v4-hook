// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHook} from "@uniswap/v4-hooks-public/src/base/BaseHook.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {PoolId, PoolIdLibrary} from "@uniswap/v4-core/src/types/PoolId.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {BeforeSwapDelta, BeforeSwapDeltaLibrary} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {SwapParams} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {VolatilityFeeMath} from "./VolatilityFeeMath.sol";

/// @title VolatilityFeeHook
/// @notice Research hook: overrides dynamic LP fees using EWMA of per-swap absolute tick movement.
/// @dev Not a time-weighted volatility oracle. Pools must be initialized with a dynamic fee.
contract VolatilityFeeHook is BaseHook {
    using PoolIdLibrary for PoolKey;
    using StateLibrary for IPoolManager;

    struct Observation {
        int24 lastTick;
        uint32 ewmaAbsTickDelta;
        bool initialized;
    }

    uint24 public immutable baseFeePips;
    uint24 public immutable feePerTickPips;
    uint24 public immutable maxSurchargePips;
    uint16 public immutable alphaBps;

    mapping(PoolId id => Observation observation) private observations;

    error InvalidConfiguration();
    error DynamicFeePoolRequired();
    error PoolNotInitialized();

    event VolatilityUpdated(PoolId indexed poolId, int24 tick, uint32 ewmaAbsTickDelta);

    constructor(
        IPoolManager manager,
        uint24 baseFeePips_,
        uint24 feePerTickPips_,
        uint24 maxSurchargePips_,
        uint16 alphaBps_
    ) BaseHook(manager) {
        if (
            uint256(baseFeePips_) + maxSurchargePips_ > LPFeeLibrary.MAX_LP_FEE
                || alphaBps_ == 0 || alphaBps_ > 10_000
        ) revert InvalidConfiguration();
        baseFeePips = baseFeePips_;
        feePerTickPips = feePerTickPips_;
        maxSurchargePips = maxSurchargePips_;
        alphaBps = alphaBps_;
    }

    function getHookPermissions()
        public
        pure
        override
        returns (Hooks.Permissions memory)
    {
        return Hooks.Permissions({
            beforeInitialize: false,
            afterInitialize: true,
            beforeAddLiquidity: false,
            afterAddLiquidity: false,
            beforeRemoveLiquidity: false,
            afterRemoveLiquidity: false,
            beforeSwap: true,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    function _afterInitialize(address, PoolKey calldata key, uint160, int24 tick)
        internal
        override
        returns (bytes4)
    {
        if (key.fee != LPFeeLibrary.DYNAMIC_FEE_FLAG) revert DynamicFeePoolRequired();
        Observation storage observation = observations[key.toId()];
        observation.lastTick = tick;
        observation.initialized = true;
        return BaseHook.afterInitialize.selector;
    }

    function _beforeSwap(address, PoolKey calldata key, SwapParams calldata, bytes calldata)
        internal
        override
        returns (bytes4, BeforeSwapDelta, uint24)
    {
        if (key.fee != LPFeeLibrary.DYNAMIC_FEE_FLAG) revert DynamicFeePoolRequired();
        Observation storage observation = observations[key.toId()];
        if (!observation.initialized) revert PoolNotInitialized();

        uint24 fee = VolatilityFeeMath.feePips(
            baseFeePips,
            feePerTickPips,
            maxSurchargePips,
            observation.ewmaAbsTickDelta
        );

        return (
            BaseHook.beforeSwap.selector,
            BeforeSwapDeltaLibrary.ZERO_DELTA,
            fee | LPFeeLibrary.OVERRIDE_FEE_FLAG
        );
    }

    function _afterSwap(
        address,
        PoolKey calldata key,
        SwapParams calldata,
        BalanceDelta,
        bytes calldata
    ) internal override returns (bytes4, int128) {
        PoolId id = key.toId();
        Observation storage observation = observations[id];
        if (!observation.initialized) revert PoolNotInitialized();

        (uint160 sqrtPriceX96, int24 currentTick,,) = poolManager.getSlot0(id);
        if (sqrtPriceX96 == 0) revert PoolNotInitialized();

        uint24 movement = VolatilityFeeMath.absTickDelta(currentTick, observation.lastTick);
        observation.ewmaAbsTickDelta =
            VolatilityFeeMath.nextEwma(observation.ewmaAbsTickDelta, movement, alphaBps);
        observation.lastTick = currentTick;

        emit VolatilityUpdated(id, currentTick, observation.ewmaAbsTickDelta);
        return (BaseHook.afterSwap.selector, 0);
    }

    function getObservation(PoolId id)
        external
        view
        returns (int24 lastTick, uint32 ewmaAbsTickDelta, bool initialized)
    {
        Observation storage observation = observations[id];
        return (observation.lastTick, observation.ewmaAbsTickDelta, observation.initialized);
    }
}
