#!/usr/bin/env python3
"""Synthetic LP fee/markout comparison for a per-swap EWMA fee policy.

This is deliberately a toy model: fixed notional, simplified tick-to-price
conversion, one-step markout proxy, no concentrated-liquidity inventory path,
gas, arbitrage routing, or endogenous trader response. It is not an LP PnL
simulator and cannot establish economic safety.
"""

from dataclasses import dataclass
from math import pow

BPS = 10_000
FEE_DENOMINATOR = 1_000_000
ALPHA_BPS = 2_000
BASE_FEE_PIPS = 3_000
FEE_PER_TICK_PIPS = 100
MAX_SURCHARGE_PIPS = 10_000
TICK = 1.0001


@dataclass(frozen=True)
class Swap:
    tick_after: int
    notional: float


def run(name: str, swaps: list[Swap]) -> dict[str, float | str]:
    last_tick = 0
    ewma = 0
    dynamic_fees = static_fees = markout_cost = 0.0
    dynamic_fee_samples: list[int] = []

    for i, swap in enumerate(swaps):
        surcharge = min(ewma * FEE_PER_TICK_PIPS, MAX_SURCHARGE_PIPS)
        dynamic_fee = BASE_FEE_PIPS + surcharge
        dynamic_fees += swap.notional * dynamic_fee / FEE_DENOMINATOR
        static_fees += swap.notional * BASE_FEE_PIPS / FEE_DENOMINATOR
        dynamic_fee_samples.append(dynamic_fee)

        # Simplified one-swap adverse-selection markout proxy: the absolute
        # next tick movement valued against this swap's notional.
        next_tick = swaps[i + 1].tick_after if i + 1 < len(swaps) else swap.tick_after
        forward_ticks = abs(next_tick - swap.tick_after)
        markout_cost += swap.notional * (pow(TICK, forward_ticks) - 1.0)

        movement = abs(swap.tick_after - last_tick)
        ewma = (ewma * (BPS - ALPHA_BPS) + movement * ALPHA_BPS) // BPS
        last_tick = swap.tick_after

    return {
        "scenario": name,
        "swaps": len(swaps),
        "static_fee_units": static_fees,
        "dynamic_fee_units": dynamic_fees,
        "incremental_fee_units": dynamic_fees - static_fees,
        "markout_proxy_units": markout_cost,
        "static_fee_minus_markout": static_fees - markout_cost,
        "dynamic_fee_minus_markout": dynamic_fees - markout_cost,
        "mean_dynamic_fee_pips": sum(dynamic_fee_samples) / max(1, len(dynamic_fee_samples)),
        "max_dynamic_fee_pips": max(dynamic_fee_samples, default=BASE_FEE_PIPS),
    }


def main() -> None:
    scenarios = {
        "quiet": [Swap(0, 100_000)] * 12,
        "steady_drift": [Swap(i * 5, 100_000) for i in range(1, 13)],
        "oscillation": [Swap(20 if i % 2 == 0 else -20, 100_000) for i in range(12)],
        "spike_then_quiet": [Swap(100, 100_000)] + [Swap(100, 100_000)] * 11,
        "trend_continuation": [Swap(i * 15, 100_000) for i in range(1, 13)],
    }
    results = [run(name, swaps) for name, swaps in scenarios.items()]
    print("scenario,swaps,static_fee,dynamic_fee,incremental_fee,markout_proxy,static_net_proxy,dynamic_net_proxy,mean_fee_pips,max_fee_pips")
    for r in results:
        print(
            f'{r["scenario"]},{r["swaps"]},{r["static_fee_units"]:.6f},'
            f'{r["dynamic_fee_units"]:.6f},{r["incremental_fee_units"]:.6f},'
            f'{r["markout_proxy_units"]:.6f},{r["static_fee_minus_markout"]:.6f},'
            f'{r["dynamic_fee_minus_markout"]:.6f},{r["mean_dynamic_fee_pips"]:.2f},'
            f'{r["max_dynamic_fee_pips"]}'
        )
        assert r["dynamic_fee_units"] >= r["static_fee_units"]
        assert r["max_dynamic_fee_pips"] <= BASE_FEE_PIPS + MAX_SURCHARGE_PIPS
    print("PASS: fee arithmetic and configured cap across synthetic scenarios")
    print("LIMIT: fee uplift is not proof of better LP returns; markout is a toy proxy")


if __name__ == "__main__":
    main()
