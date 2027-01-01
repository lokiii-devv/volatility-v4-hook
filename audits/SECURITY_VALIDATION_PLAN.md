# Volatility v4 Hook Security Validation Plan

**Status:** Engineering validation plan — not an audit report.  
**Baseline reviewed:** `main` commit `cff1b64def2068c1c9c39311ffa15bd0a802ded8` (2027-01-01).  
**Deployment status:** No Base Sepolia deployment is evidenced by this document.

## Design limitation to disclose

The current volatility signal is a per-swap tick-movement EWMA proxy, not time-weighted realized volatility. Its output can depend on swap frequency, ordering and who trades. Do not describe it as manipulation-resistant realized volatility or claim LVR recapture; LVR recapture is not implemented.

## Required validation matrix

| Area | Scenario / property | Evidence to add |
|---|---|---|
| Hook address | CREATE2 salt/minimum permissions and deployed address derivation | Recompute address and assert all required permission bits; reject wrong deployment |
| PoolManager callbacks | Only configured PoolManager invokes callbacks; callback ordering and data are validated | Unauthorized caller and malformed callback tests |
| Pool lifecycle | Initialize dynamic-fee pool, liquidity changes, swaps, donations and hook data | Integration tests against pinned v4-core |
| EWMA arithmetic | First observation, zero movement, large movement, signed tick deltas, overflow/rounding and cap boundaries | Fuzz tests and reference-model comparison |
| Fee bounds | Every path remains within configured minimum/maximum fee | Property test over arbitrary tick movement and parameters |
| Manipulation | Self-trading, wash volume, rapid alternating swaps, sandwiching and transaction ordering | Economic attack simulations; document residual limitations |
| Sampling | Sparse versus bursty swaps producing similar elapsed time | Demonstrate sensitivity; consider time-normalized sampling if intended |
| Gas / DoS | Expensive or repeated observations and pathological inputs | Gas snapshots and bounded-work assertions |
| Integration | PoolManager, router and hook configuration mismatch | End-to-end test with exact dependency versions |

## Testnet demonstration requirements

A hook-only deployment is not a functioning demo. A complete Base Sepolia demonstration must deploy the hook with a valid permission/address configuration, create a compatible dynamic-fee pool, add test liquidity, execute swaps through a router, and publish the resulting observation/fee evidence. Record chain ID, PoolManager address, hook address, pool key, transaction hashes, source verification and commit.

## Review and release workflow

1. Pin exact v4-core/periphery commits and compiler/toolchain versions.
2. Add the tests above and preserve reproducible CI evidence.
3. Obtain independent review of hook permissions, callback trust boundaries and economic manipulation assumptions.
4. Publish reviewer identity, independence disclosure, findings, fixes and retest evidence.
5. Deploy and exercise the full demo on Base Sepolia only after preflight checks.
6. Consider mainnet only after independent review, economic analysis, monitoring and operational sign-off.

## Evidence log

- Latest previously checked integration CI: [run #75](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53114613066) — successful; includes local PoolManager integration.
- Static analysis is automated triage, not an independent audit.
- Independent external audit: **not completed**.
- Base Sepolia deployment: **not completed**.
