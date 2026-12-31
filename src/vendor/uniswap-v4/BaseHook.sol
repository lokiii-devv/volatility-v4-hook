// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Vendored from Uniswap/v4-hooks-public src/base/BaseHook.sol.
// Upstream: https://github.com/Uniswap/v4-hooks-public
// Copyright (c) Uniswap. Distributed under MIT; see repository LICENSE.
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {BalanceDelta} from "@uniswap/v4-core/src/types/BalanceDelta.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {BeforeSwapDelta} from "@uniswap/v4-core/src/types/BeforeSwapDelta.sol";
import {ImmutableState} from "./ImmutableState.sol";

/// @title Base Hook
/// @notice Minimal upstream BaseHook wrapper used to validate permissions and gate callbacks.
abstract contract BaseHook is IHooks, ImmutableState {
    error HookNotImplemented();

    constructor(IPoolManager manager) ImmutableState(manager) {
        validateHookAddress(this);
    }

    function getHookPermissions() public pure virtual returns (Hooks.Permissions memory);

    function validateHookAddress(BaseHook hook) internal pure virtual {
        Hooks.validateHookPermissions(hook, getHookPermissions());
    }

    function beforeInitialize(address sender, PoolKey calldata key, uint160 sqrtPriceX96)
        external onlyPoolManager returns (bytes4)
    {
        return _beforeInitialize(sender, key, sqrtPriceX96);
    }
    function _beforeInitialize(address, PoolKey calldata, uint160) internal virtual returns (bytes4) {
        revert HookNotImplemented();
    }

    function afterInitialize(address sender, PoolKey calldata key, uint160 sqrtPriceX96, int24 tick)
        external onlyPoolManager returns (bytes4)
    {
        return _afterInitialize(sender, key, sqrtPriceX96, tick);
    }
    function _afterInitialize(address, PoolKey calldata, uint160, int24) internal virtual returns (bytes4) {
        revert HookNotImplemented();
    }

    function beforeAddLiquidity(
        address sender, PoolKey calldata key, IPoolManager.IPoolManager.ModifyLiquidityParams calldata params, bytes calldata data
    ) external onlyPoolManager returns (bytes4) {
        return _beforeAddLiquidity(sender, key, params, data);
    }
    function _beforeAddLiquidity(address, PoolKey calldata, IPoolManager.IPoolManager.ModifyLiquidityParams calldata, bytes calldata)
        internal virtual returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function beforeRemoveLiquidity(
        address sender, PoolKey calldata key, IPoolManager.ModifyLiquidityParams calldata params, bytes calldata data
    ) external onlyPoolManager returns (bytes4) {
        return _beforeRemoveLiquidity(sender, key, params, data);
    }
    function _beforeRemoveLiquidity(address, PoolKey calldata, IPoolManager.ModifyLiquidityParams calldata, bytes calldata)
        internal virtual returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterAddLiquidity(
        address sender, PoolKey calldata key, IPoolManager.ModifyLiquidityParams calldata params,
        BalanceDelta delta, BalanceDelta feesAccrued, bytes calldata data
    ) external onlyPoolManager returns (bytes4, BalanceDelta) {
        return _afterAddLiquidity(sender, key, params, delta, feesAccrued, data);
    }
    function _afterAddLiquidity(
        address, PoolKey calldata, IPoolManager.IPoolManager.ModifyLiquidityParams calldata, BalanceDelta,
        BalanceDelta, bytes calldata
    ) internal virtual returns (bytes4, BalanceDelta) {
        revert HookNotImplemented();
    }

    function afterRemoveLiquidity(
        address sender, PoolKey calldata key, IPoolManager.ModifyLiquidityParams calldata params,
        BalanceDelta delta, BalanceDelta feesAccrued, bytes calldata data
    ) external onlyPoolManager returns (bytes4, BalanceDelta) {
        return _afterRemoveLiquidity(sender, key, params, delta, feesAccrued, data);
    }
    function _afterRemoveLiquidity(
        address, PoolKey calldata, IPoolManager.ModifyLiquidityParams calldata, BalanceDelta,
        BalanceDelta, bytes calldata
    ) internal virtual returns (bytes4, BalanceDelta) {
        revert HookNotImplemented();
    }

    function beforeSwap(address sender, PoolKey calldata key, IPoolManager.IPoolManager.SwapParams calldata params, bytes calldata data)
        external onlyPoolManager returns (bytes4, BeforeSwapDelta, uint24)
    {
        return _beforeSwap(sender, key, params, data);
    }
    function _beforeSwap(address, PoolKey calldata, IPoolManager.IPoolManager.SwapParams calldata, bytes calldata)
        internal virtual returns (bytes4, BeforeSwapDelta, uint24)
    {
        revert HookNotImplemented();
    }

    function afterSwap(
        address sender, PoolKey calldata key, IPoolManager.SwapParams calldata params, BalanceDelta delta, bytes calldata data
    ) external onlyPoolManager returns (bytes4, int128) {
        return _afterSwap(sender, key, params, delta, data);
    }
    function _afterSwap(address, PoolKey calldata, IPoolManager.SwapParams calldata, BalanceDelta, bytes calldata)
        internal virtual returns (bytes4, int128)
    {
        revert HookNotImplemented();
    }

    function beforeDonate(
        address sender, PoolKey calldata key, uint256 amount0, uint256 amount1, bytes calldata data
    ) external onlyPoolManager returns (bytes4) {
        return _beforeDonate(sender, key, amount0, amount1, data);
    }
    function _beforeDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        internal virtual returns (bytes4)
    {
        revert HookNotImplemented();
    }

    function afterDonate(
        address sender, PoolKey calldata key, uint256 amount0, uint256 amount1, bytes calldata data
    ) external onlyPoolManager returns (bytes4) {
        return _afterDonate(sender, key, amount0, amount1, data);
    }
    function _afterDonate(address, PoolKey calldata, uint256, uint256, bytes calldata)
        internal virtual returns (bytes4)
    {
        revert HookNotImplemented();
    }
}
