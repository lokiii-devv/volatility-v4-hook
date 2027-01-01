// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Script} from "forge-std/Script.sol";
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";
import {HookMiner} from "../src/vendor/uniswap-v4/HookMiner.sol";
import {VolatilityFeeHook} from "../src/VolatilityFeeHook.sol";

/// @notice Mines a hook address with required permission bits and deploys using the CREATE2 proxy.
contract DeployVolatilityHook is Script {
    error UnsupportedChain(uint256 actualChainId);

    address internal constant CREATE2_DEPLOYER = 0x4e59b44847b379578588920cA78FbF26c0B4956C;

    error Create2DeployerUnavailable();
    error PoolManagerUnavailable();

    function run() external returns (VolatilityFeeHook hook) {
        if (block.chainid != 84532) revert UnsupportedChain(block.chainid);

        uint256 privateKey = vm.envUint("PRIVATE_KEY");
        IPoolManager manager = IPoolManager(vm.envAddress("POOL_MANAGER"));
        uint24 baseFee = uint24(vm.envUint("BASE_FEE_PIPS"));
        uint24 feePerTick = uint24(vm.envUint("FEE_PER_TICK_PIPS"));
        uint24 maxSurcharge = uint24(vm.envUint("MAX_SURCHARGE_PIPS"));
        uint16 alpha = uint16(vm.envUint("EWMA_ALPHA_BPS"));

        // A hook's mined address is only valid for the CREATE2 deployer used below.
        if (CREATE2_DEPLOYER.code.length == 0) revert Create2DeployerUnavailable();
        if (address(manager).code.length == 0) revert PoolManagerUnavailable();

        uint160 flags = uint160(
            Hooks.AFTER_INITIALIZE_FLAG | Hooks.BEFORE_SWAP_FLAG | Hooks.AFTER_SWAP_FLAG
        );
        bytes memory args = abi.encode(manager, baseFee, feePerTick, maxSurcharge, alpha);
        (address predicted, bytes32 salt) =
            HookMiner.find(CREATE2_DEPLOYER, flags, type(VolatilityFeeHook).creationCode, args);

        vm.broadcast(privateKey);
        hook = new VolatilityFeeHook{salt: salt}(manager, baseFee, feePerTick, maxSurcharge, alpha);

        require(address(hook) == predicted, "hook address mismatch");
    }
}
