# Volatility v4 Hook

A Uniswap v4 hook research project exploring volatility-aware swap fees and market-quality incentives using on-chain state.

> **Portfolio positioning:** Uniswap v4 hook research focused on volatility-aware fees and market-quality incentives. Independent audit and Base Sepolia deployment are planned milestones, not completed claims. Experimental; not suitable for production use.

## Research question

Can a hook use a bounded estimate of recent price movement to adjust swap fees predictably, while avoiding unsafe state updates, manipulation incentives, and excessive gas overhead?

## Proposed architecture

```mermaid
flowchart TD
  S[Swap callback] --> H[Volatility Hook]
  H --> E[EWMA estimator]
  E --> F[Fee policy]
  F --> P[Bounded dynamic fee]
  H --> G[Guardrails and access checks]
  G --> S
  M[Pool manager state] --> H
```

## Planned components

- Uniswap v4 hook with only the required callback permissions.
- Fixed-point EWMA-style volatility estimator with explicit bounds and reset behavior.
- Fee policy with minimum, maximum, and per-update movement limits.
- Foundry tests for callback permissions, arithmetic boundaries, initialization, and state transitions.
- Fuzzing with Foundry and Medusa.
- Optional Next.js dashboard for pool metrics and fee observations.

## Design constraints

- Do not assume a single-block tick delta is a robust volatility oracle.
- Specify observation window, sampling cadence, and manipulation cost.
- Guard against integer overflow, underflow, stale observations, and zero-liquidity edge cases.
- Keep fee computation deterministic and bounded.
- Evaluate whether fee changes create adverse selection or can be gamed by sandwiching.
- Treat LVR recapture as a research hypothesis requiring empirical evaluation, not a guaranteed outcome.

## Stack

- Solidity 0.8.26 and Foundry
- Uniswap v4-core / v4-periphery (versions to be pinned with implementation)
- TypeScript / Next.js for optional frontend
- Medusa and Slither for additional testing and static analysis

## Development

```bash
forge build
forge test -vvv
forge test --fuzz-runs 10000
forge snapshot
```

## Verification

**Current evidence:** this repository currently publishes the research specification, proposed architecture, and Foundry configuration. The hook implementation, automated test suite, measured gas report, independent audit report, and deployment addresses have not yet been published. Base Sepolia is the intended testnet target; a deployment will be claimed only when its transaction and explorer references are available.

## License

MIT
