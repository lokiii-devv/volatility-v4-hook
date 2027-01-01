# Volatility v4 Hook

A Uniswap v4 research hook that overrides dynamic LP swap fees using an exponentially weighted average of per-swap absolute tick movement.

> **Status:** implemented research hook. GitHub Actions run [#72](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53114453688) passed compilation, 9 unit/fuzz/integration tests, gas reporting, and Slither artifact upload. Testnet deployment and independent audit are not claimed.

## Implemented scope

- Uniswap v4 BaseHook integration with afterInitialize, beforeSwap, and afterSwap callbacks.
- Per-pool observation state keyed by PoolId.
- EWMA update of absolute tick movement after swaps.
- Capped fee surcharge returned with LPFeeLibrary.OVERRIDE_FEE_FLAG.
- Dynamic-fee pool requirement.
- CREATE2 hook-address mining for the declared permission bits.
- Fuzz tests for EWMA bounds, signed tick differences, and fee caps.
- Real PoolManager integration test using Uniswap v4's test routers: initializes a dynamic-fee pool, adds liquidity, executes a swap, and checks the hook's post-swap observation against PoolManager state.

**Important model limitation:** this is a per-swap tick-movement proxy, not a time-weighted or annualized realized-volatility estimator. Its output depends on swap frequency and transaction ordering. LVR recapture is not implemented.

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
- Uniswap v4-core
- MIT-attributed, minimal local copies of Uniswap BaseHook, ImmutableState, and HookMiner utilities under `src/vendor/uniswap-v4/`

## Build and test

```bash
forge install foundry-rs/forge-std --no-commit
forge install Uniswap/v4-core@v4.0.0 --no-commit
forge fmt
forge build --sizes
forge test -vvv
forge test --gas-report
```

The Foundry tests cover hook-address permission matching, dynamic-fee override behavior, constructor bounds, EWMA arithmetic, signed tick differences, and fee caps. [Latest passing CI run #72](https://github.com/lokiii-devv/volatility-v4-hook/actions/runs/53114453688) reported 9 passed / 0 failed, including the real PoolManager integration test and the arithmetic fuzz tests. This is local EVM integration evidence, not a Base Sepolia deployment or a mainnet fork test.

## Security review

- [Preliminary internal security review](audits/PRELIMINARY_SECURITY_REVIEW.md)
- [Independent review scope](audits/EXTERNAL_REVIEW_SCOPE.md)
- [Slither static-analysis triage](audits/SLITHER_TRIAGE.md)
- [Threat model](audits/THREAT_MODEL.md)
- The review explains sampling-rate dependence, address-bit deployment risk, and missing end-to-end pool integration. It is not an independent audit.
- Remaining work includes sandwich/manipulation simulation, sampling-rate analysis, testing against a Base Sepolia fork, gas profiling, and testing against pinned dependency commits.

## Base Sepolia deployment

See [deployment/base-sepolia.md](deployment/base-sepolia.md) and [the deployment evidence template](deployment/RECORD_TEMPLATE.md). The official Uniswap deployments page lists Base Sepolia chain ID 84532 and the PoolManager address used in the example workflow. The workflow deploys only the hook contract; it does not create a pool, seed liquidity, or route swaps.

To enable manual deployment, add repository secrets BASE_SEPOLIA_RPC_URL and TESTNET_DEPLOYER_PRIVATE_KEY. No deployment address or transaction hash is published yet.

## License

MIT
