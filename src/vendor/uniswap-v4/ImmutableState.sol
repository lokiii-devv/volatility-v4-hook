// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Vendored from Uniswap/v4-periphery src/base/ImmutableState.sol.
// Upstream: https://github.com/Uniswap/v4-periphery
// Copyright (c) Uniswap. Distributed under MIT; see repository LICENSE.
import {IPoolManager} from "@uniswap/v4-core/src/interfaces/IPoolManager.sol";

abstract contract ImmutableState {
    IPoolManager public immutable poolManager;

    error NotPoolManager();

    modifier onlyPoolManager() {
        if (msg.sender != address(poolManager)) revert NotPoolManager();
        _;
    }

    constructor(IPoolManager manager) {
        poolManager = manager;
    }
}
