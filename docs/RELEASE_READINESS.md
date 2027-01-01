# Research and release-readiness register

**Current classification:** research prototype, not production software.

## Verified implementation scope

- Per-pool state is keyed by Uniswap v4 `PoolId`.
- Only dynamic-fee pools are accepted.
- The hook exposes only after-initialize, before-swap, and after-swap permissions; it does not request custom accounting deltas.
- The surcharge is capped and the total fee is checked against the Uniswap v4 maximum LP fee.
- The address-mining deploy script checks the expected hook address and permission bits.
- Unit/fuzz tests and a local PoolManager integration test are part of CI.

## Open risks that cannot be closed by documentation alone

| Risk | Present status | Evidence required to close |
|---|---|---|
| Per-swap sampling dependence | Open by design | Define target statistic; compare time-normalized estimators on reproducible paths |
| Self-trading / sandwich influence | Not evaluated | Adversarial economic simulation and independent review |
| LP outcome / fee competitiveness | Not evaluated | LP revenue, adverse-selection, volume and user-cost comparisons vs static tiers |
| Target-chain deployment constants | Not verified on-chain | Inspect canonical PoolManager and CREATE2 deployer code and addresses on target chain |
| End-to-end user flow | Not demonstrated | Pool creation, liquidity provisioning and routed swap evidence |
| Independent security review | Not obtained | External reviewer report tied to exact release commit |

## Release gates

- [x] Compiler and dependency versions pinned in Foundry configuration.
- [x] Build, Foundry unit/fuzz tests, gas reporting, Slither, and severity gate in CI.
- [x] Three local real-PoolManager integration tests cover initialization/liquidity/swap, per-pool observation isolation, and bounded fee response after tick movement.
- [x] Sampling-rate dependence documented with a deterministic executable experiment.
- [x] Add deterministic fixed-range concentrated-liquidity inventory, synthetic turnover, range-exit and fee-sensitivity stress scenarios to CI.
- [x] Add a real PoolManager test that checks a fee increase after observed movement and enforces the configured fee cap.
- [ ] Select and justify a statistically meaningful volatility estimator.
- [ ] Complete adversarial economic simulations using reproducible historical pool data; the current inventory extension remains synthetic and does not model MEV, trader response, or realized LP PnL.
- [ ] Validate target-chain PoolManager and CREATE2 deployer configuration.
- [ ] Obtain independent review for the exact candidate commit.
- [ ] Deployment and interactive testnet demonstration (tracked separately and intentionally not performed in this work).

## Go/no-go statement

The repository is suitable as a research and engineering portfolio demonstrating Uniswap v4 hook callbacks, fee override mechanics, testing, static-analysis triage, and documented model limitations. It is **not** validated as an economically safe fee oracle or production LP strategy. Do not route real liquidity based on this prototype.
