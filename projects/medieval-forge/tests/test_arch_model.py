import unittest

from tools.arch_model import (
    ArchPointLoad,
    evaluate_abutment_stability,
    evaluate_parabolic_arch,
)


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
            ring_thickness_m=3.2,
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


    def test_narrow_arch_abutment_fails_sliding_and_overturning(self):
        arch = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=0.8,
            voussoir_weights_n=[(2200.0 * 0.4) * 9.80665] * 20,
        )
        pier = evaluate_abutment_stability(
            vertical_reaction_n=arch["left_vertical_reaction_n"],
            horizontal_thrust_n=arch["horizontal_abutment_thrust_n"],
            width_m=1.0,
            depth_m=1.0,
            height_m=1.0,
            density_kg_m3=2200.0,
            friction_coefficient=0.60,
        )
        self.assertFalse(pier["sliding_ok"])
        self.assertFalse(pier["overturning_ok"])
        self.assertFalse(pier["stable"])

    def test_three_metre_arch_abutment_passes_basic_checks(self):
        arch = evaluate_parabolic_arch(
            span_m=10.0,
            rise_m=3.0,
            ring_thickness_m=0.8,
            voussoir_weights_n=[(2200.0 * 0.4) * 9.80665] * 20,
        )
        pier = evaluate_abutment_stability(
            vertical_reaction_n=arch["left_vertical_reaction_n"],
            horizontal_thrust_n=arch["horizontal_abutment_thrust_n"],
            width_m=3.0,
            depth_m=1.0,
            height_m=1.0,
            density_kg_m3=2200.0,
            friction_coefficient=0.60,
        )
        self.assertGreater(pier["sliding_safety_factor"], 1.0)
        self.assertGreater(pier["overturning_safety_factor"], 1.0)
        self.assertTrue(pier["stable"])

    def test_invalid_abutment_dimensions_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "abutment dimensions"):
            evaluate_abutment_stability(100.0, 100.0, 0.0, 1.0, 1.0)


if __name__ == "__main__":
    unittest.main()
