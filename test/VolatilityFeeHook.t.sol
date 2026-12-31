// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Test} from "forge-std/Test.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {LPFeeLibrary} from "@uniswap/v4-core/src/libraries/LPFeeLibrary.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {IHooks} from "@uniswap/v4-core/src/interfaces/IHooks.sol";
import {PoolKey} from "@uniswap/v4-core/src/types/PoolKey.sol";
import {Currency} from "@uniswap/v4-core/src/types/Currency.sol";
import {PoolOperation} from "@uniswap/v4-core/src/types/PoolOperation.sol";
import {HookMiner} from "@uniswap/v4-periphery/src/utils/HookMiner.sol";
import {VolatilityFeeHook} from "../src/VolatilityFeeHook.sol";

contract VolatilityFeeHookTest is Test {
    address internal constant MANAGER = address(0xBEEF);

    function _deploy() internal returns (VolatilityFeeHook hook) {
        uint160 flags = uint160(
            Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG
        );
        bytes memory args = abi.encode(
            IPoolManager(MANAGER), uint24(3_000), uint24(100), uint24(10_000), uint16(5_000)
        );
        (, bytes32 salt) = HookMiner.find(address(this), flags, type(VolatilityFeeHook).creationCode, args);
        hook = new VolatilityFeeHook{salt: salt}(
            IPoolManager(MANAGER), 3_000, 100, 10_000, 5_000
        );
    }

    function _key(VolatilityFeeHook hook) internal pure returns (PoolKey memory) {
        return PoolKey({
            currency0: Currency.wrap(address(1)),
            currency1: Currency.wrap(address(2)),
            fee: LPFeeLibrary.DYNAMIC_FEE_FLAG,
            tickSpacing: 60,
            hooks: IHooks(address(hook))
        });
    }

    function test_HookAddressMatchesDeclaredPermissionsAndOverridesDynamicFee() public {
        VolatilityFeeHook hook = _deploy();
        PoolKey memory key = _key(hook);

        vm.prank(MANAGER);
        hook.afterInitialize(address(this), key, uint160(1 << 96), 0);

        PoolOperation.SwapParams memory params = PoolOperation.SwapParams({
            zeroForOne: true,
            amountSpecified: -1,
            sqrtPriceLimitX96: uint160(1 << 96) - 1
        });

        vm.prank(MANAGER);
        (bytes4 selector,, uint24 feeOverride) = hook.beforeSwap(address(this), key, params, "");
        assertEq(selector, hook.beforeSwap.selector);
        assertEq(feeOverride, 3_000 | LPFeeLibrary.OVERRIDE_FEE_FLAG);
    }

    function test_HookRejectsNonDynamicFeePool() public {
        VolatilityFeeHook hook = _deploy();
        PoolKey memory key = _key(hook);
        key.fee = 3_000;

        vm.prank(MANAGER);
        vm.expectRevert(VolatilityFeeHook.DynamicFeePoolRequired.selector);
        hook.afterInitialize(address(this), key, uint160(1 << 96), 0);
    }
}
