# Deployment Evidence Record — Template

Copy this file to `deployment/base-sepolia-<date>.md` only after a successful broadcast and verification.

- Status: **NOT DEPLOYED**
- Network: Base Sepolia
- Chain ID: 84532
- Git commit:
- Solidity compiler version:
- Foundry version:
- Uniswap v4-core version/tag:
- Deployer address:
- CREATE2 deployer:
- Hook address:
- Deployment transaction hash:
- Deployment block:
- BaseScan transaction URL:
- Verified hook source URL:

## Permission and integration evidence

- [ ] Hook address low bits match the required permission flags.
- [ ] Runtime bytecode exists at the deployed hook address.
- [ ] Source verified against exact compiler/settings.
- [ ] PoolManager address and chain deployment independently confirmed.
- [ ] Dynamic-fee pool initialized with this hook.
- [ ] Liquidity added.
- [ ] Swap executed through PoolManager.
- [ ] Before/after swap behavior and resulting observation recorded.

A hook deployment alone is not a live pool demonstration. Do not claim a pool was created, liquidity was added, or swaps were routed unless those transactions are recorded here.
