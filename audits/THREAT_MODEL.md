# Volatility Fee Hook — Threat Model

**Status:** design-stage threat model; not an audit  
**Scope:** dynamic-fee Uniswap v4 hook using EWMA of per-swap absolute tick movement.

## Assets and trust boundaries

The hook does not custody tokens or transfer user balances. It influences the LP fee charged by a pool. Its critical dependencies are the canonical PoolManager, hook-address permission bits, pool initialization configuration, and the accuracy/meaning of observed pool ticks.

## Invariants

1. Only the canonical PoolManager may invoke hook callbacks (enforced by BaseHook).
2. Only pools initialized with the Uniswap v4 dynamic-fee flag are accepted.
3. Fee overrides remain within the configured maximum LP fee.
4. Each pool has independent observation state.
5. EWMA alpha is in the range 1–10,000 bps.
6. The hook does not request custom accounting deltas.

## Threats and limitations

| Threat | Current treatment | Residual analysis |
|---|---|---|
| Direct callback spoofing | BaseHook PoolManager gate | Test against pinned periphery/core versions |
| Arbitrary hook permission address | HookMiner deploy script | Validate mined address on each chain |
| Fee overflow / unbounded surcharge | Constructor bounds and capped pure math | Test all boundary combinations |
| Pool state cross-contamination | Mapping keyed by PoolId | Add multi-pool integration tests |
| Tick manipulation / sandwiching | No mitigation in MVP | Economic simulation and adversarial strategy analysis |
| Sampling-rate dependence | Explicitly a per-swap tick-movement proxy | Add time-weighted observations or block/time normalization |
| Dynamic pool misconfiguration | Requires DYNAMIC_FEE_FLAG at initialize and swap | Validate exact pool deployment script and pool key |
| Reorgs / ordering | Uses atomic PoolManager callbacks | Fork tests against target chain |

## Explicit non-goals

No claim is made that this EWMA is a statistically robust realized-volatility oracle. The hook does not implement LVR recapture, order-flow classification, a fee auction, or a frontend.

## Test plan

- Unit/fuzz tests for EWMA bounds, fee caps, and signed tick differences.
- Hook-address permission test and dynamic-fee override test.
- Integration test against pinned PoolManager and liquidity router.
- Fork testing under bursty, quiet, and adversarial swap patterns.
- Gas profiling and economic comparison against static fee tiers.
