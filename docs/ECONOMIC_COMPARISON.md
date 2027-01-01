# Synthetic LP fee and markout comparison

**Classification:** research experiment only. Not a market simulator, LP PnL result, economic validation, or manipulation-resistance proof.

## Model

`scripts/volatility_economic_comparison.py` compares the current per-swap EWMA fee policy with a fixed 3,000-pip fee across five deterministic synthetic paths: quiet, steady drift, oscillation, spike then quiet, and trend continuation.

For each swap it records fee revenue on a fixed notional and applies a simplified one-swap absolute tick markout proxy. Tick conversion uses 1.0001 per tick. It reports static fee, dynamic fee, incremental fee, markout proxy, and fee-minus-markout proxy.

## Explicit omissions

The model does not represent concentrated-liquidity inventory, range exits, pool rebalancing, gas, arbitrage routing, multi-agent flow, trader demand elasticity, endogenous swap splitting, MEV/sandwich strategies, capital efficiency, or realistic fee distribution among LP positions. It does not model Uniswap v4 settlement or claim actual LP returns.

## Interpretation rules

- Higher dynamic fee revenue alone does not imply better LP outcomes.
- A fee increase can reduce volume or move flow elsewhere; this model does not model that response.
- The markout proxy is intentionally simple and can understate or overstate adverse selection.
- A result that looks favorable in these synthetic paths is a hypothesis for further testing, not a parameter recommendation.
- The current hook remains a per-swap tick-movement EWMA, not time-normalized realized volatility.

## Next validation needed

Use historical pool swap traces and reproducible block-level data; replay against concentrated-liquidity positions and static-fee baselines; include gas and range changes; model toxic/non-toxic flow and trader response; test adversarial swap splitting and no-movement observations; report confidence intervals and sensitivity to alpha/fee parameters; obtain independent economic review before any LP-facing deployment.


## Concentrated-liquidity inventory stress extension

The CI also executes `scripts/volatility_lp_inventory_simulation.py` and its unit tests. The extension uses the closed-form token0/token1 inventory amounts for one fixed-range concentrated-liquidity position, values that inventory at the synthetic final tick, estimates swap turnover from inventory changes, and compares the existing per-swap EWMA fee with a static fee. It includes quiet movement, drift, oscillation, a spike followed by no movement, a range exit, a round trip, plus 16 alpha/surcharge sensitivity combinations.

The position inventory is a useful exposure illustration, not an exact Uniswap v4 swap replay: swap fees are not grossed up from amount deltas, inventory deltas are used as a synthetic turnover proxy, and other LPs, fee-growth accounting, gas, routing, order-flow elasticity, MEV and endogenous price impact are omitted. A positive dynamic-fee net proxy is not evidence of higher real LP PnL. Real historical pool traces and independent economic review remain required.
