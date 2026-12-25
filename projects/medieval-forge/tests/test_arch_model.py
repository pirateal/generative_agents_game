import unittest

from tools.arch_model import ArchPointLoad, evaluate_parabolic_arch


class ArchModelTests(unittest.TestCase):
    def test_uniform_load_matches_parabolic_funicular_shape(self):
        result = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=0.20,
            voussoir_weights_n=[50.0] * 20,
        )
        self.assertTrue(result["stable"])
        self.assertTrue(result["thrust_line_within_ring"])
        self.assertAlmostEqual(result["left_vertical_reaction_n"], 500.0)
        self.assertAlmostEqual(result["right_vertical_reaction_n"], 500.0)
        self.assertAlmostEqual(result["horizontal_abutment_thrust_n"], 416.6666666667)
        self.assertLess(result["maximum_thrust_line_deviation_m"], 1e-8)

    def test_asymmetric_point_load_moves_abutment_reactions(self):
        result = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=0.25,
            voussoir_weights_n=[50.0] * 20,
            point_loads=[ArchPointLoad(2.0, 500.0)],
        )
        self.assertGreater(result["left_vertical_reaction_n"], result["right_vertical_reaction_n"])
        self.assertGreater(result["maximum_thrust_line_deviation_m"], 0.0)

    def test_heavy_off_centre_load_pushes_thrust_line_outside_thin_ring(self):
        result = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=0.20,
            voussoir_weights_n=[50.0] * 20,
            point_loads=[ArchPointLoad(2.5, 2000.0)],
        )
        self.assertFalse(result["thrust_line_within_ring"])
        self.assertFalse(result["stable"])

    def test_thicker_ring_contains_same_thrust_line(self):
        result = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=1.8,
            voussoir_weights_n=[50.0] * 20,
            point_loads=[ArchPointLoad(2.5, 2000.0)],
        )
        self.assertTrue(result["thrust_line_within_ring"])

    def test_loads_and_reactions_conserve_vertical_force(self):
        result = evaluate_parabolic_arch(
            span_m=8.0,
            rise_m=2.0,
            ring_thickness_m=0.8,
            voussoir_weights_n=[100.0] * 12,
            point_loads=[ArchPointLoad(1.0, 350.0), ArchPointLoad(6.5, 120.0)],
        )
        self.assertAlmostEqual(
            result["left_vertical_reaction_n"] + result["right_vertical_reaction_n"],
            result["total_vertical_load_n"],
            places=8,
        )

    def test_invalid_span_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "span_m must be positive"):
            evaluate_parabolic_arch(0.0, 2.0, 0.3, [10.0] * 4)

    def test_point_load_must_lie_within_arch_span(self):
        with self.assertRaisesRegex(ValueError, "within the arch span"):
            evaluate_parabolic_arch(
                5.0, 1.5, 0.3, [10.0] * 5, [ArchPointLoad(6.0, 100.0)]
            )


if __name__ == "__main__":
    unittest.main()
