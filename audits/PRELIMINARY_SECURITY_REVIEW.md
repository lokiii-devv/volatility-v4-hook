# Volatility Fee Hook — Preliminary Internal Security Review

**Review type:** repository-internal source review and design-risk assessment  
**Review date:** 2027-01-01  
**Status:** preliminary; not an independent audit, certification, or production approval  
**Scope:** `src/VolatilityFeeHook.sol`, `src/VolatilityFeeMath.sol`, tests, and deployment script  
**Excluded:** canonical PoolManager implementation, exact Base Sepolia fork state, routing infrastructure, pool/liquidity provisioning, economic simulations, and any independent review.

## Executive summary

The hook is designed for dynamic-fee Uniswap v4 pools. It records a per-pool EWMA of absolute tick movement after swaps and returns a bounded fee override before swaps. The hook requests afterInitialize, beforeSwap, and afterSwap permissions, and does not request custom accounting deltas.

The metric is a per-swap tick-movement proxy. It is **not** a time-weighted or annualized realized-volatility estimator. Consequently the result depends on swap frequency, transaction ordering, liquidity conditions, and the observation history.

## Findings and residual risks

### HOOK-001 — Per-swap EWMA is sampling-rate dependent and manipulable

- **Severity:** High economic-design risk; not a demonstrated contract exploit.
- **Location:** `_afterSwap()`, `VolatilityFeeMath.nextEwma()`.
- **Observation:** every swap updates the EWMA by the absolute tick movement since the prior swap. Two markets with the same price path but different swap frequency may produce different estimates; an attacker may also influence observed movement through transaction ordering or self-trading.
- **Impact:** the fee can be noisy, gameable, or poorly correlated with realized volatility. A fee surcharge may be triggered by activity that does not represent persistent market risk.
- **Mitigation:** evaluate time-weighted observations, fixed sampling intervals, robust TWAP/volatility estimators, rate limits, and adversarial sandwich/self-trade simulations. Publish empirical comparisons against static fees.
- **Status:** open research issue; central limitation of the prototype.

### HOOK-002 — Hook address and callback permission bits are deployment-critical

- **Severity:** High deployment/configuration risk.
- **Location:** `getHookPermissions()`, `DeployHook.s.sol`.
- **Observation:** Uniswap v4 encodes callback permissions in the low bits of the hook address. The hook constructor validates the address/permission agreement. Deployment must mine using the exact creation code, constructor arguments, and deterministic CREATE2 deployer used on the target chain.
- **Impact:** using the wrong deployer, constructor args, package version, or permission mask can make deployment fail or deploy to an address with incorrect behavior.
- **Mitigation:** keep address mining and deployment in one script; assert the deployed address equals the mined address; verify the address bits and bytecode after deployment. Confirm the deterministic deployer and PoolManager on the target chain.
- **Status:** addressed in deployment script by address assertion; still requires an actual testnet deployment and verification.

### HOOK-003 — Pool initialization and economic integration are not end-to-end tested

- **Severity:** Medium integration risk.
- **Location:** hook callbacks and deployment docs.
- **Observation:** current tests exercise address permission matching, initialization and fee-override callback behavior with a mocked caller, but do not initialize a real PoolManager pool, provide liquidity, route swaps, or test a fork.
- **Impact:** integration assumptions and actual fee behavior remain unverified.
- **Mitigation:** add PoolManager integration tests, Base Sepolia fork tests, pool creation/liquidity scripts, and end-to-end swap tests before claiming a working market deployment.
- **Status:** open integration item.

## Positive observations

- Callback entrypoints are gated by the BaseHook PoolManager-only wrapper.
- Pools are required to use the dynamic-fee flag.
- Observation state is keyed by PoolId, separating pool state.
- Fee surcharge is capped by configured parameters and maximum LP fee constraints.
- The hook does not request custom accounting return-delta permissions.

## CI and static-analysis evidence

The corrected source vendors minimal, MIT-attributed BaseHook, ImmutableState, and HookMiner helpers from the Uniswap v4 repositories under `src/vendor/uniswap-v4/`; Uniswap v4-core is pinned to `v4.0.0`.

GitHub Actions run **#48** for commit `6a089efeca38d22e2567345b5e3959a86add2ace` completed successfully on 2027-01-01. Formatting, compilation with Solidity 0.8.26, unit/fuzz tests, gas-report, Slither, and JSON artifact upload all passed. The tests reported **8 passed, 0 failed**: six arithmetic tests (including 512 fuzz cases across two properties) and two hook callback/address-permission tests.

Workflow: https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53026294623

Slither produced five detector results. The Medium `unused-return` result is a deliberate partial read of PoolManager slot state (only sqrt price and tick are used); the Info `unimplemented-functions` result is a parser false positive for the implemented `getHookPermissions()` override, corroborated by successful compilation and permission tests. Remaining results concern broad upstream compiler pragma ranges and the pinned 0.8.26 build; see [SLITHER_TRIAGE.md](SLITHER_TRIAGE.md).

This is automated CI/static-analysis evidence for the recorded commit only. It is not an independent audit, full PoolManager integration test, or deployment verification.

## Required before production use

1. Complete CI, pin exact Uniswap dependency commits, and run tests on the pinned versions.
2. Add full PoolManager initialization, liquidity, and swap integration tests.
3. Simulate adversarial tick paths, different sampling frequencies, sandwiching, self-trading, and LP outcomes.
4. Establish fee bounds and fallback behavior under unusual states.
5. Obtain an independent audit of the exact release commit.
6. Deploy on a testnet, verify hook address bits, bytecode, PoolManager, and swap behavior.
7. Do not route real liquidity or present returns/security guarantees until empirical and independent review is complete.

## Disclaimer

This is a limited internal review and research-risk assessment, not an independent smart-contract audit, formal verification, or guarantee that the hook is free from vulnerabilities.
