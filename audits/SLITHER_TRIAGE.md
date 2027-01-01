# Slither Static-Analysis Triage — Volatility Fee Hook

**Tool:** Slither via GitHub Actions  
**Run:** [#53158029716 — main-branch static-analysis pipeline](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53158029716)  
**Artifact:** `slither-static-analysis` (JSON)  
**Scope:** hook implementation, math library, vendored helpers, and tests; dependencies excluded  
**Status:** automated static scan; not an independent audit.

## Scan summary

Slither analyzed 26 contracts with 102 detectors and reported five result entries; the severity gate passed with no untriaged High/Medium finding.

| Detector | Triage |
|---|---|
| `unused-return` in `_afterSwap` | The hook intentionally consumes only `sqrtPriceX96` and `currentTick` from `getSlot0`; protocol-fee and LP-fee tuple members are not inputs to this estimator. Review if future fee policy depends on them. |
| `pragma` | Uniswap v4-core and vendored upstream files use broad compatible pragma ranges. CI compiles with Solidity 0.8.26. |
| `solc-version` | Slither flags upstream pragma ranges that include compiler releases with known historical bugs. The CI compiler is pinned to 0.8.26; dependency versions and compiler settings must remain pinned for reproducibility. |
| `unimplemented-functions` for `getHookPermissions` | Static-analysis false positive: `VolatilityFeeHook` implements `getHookPermissions()` as a public pure override. Compilation and hook-permission tests pass. |

The five result count includes separate compiler-version notices for different upstream pragma ranges. These results do not establish absence of vulnerabilities.

## Integration evidence and remaining limits

- Main-branch CI run #53158029716 includes three real PoolManager tests: a dynamic-fee pool swap, observation isolation across two pools, and a fee override increase after observed tick movement with the configured cap enforced.
- The test checks that the hook's observation matches PoolManager's resulting tick.
- This is local EVM integration coverage, not a Base Sepolia fork test or testnet deployment.
- The EWMA remains a per-swap tick-movement proxy; sampling frequency and transaction ordering affect its output.
- Sandwiching, self-trading, and adversarial tick-path simulations remain outstanding.
- CREATE2 permission bits and the target chain's canonical PoolManager must be independently checked after deployment.

See [PRELIMINARY_SECURITY_REVIEW.md](PRELIMINARY_SECURITY_REVIEW.md), [THREAT_MODEL.md](THREAT_MODEL.md), and [EXTERNAL_REVIEW_SCOPE.md](EXTERNAL_REVIEW_SCOPE.md).

## Reproduction

```bash
python -m pip install --upgrade slither-analyzer
slither . --exclude-dependencies --fail-none --json slither-report.json
```


## Follow-up triage — PoolManager slot read

The CI severity gate allowlists the `unused-return` detector only for `VolatilityFeeHook._afterSwap`'s `poolManager.getSlot0` call. The hook intentionally consumes `sqrtPriceX96` and `tick`; protocol-fee and LP-fee tuple members are not inputs to the current per-swap estimator. This allowlist is specific to that call and must be revisited if future fee logic depends on any ignored tuple member.
