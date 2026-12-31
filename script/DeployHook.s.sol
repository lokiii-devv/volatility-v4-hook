// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script} from "forge-std/Script.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {HookMiner} from "@uniswap/v4-hooks-public/src/utils/HookMiner.sol";
import {VolatilityFeeHook} from "../src/VolatilityFeeHook.sol";

/// @notice Mines a hook address with required permission bits and deploys using the CREATE2 proxy.
contract DeployVolatilityHook is Script {
    address internal constant CREATE2_DEPLOYER = 0x4e59b44847b379578588920ca78fbf26c0b4956c;

    function run() external returns (VolatilityFeeHook hook) {
        uint256 privateKey = vm.envUint("PRIVATE_KEY");
        IPoolManager manager = IPoolManager(vm.envAddress("POOL_MANAGER"));
        uint24 baseFee = uint24(vm.envUint("BASE_FEE_PIPS"));
        uint24 feePerTick = uint24(vm.envUint("FEE_PER_TICK_PIPS"));
        uint24 maxSurcharge = uint24(vm.envUint("MAX_SURCHARGE_PIPS"));
        uint16 alpha = uint16(vm.envUint("EWMA_ALPHA_BPS"));

        uint160 flags = uint160(
            Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG
        );
        bytes memory args = abi.encode(manager, baseFee, feePerTick, maxSurcharge, alpha);
        (address predicted, bytes32 salt) =
            HookMiner.find(CREATE2_DEPLOYER, flags, type(VolatilityFeeHook).creationCode, args);

        vm.startBroadcast(privateKey);
        hook = new VolatilityFeeHook{salt: salt}(manager, baseFee, feePerTick, maxSurcharge, alpha);
        vm.stopBroadcast();

        require(address(hook) == predicted, "hook address mismatch");
    }
}
