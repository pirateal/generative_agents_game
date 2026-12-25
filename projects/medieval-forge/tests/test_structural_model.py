import unittest

from tools.structural_model import Block, evaluate_structure


class StructuralModelTests(unittest.TestCase):
    def test_single_ground_block_is_stable(self):
        result = evaluate_structure([Block("base", (0, 0, 0))])
        self.assertTrue(result["base"]["supported"])
        self.assertTrue(result["base"]["stable"])

    def test_vertical_stack_transfers_all_weight_to_foundation(self):
        blocks = [
            Block("base", (0, 0, 0)),
            Block("middle", (0, 1, 0)),
            Block("top", (0, 2, 0)),
        ]
        result = evaluate_structure(blocks)

        expected_foundation_load = sum(block.mass_kg for block in blocks) * 9.80665
        self.assertAlmostEqual(
            result["base"]["applied_load_n"], expected_foundation_load, places=5
        )
        self.assertTrue(all(item["stable"] for item in result.values()))

    def test_missing_support_causes_failure(self):
        result = evaluate_structure([Block("floating", (0, 2, 0))])
        self.assertFalse(result["floating"]["supported"])
        self.assertFalse(result["floating"]["stable"])

    def test_failed_foundation_propagates_to_blocks_above(self):
        weak = Block(
            "weak_base",
            (0, 0, 0),
            mass_kg=100.0,
            compressive_strength_pa=100.0,
            bearing_area_m2=0.1,
            joint_efficiency=0.1,
        )
        top = Block("top", (0, 1, 0))
        result = evaluate_structure([weak, top])

        self.assertFalse(result["weak_base"]["stable"])
        self.assertFalse(result["top"]["supported"])
        self.assertFalse(result["top"]["stable"])

    def test_independent_columns_do_not_share_load(self):
        blocks = [
            Block("left_base", (0, 0, 0)),
            Block("left_top", (0, 1, 0)),
            Block("right_base", (2, 0, 0)),
        ]
        result = evaluate_structure(blocks)

        self.assertAlmostEqual(
            result["right_base"]["applied_load_n"], 2200.0 * 9.80665
        )
        self.assertTrue(result["right_base"]["stable"])

    def test_duplicate_cells_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "duplicate occupied cell"):
            evaluate_structure(
                [Block("a", (1, 0, 1)), Block("b", (1, 0, 1))]
            )

    def test_invalid_material_parameters_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "mass_kg must be positive"):
            Block("bad", (0, 0, 0), mass_kg=0.0)


if __name__ == "__main__":
    unittest.main()
