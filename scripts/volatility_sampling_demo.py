#!/usr/bin/env python3
"""Deterministic demonstration of the hook's per-swap EWMA sampling dependence.

This is a model-level regression/education script, not a market simulator and not
evidence that any particular fee policy is economically safe.
"""

ALPHA_BPS = 2_000
BPS = 10_000


def per_swap_ewma(ticks: list[int]) -> int:
    """Mirror VolatilityFeeMath.nextEwma over successive observed tick values."""
    previous_tick = 0
    ewma = 0
    for tick in ticks:
        movement = abs(tick - previous_tick)
        ewma = (ewma * (BPS - ALPHA_BPS) + movement * ALPHA_BPS) // BPS
        previous_tick = tick
    return ewma


def main() -> None:
    # Both sequences traverse the same successive non-zero tick levels:
    # 0 -> 10 -> 20 -> 30 -> 40. The dense path inserts three no-movement
    # swaps between each price-changing observation.
    sparse_ticks = [10, 20, 30, 40]
    dense_ticks = [
        0, 0, 0, 10,
        10, 10, 10, 20,
        20, 20, 20, 30,
        30, 30, 30, 40,
    ]

    sparse = per_swap_ewma(sparse_ticks)
    dense = per_swap_ewma(dense_ticks)

    print(f"alpha_bps={ALPHA_BPS}")
    print(f"sparse_observations={len(sparse_ticks)} final_ewma={sparse}")
    print(f"dense_observations={len(dense_ticks)} final_ewma={dense}")
    print("same price-changing tick levels: 0 -> 10 -> 20 -> 30 -> 40")

    if not dense < sparse:
        raise SystemExit("Expected additional zero-movement swaps to decay this per-swap EWMA")

    print("PASS: same coarse price path yields a different estimate under different swap cadence")


if __name__ == "__main__":
    main()
