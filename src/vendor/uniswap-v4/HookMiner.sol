// SPDX-License-Identifier: MIT
pragma solidity ^0.8.21;

// Vendored from Uniswap/v4-hooks-public src/utils/HookMiner.sol.
// Upstream: https://github.com/Uniswap/v4-hooks-public
// Copyright (c) Uniswap. Distributed under MIT; see repository LICENSE.
import {Hooks} from "@uniswap/v4-core/src/libraries/Hooks.sol";

library HookMiner {
    uint160 constant FLAG_MASK = Hooks.ALL_HOOK_MASK;
    uint256 constant MAX_LOOP = 160_444;

    function find(address deployer, uint160 flags, bytes memory creationCode, bytes memory constructorArgs)
        internal view returns (address, bytes32)
    {
        flags = flags & FLAG_MASK;
        bytes memory initCode = abi.encodePacked(creationCode, constructorArgs);
        address candidate;
        for (uint256 salt; salt < MAX_LOOP; ++salt) {
            candidate = computeAddress(deployer, salt, initCode);
            if (uint160(candidate) & FLAG_MASK == flags && candidate.code.length == 0) {
                return (candidate, bytes32(salt));
            }
        }
        revert("HookMiner: could not find salt");
    }

    function computeAddress(address deployer, uint256 salt, bytes memory initCode)
        internal pure returns (address)
    {
        return address(uint160(uint256(keccak256(
            abi.encodePacked(bytes1(0xff), deployer, salt, keccak256(initCode))
        ))));
    }
}
