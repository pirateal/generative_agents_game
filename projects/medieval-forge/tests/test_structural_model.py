import unittest

from tools.structural_model import Block, evaluate_structure


class StructuralModelTests(unittest.TestCase):
    def test_single_ground_block_is_stable(self):
        result = evaluate_structure([Block("base", (0, 0, 0))])
        self.assertTrue(result["base"]["supported"])
        self.assertTrue(result["base"]["stable"])
        self.assertTrue(result["base"]["middle_third_ok"])

    def test_vertical_stack_transfers_all_weight_to_foundation(self):
        blocks = [
            Block("base", (0, 0, 0)),
            Block("middle", (0, 1, 0)),
            Block("top", (0, 2, 0)),
        ]
        result = evaluate_structure(blocks)
        expected = sum(block.mass_kg for block in blocks) * 9.80665
        self.assertAlmostEqual(result["base"]["applied_load_n"], expected, places=5)
        self.assertTrue(all(item["stable"] for item in result.values()))

    def test_upper_block_shares_load_between_two_supports(self):
        blocks = [
            Block("left", (0, 0, 0)),
            Block("right", (1, 0, 0)),
            Block("lintel", (0, 1, 0), bearing_area_m2=1.84,
                  dimensions_cells=(2, 1, 1)),
        ]
        result = evaluate_structure(blocks)
        upper_weight = 2200.0 * 9.80665
        expected_reaction = (2200.0 + 1100.0) * 9.80665
        self.assertTrue(result["lintel"]["supported"])
        self.assertEqual(result["lintel"]["support_count"], 2)
        self.assertEqual(result["lintel"]["support_ids"], ["left", "right"])
        self.assertAlmostEqual(result["left"]["applied_load_n"], expected_reaction)
        self.assertAlmostEqual(result["right"]["applied_load_n"], expected_reaction)
        total_reaction = (
            result["left"]["applied_load_n"] + result["right"]["applied_load_n"]
        )
        total_weight = sum(block.mass_kg for block in blocks) * 9.80665
        self.assertAlmostEqual(total_reaction, total_weight, places=5)
        self.assertAlmostEqual(result["lintel"]["applied_load_n"], upper_weight)

    def test_unequal_support_areas_receive_proportional_load(self):
        blocks = [
            Block("left_support", (0, 0, 0)),
            Block("wide_support", (1, 0, 0), mass_kg=4400.0,
                  bearing_area_m2=1.84, dimensions_cells=(2, 1, 1)),
            Block("upper", (0, 1, 0), bearing_area_m2=2.76,
                  dimensions_cells=(3, 1, 1)),
        ]
        result = evaluate_structure(blocks)
        upper_weight = 2200.0 * 9.80665
        left_added = result["left_support"]["applied_load_n"] - 2200.0 * 9.80665
        wide_added = result["wide_support"]["applied_load_n"] - 4400.0 * 9.80665
        self.assertAlmostEqual(left_added, upper_weight / 3.0, places=5)
        self.assertAlmostEqual(wide_added, upper_weight * 2.0 / 3.0, places=5)

    def test_partial_support_coverage_causes_failure(self):
        blocks = [
            Block("left_base", (0, 0, 0)),
            Block("overhanging_upper", (0, 1, 0), bearing_area_m2=1.84,
                  dimensions_cells=(2, 1, 1)),
        ]
        result = evaluate_structure(blocks)
        self.assertFalse(result["overhanging_upper"]["supported"])
        self.assertFalse(result["overhanging_upper"]["stable"])
        self.assertAlmostEqual(result["overhanging_upper"]["contact_area_m2"], 1.0)

    def test_eccentric_load_outside_middle_third_fails_base(self):
        base = Block(
            "base", (0, 0, 0), mass_kg=1000.0,
            bearing_area_m2=3.0, dimensions_cells=(3, 1, 1),
        )
        upper = Block("upper", (2, 1, 0), mass_kg=2200.0)
        result = evaluate_structure([base, upper])
        self.assertGreater(abs(result["base"]["eccentricity_x_m"]), 0.5)
        self.assertFalse(result["base"]["middle_third_ok"])
        self.assertLess(result["base"]["minimum_pressure_pa"], 0.0)
        self.assertFalse(result["base"]["stable"])

    def test_eccentric_load_inside_middle_third_remains_stable(self):
        base = Block(
            "base", (0, 0, 0), mass_kg=1000.0,
            bearing_area_m2=3.0, dimensions_cells=(3, 1, 1),
        )
        upper = Block("upper", (2, 1, 0), mass_kg=300.0)
        result = evaluate_structure([base, upper])
        self.assertLessEqual(abs(result["base"]["eccentricity_x_m"]), 0.5)
        self.assertTrue(result["base"]["middle_third_ok"])
        self.assertTrue(result["base"]["stable"])

    def test_reactions_conserve_horizontal_first_moment(self):
        blocks = [
            Block("left", (0, 0, 0)),
            Block("right", (1, 0, 0)),
            Block("cap", (0, 1, 0), mass_kg=4400.0,
                  bearing_area_m2=1.84, dimensions_cells=(2, 1, 1)),
            Block("upper_right", (1, 2, 0), mass_kg=2200.0),
        ]
        result = evaluate_structure(blocks)
        total_force = sum(result[item]["applied_load_n"] for item in ("left", "right"))
        total_moment = sum(
            result[item]["applied_load_n"] * result[item]["applied_resultant_x_m"]
            for item in ("left", "right")
        )
        expected_force = sum(block.mass_kg for block in blocks) * 9.80665
        expected_moment = sum(
            block.mass_kg * 9.80665
            * (block.cell[0] + block.dimensions_cells[0] / 2.0)
            for block in blocks
        )
        self.assertAlmostEqual(total_force, expected_force, places=5)
        self.assertAlmostEqual(total_moment, expected_moment, places=5)
        self.assertNotAlmostEqual(
            result["left"]["applied_load_n"], result["right"]["applied_load_n"]
        )

    def test_failed_support_propagates_to_multi_supported_block(self):
        weak = Block(
            "weak_base", (0, 0, 0), mass_kg=100.0,
            compressive_strength_pa=100.0, bearing_area_m2=0.1,
            joint_efficiency=0.1,
        )
        strong = Block("strong_base", (1, 0, 0))
        upper = Block("upper", (0, 1, 0), bearing_area_m2=1.84,
                      dimensions_cells=(2, 1, 1))
        result = evaluate_structure([weak, strong, upper])
        self.assertFalse(result["weak_base"]["stable"])
        self.assertTrue(result["strong_base"]["stable"])
        self.assertFalse(result["upper"]["supported"])
        self.assertFalse(result["upper"]["stable"])

    def test_supporting_blocks_may_be_taller_than_one_grid_cell(self):
        blocks = [
            Block("pier", (0, 0, 0), dimensions_cells=(1, 2, 1)),
            Block("cap", (0, 2, 0)),
        ]
        result = evaluate_structure(blocks)
        self.assertTrue(result["cap"]["supported"])
        self.assertTrue(result["cap"]["stable"])
        self.assertEqual(result["cap"]["support_ids"], ["pier"])

    def test_large_ground_foundation_supports_several_independent_piers(self):
        foundation = Block(
            "foundation", (0, 0, 0), mass_kg=2200.0 * 16.0,
            bearing_area_m2=0.92 * 16.0, dimensions_cells=(4, 1, 4),
        )
        piers = [
            Block("pier_nw", (0, 1, 0), mass_kg=2200.0 * 2.0, dimensions_cells=(1, 2, 1)),
            Block("pier_ne", (3, 1, 0), mass_kg=2200.0 * 2.0, dimensions_cells=(1, 2, 1)),
            Block("pier_sw", (0, 1, 3), mass_kg=2200.0 * 2.0, dimensions_cells=(1, 2, 1)),
            Block("pier_se", (3, 1, 3), mass_kg=2200.0 * 2.0, dimensions_cells=(1, 2, 1)),
        ]
        result = evaluate_structure([foundation, *piers])
        self.assertTrue(result["foundation"]["stable"])
        self.assertEqual(result["foundation"]["support_count"], 0)
        self.assertTrue(all(
            result[pier.block_id]["stable"]
            and result[pier.block_id]["support_ids"] == ["foundation"]
            for pier in piers
        ))
        expected_load = sum(block.mass_kg for block in [foundation, *piers]) * 9.80665
        self.assertAlmostEqual(result["foundation"]["applied_load_n"], expected_load, places=5)

    def test_independent_columns_do_not_share_load(self):
        result = evaluate_structure([
            Block("left_base", (0, 0, 0)),
            Block("left_top", (0, 1, 0)),
            Block("right_base", (2, 0, 0)),
        ])
        self.assertAlmostEqual(
            result["right_base"]["applied_load_n"], 2200.0 * 9.80665
        )
        self.assertTrue(result["right_base"]["stable"])

    def test_overlapping_block_volumes_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "overlapping block volumes"):
            evaluate_structure([
                Block("a", (0, 0, 0), dimensions_cells=(2, 1, 1)),
                Block("b", (1, 0, 0)),
            ])

    def test_duplicate_ids_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "block_id values must be unique"):
            evaluate_structure([
                Block("same", (0, 0, 0)), Block("same", (2, 0, 0))
            ])

    def test_invalid_material_parameters_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "mass_kg must be positive"):
            Block("bad", (0, 0, 0), mass_kg=0.0)

    def test_invalid_dimensions_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "dimensions_cells"):
            Block("bad", (0, 0, 0), dimensions_cells=(2, 0, 1))


if __name__ == "__main__":
    unittest.main()
