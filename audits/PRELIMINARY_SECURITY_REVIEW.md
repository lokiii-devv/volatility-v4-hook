# Volatility Fee Hook — Preliminary Internal Security Review

**Review type:** repository-internal source review and design-risk assessment  
**Review date:** 2027-01-01  
**Status:** preliminary; not an independent audit, certification, or production approval  
**Scope:** `src/VolatilityFeeHook.sol`, `src/VolatilityFeeMath.sol`, local hook/mining helpers, unit tests, real PoolManager integration test, and deployment script  
**Excluded:** Base Sepolia fork state, production routing infrastructure, historical-market economic validation, gas-adjusted LP PnL, and any independent review.

## Executive summary

The hook is designed for dynamic-fee Uniswap v4 pools. It records a per-pool EWMA of absolute tick movement after swaps and returns a bounded fee override before swaps. It requests afterInitialize, beforeSwap, and afterSwap permissions, and does not request custom accounting deltas.

The metric is a per-swap tick-movement proxy. It is **not** a time-weighted or annualized realized-volatility estimator. Consequently the result depends on swap frequency, transaction ordering, liquidity conditions, and observation history.

## Findings and residual risks

### HOOK-001 — Per-swap EWMA is sampling-rate dependent and manipulable

- **Severity:** High economic-design risk; not a demonstrated contract exploit.
- **Location:** `_afterSwap()`, `VolatilityFeeMath.nextEwma()`.
- **Observation:** every swap updates the EWMA by absolute tick movement since the prior swap. Two markets with the same price path but different swap frequency may produce different estimates; an attacker may also influence observed movement through transaction ordering or self-trading.
- **Impact:** the fee can be noisy, gameable, or poorly correlated with realized volatility.
- **Mitigation:** evaluate time-weighted observations, fixed sampling intervals, robust TWAP/volatility estimators, rate limits, and adversarial sandwich/self-trade simulations. Publish empirical comparisons against static fees.
- **Status:** open research issue; central limitation of the prototype.

### HOOK-002 — Hook address and callback permission bits are deployment-critical

- **Severity:** High deployment/configuration risk.
- **Location:** `getHookPermissions()`, `DeployHook.s.sol`.
- **Observation:** Uniswap v4 encodes callback permissions in the low bits of the hook address. Deployment must mine using exact creation code, constructor arguments, and deterministic CREATE2 deployer for the target chain.
- **Impact:** incorrect deployer, constructor args, package version, or permission mask can make deployment fail or deploy to an address with incorrect behavior.
- **Mitigation:** mine and deploy in one script; assert the deployed address equals the mined address; verify address bits and bytecode after deployment; confirm the target chain's CREATE2 deployer and PoolManager.
- **Status:** deployment script includes address assertion; actual testnet deployment and verification remain outstanding.

### HOOK-003 — Real PoolManager integration coverage was previously missing

- **Severity:** Medium integration risk.
- **Location:** callback execution and PoolManager integration.
- **Previous gap:** unit tests only exercised callbacks through a mocked manager address and did not create a real pool, add liquidity, or route a swap.
- **Fix:** `test/VolatilityFeeHookIntegration.t.sol` now uses Uniswap v4-core's real PoolManager and test routers to initialize a dynamic-fee pool, add liquidity, execute a swap, and compare the hook observation with PoolManager state.
- **Evidence:** CI run #72 passed the integration test as part of nine total tests.
- **Residual work:** run a Base Sepolia fork test and later a real testnet pool deployment with verified liquidity and swap transactions.
- **Status:** local EVM integration coverage added; testnet integration remains open.

## Positive observations

- Callback entrypoints are gated by the BaseHook PoolManager-only wrapper.
- Pools are required to use the dynamic-fee flag.
- Observation state is keyed by PoolId, separating pool state.
- Fee surcharge is capped by configured parameters and maximum LP fee constraints.
- The hook does not request custom accounting return-delta permissions.
- Real PoolManager tests exercise initialization, liquidity provision, swap execution, per-pool observation isolation, and a bounded fee increase after observed movement. CI also runs a fixed-range concentrated-liquidity inventory stress model with single-sided range exits and 16 alpha/surcharge sensitivity combinations.

## CI and static-analysis evidence

The project pins Uniswap v4-core to `v4.0.0` and compiles with Solidity 0.8.26.

GitHub Actions main-branch [run #53158029716](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53158029716) completed successfully on 2027-01-01. It passed compilation, **15 Foundry unit/fuzz/integration tests**, four Python model checks, gas reporting, Slither, the severity gate, and JSON artifact upload. The three PoolManager integration tests cover swap execution, per-pool observation isolation, and bounded fee response after observed tick movement.

Slither analyzed 26 contracts with 102 detectors and reported five result entries; the configured severity gate passed with no untriaged High/Medium finding. The `unused-return` notice is a deliberate partial read of PoolManager slot state (the hook uses only sqrt price and tick). The `unimplemented-functions` result is a known false positive for the implemented `getHookPermissions()` override. Other results concern broad upstream compiler pragma ranges and compiler-version metadata. See [SLITHER_TRIAGE.md](SLITHER_TRIAGE.md) for details.

This is automated CI/static-analysis and local integration evidence for the recorded commit only. It is not an independent audit, Base Sepolia deployment, mainnet fork test, or proof of economic safety.

## Required before production use

1. Run Base Sepolia fork tests and pin exact dependency commits.
2. Simulate adversarial tick paths, different sampling frequencies, sandwiching, self-trading, and LP outcomes.
3. Establish fee bounds and fallback behavior under unusual states.
4. Obtain an independent audit of the exact release commit.
5. Deploy on a testnet, verify hook address bits, bytecode, PoolManager, and actual swap behavior.
6. Do not route real liquidity or present returns/security guarantees until empirical and independent review is complete.

## Disclaimer

This is a limited internal review and research-risk assessment, not an independent smart-contract audit, formal verification, or guarantee that the hook is free from vulnerabilities.
