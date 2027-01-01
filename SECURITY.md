# Security Policy

## Project status

Volatility v4 Hook is an experimental Uniswap v4 research prototype. It is **not audited, not production-validated, and not a recommended LP strategy**. Passing automated tests and static-analysis gates is not a security guarantee. Synthetic simulations are not historical-market validation or actual LP PnL evidence.

## Supported review scope

Reports are welcome for hook permissions and deployment, PoolManager callback behavior, dynamic fee overrides, per-pool state isolation, EWMA arithmetic, gas-sensitive paths, and scripts or configuration in this repository.

The estimator is based on per-swap absolute tick movement. It is not a time-normalized realized-volatility measure, and its output depends on swap frequency and transaction ordering.

## Reporting a vulnerability

Please do not publish an exploitable vulnerability in a public issue before maintainers have had a reasonable opportunity to investigate. Use GitHub's private vulnerability reporting / Security Advisories for this repository if that feature is available. Otherwise, contact the repository owner privately through GitHub.

Include:
- Affected commit or file and the relevant callback/function.
- Preconditions and a clear impact statement.
- A minimal Foundry proof of concept or reproducible steps.
- Any proposed mitigation, if known.

Do not include real private keys, seed phrases, or personal information in a report.

## Response and disclosure

This is a volunteer research repository; no response-time SLA, bug bounty, or paid reward is offered. A report is not considered fixed until a remediation is merged and regression coverage is added. Coordinate public disclosure with maintainers where practical.

## Safe-use boundary

Do not use this hook with real liquidity or production pools. Do not infer profitability, loss protection, or economic safety from the synthetic experiments. Independent review and adversarial economic testing are required before any production consideration.
