# Volatility v4 Hook

A Uniswap v4 research hook that overrides dynamic LP swap fees using an exponentially weighted average of per-swap absolute tick movement.

> **Status:** research prototype. Main-branch CI [run #53158029716](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53158029716) passed 15 Foundry tests, four deterministic Python model checks, gas reporting, Slither and the severity gate. This does not constitute an independent audit, historical-market validation, or a production LP strategy.

## Implemented scope

- Uniswap v4 BaseHook integration with afterInitialize, beforeSwap, and afterSwap callbacks.
- Per-pool observation state keyed by PoolId.
- EWMA update of absolute tick movement after swaps.
- Capped fee surcharge returned with LPFeeLibrary.OVERRIDE_FEE_FLAG.
- Dynamic-fee pool requirement.
- CREATE2 hook-address mining for the declared permission bits.
- Fuzz tests for EWMA bounds, signed tick differences, and fee caps.
- PoolManager integration test that checks the post-movement fee override remains within the configured cap.
- Deterministic concentrated-liquidity inventory stress model with fixed-range inventory, single-sided out-of-range exposure, turnover-derived synthetic fee volume, and static/dynamic fee sensitivity.
- Real PoolManager integration test using Uniswap v4 test routers: initialize a dynamic-fee pool, add liquidity, execute a swap, and check the hook's post-swap observation against PoolManager state.

**Important model limitation:** this is a per-swap tick-movement proxy, not a time-weighted or annualized realized-volatility estimator. Its output depends on swap frequency and transaction ordering. Extra no-movement swaps can decay the EWMA even when the coarse price path is unchanged. LVR recapture is not implemented.

## Architecture

```mermaid
flowchart TD
  PM[Uniswap v4 PoolManager] --> AI[afterInitialize: seed tick]
  PM --> BS[beforeSwap: return bounded fee override]
  PM --> AS[afterSwap: read tick and update EWMA]
  AS --> EWMA[Per-pool EWMA state]
  EWMA --> BS
```

## Stack

- Solidity 0.8.26 and Foundry
- Uniswap v4-core v4.0.0
- MIT-attributed minimal local copies of Uniswap BaseHook, ImmutableState, and HookMiner utilities under `src/vendor/uniswap-v4/`

## Build and test

```bash
forge install foundry-rs/forge-std --no-commit
forge install Uniswap/v4-core@v4.0.0 --no-commit
forge fmt
forge build --sizes
forge test -vvv
forge test --gas-report
python3 scripts/volatility_sampling_demo.py
python3 scripts/volatility_stress_scenarios.py
python3 scripts/volatility_economic_comparison.py
python3 scripts/volatility_lp_inventory_simulation.py
python3 -m unittest scripts.test_volatility_lp_inventory -v
```

The 15 Foundry tests cover hook-address permission matching, dynamic-fee override behavior, constructor bounds, EWMA arithmetic, signed tick differences, fee caps, real PoolManager initialization/liquidity/swap, per-pool state isolation, and fee response after observed movement. CI also runs four Python checks: sampling cadence, synthetic estimator stress, synthetic fee/markout comparison, and concentrated-liquidity inventory plus sensitivity checks. The models are reproducible synthetic experiments, not historical market or actual LP PnL simulations.

## Economic comparison experiment

[LP fee and markout comparison](docs/ECONOMIC_COMPARISON.md), [the original deterministic script](scripts/volatility_economic_comparison.py), and [the concentrated-liquidity inventory model](scripts/volatility_lp_inventory_simulation.py) compare static and dynamic fee policies under synthetic paths. The new model calculates single-range inventory and an inventory-change turnover proxy; it still does not model exact swaps, real LP fee growth, gas, trader response, MEV, or actual LP PnL.

## Security review and research documentation

- [Preliminary internal security review](audits/PRELIMINARY_SECURITY_REVIEW.md)
- [Independent review scope](audits/EXTERNAL_REVIEW_SCOPE.md)
- [Slither static-analysis triage](audits/SLITHER_TRIAGE.md)
- [Threat model](audits/THREAT_MODEL.md)
- [Sampling-rate experiment and interpretation](docs/SAMPLING_RATE_EXPERIMENT.md)
- [Synthetic estimator stress scenarios](docs/SYNTHETIC_STRESS_SCENARIOS.md)
- [Research and release-readiness register](docs/RELEASE_READINESS.md)

These are internal engineering and research documents, not an independent audit. The script demonstrates a known estimator limitation; it does not establish economic safety or recommend production parameters. Before any production consideration, compare time-normalized alternatives on reproducible paths and simulate adversarial tick paths, different sampling frequencies, sandwiching, self-trading, LP outcomes, and user execution costs against static-fee baselines.

## Base Sepolia deployment

**Not performed.** See [deployment/base-sepolia.md](deployment/base-sepolia.md) and the deployment evidence template. The workflow deploys only the hook contract; it does not create a pool, seed liquidity, or route swaps. Deployment and interactive on-chain demonstration are kept as separate pending work.

## License

MIT
