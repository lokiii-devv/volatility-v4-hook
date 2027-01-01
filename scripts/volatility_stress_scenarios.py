#!/usr/bin/env python3
"""Synthetic stress cases for the per-swap volatility-fee estimator.

This is an estimator-behavior model, not a Uniswap pool simulator, LP PnL model,
or proof of economic/manipulation resistance.
"""

from dataclasses import dataclass
from statistics import fmean

BPS = 10_000
ALPHA_BPS = 5_000
BASE_FEE_PIPS = 3_000
FEE_PER_TICK_PIPS = 100
MAX_SURCHARGE_PIPS = 10_000


@dataclass(frozen=True)
class Result:
    name: str
    swaps: int
    final_ewma: int
    peak_ewma: int
    average_pre_swap_fee: float
    max_pre_swap_fee: int


def run_case(name: str, ticks: list[int]) -> Result:
    previous_tick = 0
    ewma = 0
    ewma_values: list[int] = []
    fees_before_swaps: list[int] = []

    for tick in ticks:
        surcharge = min(ewma * FEE_PER_TICK_PIPS, MAX_SURCHARGE_PIPS)
        fees_before_swaps.append(BASE_FEE_PIPS + surcharge)

        movement = abs(tick - previous_tick)
        ewma = (
            ewma * (BPS - ALPHA_BPS) + movement * ALPHA_BPS
        ) // BPS
        ewma_values.append(ewma)
        previous_tick = tick

    return Result(
        name=name,
        swaps=len(ticks),
        final_ewma=ewma,
        peak_ewma=max(ewma_values, default=0),
        average_pre_swap_fee=fmean(fees_before_swaps) if fees_before_swaps else BASE_FEE_PIPS,
        max_pre_swap_fee=max(fees_before_swaps, default=BASE_FEE_PIPS),
    )


def main() -> None:
    sparse_drift = [10, 20, 30, 40]
    dense_drift = [
        0, 0, 0, 10,
        10, 10, 10, 20,
        20, 20, 20, 30,
        30, 30, 30, 40,
    ]
    oscillation = [20, -20] * 12
    spike_then_quiet = [100] + [100] * 12
    quiet = [0] * 12

    results = [
        run_case("sparse_drift", sparse_drift),
        run_case("dense_same_path", dense_drift),
        run_case("tick_oscillation", oscillation),
        run_case("single_spike_then_quiet", spike_then_quiet),
        run_case("quiet", quiet),
    ]

    print(
        "case,swaps,final_ewma,peak_ewma,"
        "average_pre_swap_fee_pips,max_pre_swap_fee_pips"
    )
    for result in results:
        print(
            f"{result.name},{result.swaps},{result.final_ewma},"
            f"{result.peak_ewma},{result.average_pre_swap_fee:.2f},"
            f"{result.max_pre_swap_fee}"
        )

    by_name = {result.name: result for result in results}
    if not by_name["dense_same_path"].final_ewma < by_name["sparse_drift"].final_ewma:
        raise SystemExit("Expected denser no-movement sampling to decay the same coarse path")
    if not by_name["tick_oscillation"].peak_ewma > by_name["sparse_drift"].peak_ewma:
        raise SystemExit("Expected repeated tick oscillation to produce a larger peak signal")
    if not by_name["single_spike_then_quiet"].final_ewma < by_name["single_spike_then_quiet"].peak_ewma:
        raise SystemExit("Expected no-movement swaps to decay a one-off spike")
    if any(
        result.max_pre_swap_fee > BASE_FEE_PIPS + MAX_SURCHARGE_PIPS
        for result in results
    ):
        raise SystemExit("Fee output exceeded the configured base-plus-surcharge bound")

    print("PASS: cadence, oscillation, decay, and fee-bound scenarios behaved as expected")


if __name__ == "__main__":
    main()
