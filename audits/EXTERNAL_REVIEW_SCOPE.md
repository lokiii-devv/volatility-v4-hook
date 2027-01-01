# Independent Review Scope — Volatility v4 Hook

**Status:** no independent audit has been completed or commissioned. This document is a reviewer brief, not an audit report.

## Review target

Review the exact commit supplied by the repository owner. Initial scope:

- `src/VolatilityFeeHook.sol`
- `src/VolatilityFeeMath.sol`
- Local Uniswap v4 hook/mining utilities under `src/vendor/uniswap-v4/`
- Unit tests and `test/VolatilityFeeHookIntegration.t.sol`
- Deployment script and Base Sepolia workflow

## Required focus areas

1. Hook permission bits, CREATE2 address mining, and deployment address correctness.
2. Real PoolManager callback behavior and dynamic-fee override semantics.
3. Pool initialization, liquidity provisioning, swap settlement, and per-pool state isolation.
4. EWMA arithmetic, tick movement semantics, initialization, and state update ordering.
5. Manipulation through swap frequency, transaction ordering, sandwiching, and MEV.
6. Gas/DoS risks, callback reentrancy assumptions, and behavior under unusual pool states.
7. Model limitations: per-swap tick movement is not time-weighted or annualized realized volatility.

## Expected independent deliverables

- Reviewer identity and relevant Uniswap v4 experience.
- Exact commit hash and files reviewed.
- Methodology, tools/versions, and integration/fork coverage.
- Findings with severity, affected locations, impact, and reproducible proof of concept.
- Remediation recommendations and retest status.
- Explicit limitations and exclusions.
- Signed report or a verifiable public report URL.

Do not describe local PoolManager integration tests, CI, fuzzing, or Slither output as an independent audit. Re-review material changes made after the reviewed commit.
