# Synthetic estimator stress scenarios

## Purpose

The hook's EWMA is updated once per swap using absolute tick movement since the prior observation. This document records deterministic synthetic scenarios to make the estimator's observable behavior reproducible.

Run:

```bash
python3 scripts/volatility_sampling_demo.py
python3 scripts/volatility_stress_scenarios.py
```

The stress script uses the deployment example's parameter shape (alpha = 5,000 bps, 3,000 base fee pips, 100 pips per EWMA tick, 10,000 maximum surcharge pips). It prints per-scenario final/peak EWMA and the fee that would be returned before each simulated swap. The code mirrors the per-swap arithmetic; it does not call an EVM.

## Scenarios

| Scenario | Synthetic path | Property under test |
|---|---|---|
| Sparse drift | Four successive +10 tick moves | Baseline per-swap response to steady price movement |
| Dense same path | Same price-changing levels with three no-movement swaps inserted between | Extra observations can decay the same coarse price path |
| Tick oscillation | Repeated +20 / -20 tick levels | Frequent reversals can maintain an elevated absolute-movement signal |
| Single spike then quiet | One +100 tick change followed by repeated unchanged ticks | No-movement swaps decay the signal even without wall-clock normalization |
| Quiet | Repeated unchanged tick | The EWMA stays at zero when every sampled delta is zero |

CI asserts the qualitative relationships and that the calculated fee does not exceed base fee plus configured maximum surcharge. Exact outputs are emitted in the workflow log and are reproducible locally.

## Interpretation and limitations

These cases are synthetic arithmetic tests, not a market microstructure or LP economics simulation. They do not model liquidity distribution, trade size, swap fees collected, arbitrage, toxic flow, gas, price impact, pool rebalancing, trader utility, or LVR. A higher estimator value does not automatically imply better LP returns or safer fee pricing.

The results are evidence that the current metric is cadence-sensitive, reacts to tick oscillation, and decays with repeated zero-movement observations. They do not validate the parameter choices, prove resistance to self-trading or sandwiching, or establish that the hook improves LP outcomes.

## Research needed before economic validation

- Define the target volatility statistic and its units / time horizon.
- Compare per-swap, fixed-interval, and time-normalized estimators on identical paths.
- Run agent-based or historical-data simulations including self-trading, sandwiching, bursty flow, low liquidity, and adversarial tick paths.
- Measure LP fee revenue, adverse selection, volume, and user execution costs against static-fee baselines.
- Evaluate same-block ordering, stale observations, integer truncation, and gas overhead.
- Have an independent reviewer examine both the hook and the economic model.
