# Base Sepolia hook deployment

This project has a CREATE2 deployment script for the hook contract. Uniswap v4 requires the deployed hook address to encode its callback permissions. The script mines a salt for `afterInitialize`, `beforeSwap`, and `afterSwap`, then checks the resulting address.

The official Uniswap v4 deployments page lists Base Sepolia chain ID **84532** and PoolManager:

`0x05E73354cFDd6745C338b50BcFDfA3Aa6fA03408`

Source: https://developers.uniswap.org/docs/protocols/v4/deployments

## Configure

1. Create a fresh test-only EVM wallet and fund it with at least 0.001 Base Sepolia ETH. The workflow checks the balance before deployment.
2. Add repository secrets:
   - `BASE_SEPOLIA_RPC_URL`
   - `TESTNET_DEPLOYER_PRIVATE_KEY`
3. Confirm the PoolManager address against Uniswap's official deployment page before running the script.

For local use, copy `.env.example` to `.env` and never commit the filled file.

## Deploy

```bash
forge install foundry-rs/forge-std --no-commit
forge install Uniswap/v4-core@v4.0.0 --no-commit
forge test -vvv
source .env
forge script script/DeployHook.s.sol:DeployVolatilityHook \
  --rpc-url "$BASE_SEPOLIA_RPC_URL" --broadcast -vvvv
```

The script prints the deployed hook address in Foundry's broadcast output and writes a transaction record under `broadcast/84532/`.

## Important limitations

- This deploys the hook bytecode only. It does not create a pool, seed liquidity, or route swaps.
- The fee estimator is an EWMA of **per-swap tick movement**, not time-weighted realized volatility. Its result depends on swap frequency and transaction ordering.
- No LVR recapture mechanism is implemented.
- This is a testnet research experiment, not a production-safe or audited fee strategy.

After deployment, independently verify the CREATE2 address, callback permissions, deployed bytecode, transaction hash, and configured PoolManager. Copy evidence into [RECORD_TEMPLATE.md](RECORD_TEMPLATE.md). A hook deployment alone does not prove a pool was initialized, liquidity was added, or swaps were routed.
