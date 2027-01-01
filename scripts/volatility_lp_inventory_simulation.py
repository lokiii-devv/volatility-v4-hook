#!/usr/bin/env python3
"""Deterministic concentrated-liquidity inventory and fee-policy stress model.

This is still a synthetic proxy, not a Uniswap execution replay or LP PnL engine.
It calculates the token inventory of a single fixed-range concentrated-liquidity
position from the closed-form v3/v4 range equations, values the inventory at each
synthetic tick, estimates notional turnover from inventory changes, and compares
static and per-swap-EWMA fees on the same exogenous price path.

Omitted: exact swap math/fee gross-up, integer rounding, pool liquidity from other
LPs, fee growth inside/outside accounting, collection timing, gas, routing, order
flow elasticity, MEV, arbitrage competition and endogenous price impact.
"""
from __future__ import annotations

from dataclasses import dataclass
from math import sqrt
from typing import Iterable

TICK_BASE = 1.0001
FEE_DENOMINATOR = 1_000_000
BASE_FEE_PIPS = 3_000
FEE_PER_TICK_PIPS = 100
MAX_PROTOCOL_FEE_PIPS = 1_000_000
DEFAULT_LOWER_TICK = -500
DEFAULT_UPPER_TICK = 500
DEFAULT_LIQUIDITY = 1_000_000.0


@dataclass(frozen=True)
class Inventory:
    amount0: float
    amount1: float

    def value_in_token1(self, price: float) -> float:
        return self.amount0 * price + self.amount1


@dataclass(frozen=True)
class SimulationConfig:
    alpha_bps: int = 2_000
    max_surcharge_pips: int = 10_000
    base_fee_pips: int = BASE_FEE_PIPS
    fee_per_tick_pips: int = FEE_PER_TICK_PIPS
    lower_tick: int = DEFAULT_LOWER_TICK
    upper_tick: int = DEFAULT_UPPER_TICK
    liquidity: float = DEFAULT_LIQUIDITY


@dataclass(frozen=True)
class Swap:
    tick_after: int


def tick_price(tick: int) -> float:
    return TICK_BASE ** tick


def inventory_at_tick(tick: int, config: SimulationConfig) -> Inventory:
    """Return the token0/token1 amounts for one fixed liquidity position."""
    lower_sqrt = sqrt(tick_price(config.lower_tick))
    upper_sqrt = sqrt(tick_price(config.upper_tick))
    current_sqrt = sqrt(tick_price(tick))
    liquidity = config.liquidity

    if tick <= config.lower_tick:
        return Inventory(liquidity * (1.0 / lower_sqrt - 1.0 / upper_sqrt), 0.0)
    if tick >= config.upper_tick:
        return Inventory(0.0, liquidity * (upper_sqrt - lower_sqrt))

    amount0 = liquidity * (1.0 / current_sqrt - 1.0 / upper_sqrt)
    amount1 = liquidity * (current_sqrt - lower_sqrt)
    return Inventory(amount0, amount1)


def fee_pips(ewma_abs_tick_delta: int, config: SimulationConfig) -> int:
    surcharge = min(
        ewma_abs_tick_delta * config.fee_per_tick_pips,
        config.max_surcharge_pips,
    )
    fee = config.base_fee_pips + surcharge
    if fee > MAX_PROTOCOL_FEE_PIPS:
        raise ValueError("base fee plus maximum surcharge exceeds Uniswap v4 max LP fee")
    return fee


def next_ewma(previous: int, movement: int, alpha_bps: int) -> int:
    if not 1 <= alpha_bps <= 10_000:
        raise ValueError("alpha_bps must be in [1, 10000]")
    return (previous * (10_000 - alpha_bps) + movement * alpha_bps) // 10_000


def simulate(
    name: str,
    swaps: Iterable[Swap],
    config: SimulationConfig = SimulationConfig(),
    start_tick: int = 0,
) -> dict[str, float | int | str]:
    if not config.lower_tick < start_tick < config.upper_tick:
        raise ValueError("start_tick must be strictly inside the configured range")
    if config.base_fee_pips + config.max_surcharge_pips > MAX_PROTOCOL_FEE_PIPS:
        raise ValueError("invalid fee configuration")

    initial = inventory_at_tick(start_tick, config)
    previous_tick = start_tick
    ewma = 0
    static_fees = 0.0
    dynamic_fees = 0.0
    total_turnover = 0.0
    in_range_turnover = 0.0
    active_swaps = 0
    fee_samples: list[int] = []

    for swap in swaps:
        before = inventory_at_tick(previous_tick, config)
        after = inventory_at_tick(swap.tick_after, config)
        price_before = tick_price(previous_tick)
        price_after = tick_price(swap.tick_after)
        mid_price = sqrt(price_before * price_after)

        # Average the two sides' marked inventory changes to avoid counting
        # the same synthetic swap notional twice.
        delta0 = abs(after.amount0 - before.amount0)
        delta1 = abs(after.amount1 - before.amount1)
        notional = 0.5 * (delta0 * mid_price + delta1)
        movement = abs(swap.tick_after - previous_tick)

        if notional > 0:
            active_swaps += 1
            total_turnover += notional
            in_range_turnover += notional
            dynamic_fee = fee_pips(ewma, config)
            static_fees += notional * config.base_fee_pips / FEE_DENOMINATOR
            dynamic_fees += notional * dynamic_fee / FEE_DENOMINATOR
            fee_samples.append(dynamic_fee)

        # Match the hook's per-swap EWMA ordering: quote with the old EWMA,
        # then process the observed tick movement for the next swap.
        ewma = next_ewma(ewma, movement, config.alpha_bps)
        previous_tick = swap.tick_after

    final_price = tick_price(previous_tick)
    final_inventory = inventory_at_tick(previous_tick, config)
    initial_hodl_value = initial.value_in_token1(final_price)
    final_inventory_value = final_inventory.value_in_token1(final_price)
    inventory_vs_hodl = final_inventory_value - initial_hodl_value

    max_fee = max(fee_samples, default=config.base_fee_pips)
    return {
        "scenario": name,
        "swaps": len(list(swaps)) if not isinstance(swaps, list) else len(swaps),
        "active_swaps": active_swaps,
        "turnover": total_turnover,
        "static_fee": static_fees,
        "dynamic_fee": dynamic_fees,
        "incremental_fee": dynamic_fees - static_fees,
        "inventory_vs_hodl": inventory_vs_hodl,
        "static_net_proxy": inventory_vs_hodl + static_fees,
        "dynamic_net_proxy": inventory_vs_hodl + dynamic_fees,
        "mean_dynamic_fee_pips": (
            sum(fee_samples) / len(fee_samples) if fee_samples else config.base_fee_pips
        ),
        "max_dynamic_fee_pips": max_fee,
        "final_tick": previous_tick,
        "final_price": final_price,
    }


def scenarios() -> dict[str, list[Swap]]:
    return {
        "quiet_small_moves": [Swap(t) for t in (1, 2, 1, 0, -1, 0, 1, 0, -1, 0)],
        "steady_drift": [Swap(t) for t in range(25, 301, 25)],
        "oscillation": [Swap(100 if i % 2 == 0 else -100) for i in range(12)],
        "spike_then_quiet": [Swap(250)] + [Swap(250)] * 11,
        "range_exit_and_stay": [Swap(t) for t in (100, 200, 300, 400, 500, 600, 700)],
        "round_trip": [Swap(t) for t in (100, 200, 300, 200, 100, 0, -100, 0)],
    }


def run_checks() -> list[dict[str, float | int | str]]:
    results = [
        simulate(name, path)
        for name, path in scenarios().items()
    ]
    for result in results:
        assert float(result["dynamic_fee"]) + 1e-9 >= float(result["static_fee"])
        assert int(result["max_dynamic_fee_pips"]) <= (
            BASE_FEE_PIPS + 10_000
        ) <= MAX_PROTOCOL_FEE_PIPS
        assert float(result["turnover"]) >= 0
        assert int(result["active_swaps"]) <= int(result["swaps"])

    # Once a position is entirely out of range and price stops, the inventory
    # does not change, so no additional notional or fee revenue is manufactured.
    outside = simulate(
        "outside_range_quiet",
        [Swap(700), Swap(700), Swap(700)],
    )
    assert int(outside["active_swaps"]) == 1
    assert abs(float(outside["incremental_fee"])) < 1e-9

    # Sensitivity: fee bounds hold over several alpha/cap choices.
    for alpha in (500, 2_000, 5_000, 10_000):
        for cap in (1_000, 5_000, 10_000, 20_000):
            config = SimulationConfig(alpha_bps=alpha, max_surcharge_pips=cap)
            result = simulate("sensitivity", scenarios()["oscillation"], config)
            assert int(result["max_dynamic_fee_pips"]) <= config.base_fee_pips + cap
    return results


def main() -> None:
    results = run_checks()
    print(
        "scenario,swaps,active_swaps,turnover,static_fee,dynamic_fee,"
        "incremental_fee,inventory_vs_hodl,static_net_proxy,dynamic_net_proxy,"
        "mean_fee_pips,max_fee_pips,final_tick"
    )
    for r in results:
        print(
            f'{r["scenario"]},{r["swaps"]},{r["active_swaps"]},'
            f'{float(r["turnover"]):.6f},{float(r["static_fee"]):.6f},'
            f'{float(r["dynamic_fee"]):.6f},{float(r["incremental_fee"]):.6f},'
            f'{float(r["inventory_vs_hodl"]):.6f},{float(r["static_net_proxy"]):.6f},'
            f'{float(r["dynamic_net_proxy"]):.6f},{float(r["mean_dynamic_fee_pips"]):.2f},'
            f'{r["max_dynamic_fee_pips"]},{r["final_tick"]}'
        )
    print("PASS: inventory bounds, range exit, fee cap and 16 parameter combinations")
    print("LIMIT: synthetic fixed-range inventory/fee proxy; not market data or LP PnL")


if __name__ == "__main__":
    main()
