# Sampling-rate experiment — per-swap tick EWMA

## Question

Does the hook's EWMA represent elapsed-time volatility, or does its value depend on how many swaps occur between price changes?

## Method

The hook updates the EWMA once per swap using the absolute tick difference from the prior observed swap. The experiment in `scripts/volatility_sampling_demo.py` mirrors the integer arithmetic in `VolatilityFeeMath.nextEwma` with alpha = 2,000 bps.

It compares two sequences with the same successive price-changing tick levels (0 → 10 → 20 → 30 → 40):

- A sparse sequence with one observation per price change.
- A dense sequence with three additional no-movement observations between price changes.

## Interpretation

The script asserts that the dense sequence ends with a lower EWMA. Those extra observations apply repeated decay steps even though the coarse price path is unchanged. Therefore the estimator is sampling-frequency and transaction-cadence dependent; it is not a time-weighted realized-volatility estimator.

This experiment is deliberately narrow. It does not model liquidity, arbitrage, fee revenue, trader behavior, block timing, gas, or market microstructure. It does not establish whether the hook's fee policy improves LP outcomes.

## Required research before changing the production model

1. Define the target statistic and units (for example, a fixed-window realized variance or another explicitly specified measure).
2. Specify how observations are sampled and how missing/quiet intervals are represented.
3. Compare the current per-swap estimator with time-normalized alternatives on identical synthetic and historical paths.
4. Model self-trading, sandwiching, bursty flow, low liquidity, and tick oscillation.
5. Report LP fee revenue, adverse selection, volume, and user execution cost against static-fee baselines.
6. Test integer rounding, overflow bounds, gas cost, stale observations, and same-block behavior.

Do not interpret the existing hook as manipulation-resistant, annualized, or economically validated. No production parameter recommendation is made by this repository.
