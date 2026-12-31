# Slither Static-Analysis Triage — Volatility Fee Hook

**Tool:** Slither, run from GitHub Actions  
**Run:** [#53 — static-analysis pipeline](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53026962388)  
**Artifact:** `slither-static-analysis` (JSON)  
**Scope:** hook implementation, math library, vendored helpers, and tests; dependencies excluded  
**Status:** automated static scan; not an independent audit.

## Scan summary

Slither completed and uploaded its JSON artifact. It produced five detector results:

| Detector | Impact | Triage |
|---|---|---|
| `unused-return` in `_afterSwap` | Medium | The hook intentionally consumes only `sqrtPriceX96` and `currentTick` from `getSlot0`; the protocol-fee and LP-fee tuple members are not inputs to this estimator. This is an intentional data-selection choice, but should be reviewed if fee policy later depends on those fields. |
| `unimplemented-functions` for `getHookPermissions` | Informational | Static-analysis false positive: `VolatilityFeeHook` implements `getHookPermissions()` as a public pure override. The same commit compiles and tests successfully; HookMiner/address-permission tests exercise the permission declaration. |
| `pragma` | Informational | Uniswap v4-core and vendored upstream files use broad compatible pragma ranges. This repository compiles with the CI-pinned Solidity 0.8.26 toolchain. |
| `solc-version` for broad upstream pragmas | Informational | Slither sees the range of compiler versions permitted by upstream source pragmas. CI actually compiles with 0.8.26; these notices are not a record of an older compiler being used in CI. |
| `solc-version` for vendored HookMiner `^0.8.21` | Informational | Source-level compiler range notice. CI compiles with 0.8.26. |

The `unused-return` result is a deliberate partial read of pool state rather than a failed external call. It remains an item for manual review. No detector output should be treated as a proof of safety.

## Important limitations outside static analysis

- The EWMA measures per-swap tick movement, not time-weighted realized volatility; sampling frequency and transaction ordering affect the metric.
- Sandwiching, self-trading, and adversarial tick-path simulations remain outstanding.
- The current tests do not initialize a real PoolManager pool, seed liquidity, or route end-to-end swaps on a fork.
- CREATE2 permission bits and the target chain's canonical PoolManager must be independently checked after deployment.

See [PRELIMINARY_SECURITY_REVIEW.md](PRELIMINARY_SECURITY_REVIEW.md) and [THREAT_MODEL.md](THREAT_MODEL.md).

## Reproduction

```bash
python -m pip install --upgrade slither-analyzer
slither . --exclude-dependencies --fail-none --json slither-report.json
```
