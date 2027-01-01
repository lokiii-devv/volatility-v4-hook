// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Deployers} from "@uniswap/v4-core/test/utils/Deployers.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {StateLibrary} from "@uniswap/v4-core/src/libraries/StateLibrary.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {PoolId} from "@uniswap/v4-core/src/types/PoolId.sol";
import {HookMiner} from "../src/vendor/uniswap-v4/HookMiner.sol";
import {VolatilityFeeHook} from "../src/VolatilityFeeHook.sol";

/// @notice Exercises the hook through the real v4 PoolManager and its test routers.
contract VolatilityFeeHookIntegrationTest is Deployers {
    using StateLibrary for IPoolManager;

    function setUp() public {
        deployFreshManagerAndRouters();
        deployMintAndApprove2Currencies();
    }

    function _deployHook() internal returns (VolatilityFeeHook hook) {
        uint160 flags =
            uint160(Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG);
        bytes memory args = abi.encode(
            manager, uint24(3_000), uint24(100), uint24(10_000), uint16(5_000)
        );
        (, bytes32 salt) =
            HookMiner.find(address(this), flags, type(VolatilityFeeHook).creationCode, args);
        hook = new VolatilityFeeHook{salt: salt}(manager, 3_000, 100, 10_000, 5_000);
    }

    function test_RealPoolManagerInitializesLiquidityAndSwapsThroughHook() public {
        VolatilityFeeHook hook = _deployHook();

        (PoolKey memory dynamicKey, PoolId poolId) = initPoolAndAddLiquidity(
            currency0,
            currency1,
            IHooks(address(hook)),
            LPFeeLibrary.DYNAMIC_FEE_FLAG,
            SQRT_PRICE_1_1
        );

        (int24 initialTick, uint32 initialEwma, bool initialized) = hook.getObservation(poolId);
        assertTrue(initialized);
        assertEq(initialTick, 0);
        assertEq(initialEwma, 0);

        // The real PoolManager invokes beforeSwap and afterSwap. The router settles
        // both token deltas, so this covers the complete pool swap path.
        swap(dynamicKey, true, -1e15, "");

        (int24 lastTick, uint32 ewmaAfterSwap, bool stillInitialized) =
            hook.getObservation(poolId);
        (, int24 managerTick,,) = manager.getSlot0(poolId);

        assertTrue(stillInitialized);
        assertEq(lastTick, managerTick);
        assertGe(ewmaAfterSwap, initialEwma);
    }
    function test_ObservationsAreIsolatedPerPool() public {
        VolatilityFeeHook hook = _deployHook();

        (, PoolId firstPoolId) = initPoolAndAddLiquidity(
            currency0,
            currency1,
            IHooks(address(hook)),
            LPFeeLibrary.DYNAMIC_FEE_FLAG,
            SQRT_PRICE_1_1
        );
        (PoolKey memory secondKey, PoolId secondPoolId) = initPool(
            currency0,
            currency1,
            IHooks(address(hook)),
            LPFeeLibrary.DYNAMIC_FEE_FLAG,
            120,
            SQRT_PRICE_1_1
        );
        modifyLiquidityRouter.modifyLiquidity(secondKey, LIQUIDITY_PARAMS, ZERO_BYTES);

        // A second pool with a different tick spacing has an independent observation.
        assertTrue(PoolId.unwrap(firstPoolId) != PoolId.unwrap(secondPoolId));
        (, uint32 secondInitialEwma, bool secondInitialized) = hook.getObservation(secondPoolId);
        assertTrue(secondInitialized);
        assertEq(secondInitialEwma, 0);

        // Swap only the second pool. Its EWMA may change, but the first pool must remain untouched.
        swap(secondKey, true, -1e15, "");
        (, uint32 firstEwmaAfter, bool firstInitialized) = hook.getObservation(firstPoolId);
        assertTrue(firstInitialized);
        assertEq(firstEwmaAfter, 0);
    }

    function test_FeeOverrideRespondsToObservedMovementAndRemainsCapped() public {
        VolatilityFeeHook hook = _deployHook();
        (PoolKey memory dynamicKey, PoolId poolId) = initPoolAndAddLiquidity(
            currency0,
            currency1,
            IHooks(address(hook)),
            LPFeeLibrary.DYNAMIC_FEE_FLAG,
            SQRT_PRICE_1_1
        );

        swap(dynamicKey, true, -1e15, "");
        (, uint32 ewma, bool initialized) = hook.getObservation(poolId);
        assertTrue(initialized);
        assertGt(ewma, 0);

        IPoolManager.SwapParams memory params = IPoolManager.SwapParams({
            zeroForOne: true,
            amountSpecified: -1,
            sqrtPriceLimitX96: MIN_PRICE_LIMIT
        });
        vm.prank(address(manager));
        (,, uint24 feeOverride) = hook.beforeSwap(address(this), dynamicKey, params, "");

        assertTrue((feeOverride & LPFeeLibrary.OVERRIDE_FEE_FLAG) != 0);
        uint24 feePips = feeOverride & ~LPFeeLibrary.OVERRIDE_FEE_FLAG;
        assertGt(feePips, 3_000);
        assertLe(feePips, 13_000);
    }

}
