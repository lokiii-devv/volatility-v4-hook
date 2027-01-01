import unittest

from scripts.volatility_lp_inventory_simulation import (
    SimulationConfig,
    Swap,
    inventory_at_tick,
    run_checks,
    simulate,
)


class ConcentratedLiquiditySimulationTest(unittest.TestCase):
    def test_inventory_is_nonnegative_across_range(self):
        config = SimulationConfig()
        for tick in (-900, -500, -250, 0, 250, 500, 900):
            inventory = inventory_at_tick(tick, config)
            self.assertGreaterEqual(inventory.amount0, 0)
            self.assertGreaterEqual(inventory.amount1, 0)

    def test_out_of_range_position_is_single_sided(self):
        config = SimulationConfig()
        below = inventory_at_tick(-700, config)
        above = inventory_at_tick(700, config)
        self.assertGreater(below.amount0, 0)
        self.assertEqual(below.amount1, 0)
        self.assertEqual(above.amount0, 0)
        self.assertGreater(above.amount1, 0)

    def test_no_price_movement_does_not_create_fake_turnover(self):
        result = simulate("flat", [Swap(0), Swap(0), Swap(0)])
        self.assertEqual(result["turnover"], 0)
        self.assertEqual(result["static_fee"], 0)
        self.assertEqual(result["dynamic_fee"], 0)

    def test_reproducible_stress_and_sensitivity_checks(self):
        first = run_checks()
        second = run_checks()
        self.assertEqual(first, second)
        self.assertEqual(len(first), 6)


if __name__ == "__main__":
    unittest.main()
