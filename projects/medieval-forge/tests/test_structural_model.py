import unittest

from tools.structural_model import (
    Block,
    evaluate_combined_contact,
    evaluate_structure,
    evaluate_two_block_lateral_system,
    evaluate_rigid_block_stability,
    LateralMasonryCourse,
    evaluate_lateral_masonry_column,
    simulate_rigid_block_rocking,
    simulate_rigid_block_pivot_switching,
    evaluate_block_impact,
    simulate_bonded_masonry_stack_rocking,
)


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

    def test_combined_contact_biaxial_pressure_and_shear(self):
        result = evaluate_combined_contact(
            normal_force_n=100_000.0,
            shear_x_n=30_000.0,
            shear_z_n=40_000.0,
            moment_x_nm=-20_000.0,
            moment_z_nm=10_000.0,
            width_m=2.0,
            depth_m=2.0,
            friction_coefficient=0.60,
        )
        self.assertEqual(result["contact_state"], "full_compression")
        self.assertAlmostEqual(result["eccentricity_x_m"], 0.1)
        self.assertAlmostEqual(result["eccentricity_z_m"], 0.2)
        self.assertAlmostEqual(result["minimum_pressure_pa"], 2500.0)
        self.assertAlmostEqual(result["maximum_pressure_pa"], 47500.0)
        self.assertAlmostEqual(result["shear_demand_n"], 50000.0)
        self.assertAlmostEqual(result["shear_capacity_n"], 60000.0)
        self.assertTrue(result["bearing_ok"])
        self.assertTrue(result["sliding_ok"])
        self.assertTrue(result["stable"])

    def test_combined_contact_requires_partial_contact_for_large_biaxial_moment(self):
        result = evaluate_combined_contact(
            100_000.0, 0.0, 0.0, 0.0, 100_000.0, 2.0, 2.0
        )
        self.assertEqual(result["contact_state"], "partial_contact_required")
        self.assertFalse(result["bearing_ok"])
        self.assertFalse(result["stable"])
        self.assertLess(result["minimum_pressure_pa"], 0.0)

    def test_combined_contact_sliding_failure_uses_vector_shear_magnitude(self):
        result = evaluate_combined_contact(
            100_000.0, 40_000.0, 40_000.0, 0.0, 0.0, 2.0, 1.0,
            friction_coefficient=0.50,
        )
        self.assertAlmostEqual(result["shear_demand_n"], (40_000.0**2 * 2.0) ** 0.5)
        self.assertAlmostEqual(result["shear_capacity_n"], 50_000.0)
        self.assertFalse(result["sliding_ok"])
        self.assertFalse(result["stable"])

    def test_combined_contact_cohesion_adds_area_dependent_capacity(self):
        without = evaluate_combined_contact(
            100_000.0, 55_000.0, 0.0, 0.0, 0.0, 2.0, 1.0,
            friction_coefficient=0.50,
        )
        with_cohesion = evaluate_combined_contact(
            100_000.0, 55_000.0, 0.0, 0.0, 0.0, 2.0, 1.0,
            friction_coefficient=0.50, cohesion_pa=3_000.0,
        )
        self.assertFalse(without["sliding_ok"])
        self.assertTrue(with_cohesion["sliding_ok"])
        self.assertAlmostEqual(with_cohesion["cohesion_capacity_n"], 6_000.0)

    def test_combined_contact_open_joint_has_zero_shear_capacity(self):
        result = evaluate_combined_contact(
            0.0, 1000.0, 500.0, 0.0, 0.0, 2.0, 1.0
        )
        self.assertEqual(result["contact_state"], "open")
        self.assertEqual(result["shear_capacity_n"], 0.0)
        self.assertEqual(result["sliding_safety_factor"], 0.0)
        self.assertFalse(result["stable"])

    def test_combined_contact_rejects_invalid_parameters(self):
        with self.assertRaisesRegex(ValueError, "contact dimensions"):
            evaluate_combined_contact(1000.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0)
        with self.assertRaisesRegex(ValueError, "friction and cohesion"):
            evaluate_combined_contact(
                1000.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0,
                friction_coefficient=-0.1,
            )

    def test_two_block_lateral_system_transfers_shear_and_overturning(self):
        result = evaluate_two_block_lateral_system(
            lower_height_m=2.0,
            lower_width_m=3.0,
            lower_depth_m=2.0,
            lower_weight_n=100_000.0,
            upper_height_m=2.0,
            upper_width_m=2.0,
            upper_depth_m=2.0,
            upper_weight_n=200_000.0,
            lateral_force_x_n=50_000.0,
            lateral_force_z_n=0.0,
            lateral_load_height_m=1.0,
            friction_coefficient=0.60,
        )
        self.assertTrue(result["horizontal_force_conserved"])
        self.assertTrue(result["vertical_force_conserved"])
        self.assertAlmostEqual(result["total_vertical_reaction_n"], 300_000.0)
        self.assertAlmostEqual(
            result["interface_contact"]["eccentricity_x_m"], 0.25
        )
        self.assertAlmostEqual(
            result["footing_contact"]["eccentricity_x_m"], 0.50
        )
        self.assertTrue(result["interface_contact"]["stable"])
        self.assertTrue(result["footing_contact"]["stable"])
        self.assertTrue(result["stable"])

    def test_two_block_lateral_system_detects_interface_sliding(self):
        result = evaluate_two_block_lateral_system(
            2.0, 2.0, 2.0, 100_000.0,
            2.0, 2.0, 2.0, 50_000.0,
            lateral_force_x_n=40_000.0,
            lateral_load_height_m=1.0,
            friction_coefficient=0.30,
        )
        self.assertFalse(result["interface_contact"]["sliding_ok"])
        self.assertFalse(result["stable"])

    def test_two_block_lateral_system_detects_footing_overturning(self):
        result = evaluate_two_block_lateral_system(
            2.0, 2.0, 2.0, 100_000.0,
            2.0, 2.0, 2.0, 200_000.0,
            lateral_force_x_n=50_000.0,
            lateral_load_height_m=1.0,
            friction_coefficient=0.60,
        )
        self.assertTrue(result["interface_contact"]["stable"])
        self.assertEqual(
            result["footing_contact"]["contact_state"],
            "partial_contact_required",
        )
        self.assertFalse(result["footing_contact"]["bearing_ok"])
        self.assertFalse(result["stable"])

    def test_two_block_lateral_system_rejects_load_outside_upper_block(self):
        with self.assertRaisesRegex(ValueError, "lateral load height"):
            evaluate_two_block_lateral_system(
                2.0, 2.0, 2.0, 100_000.0,
                2.0, 2.0, 2.0, 200_000.0,
                lateral_force_x_n=10_000.0,
                lateral_load_height_m=2.1,
            )

    def test_rigid_block_quasi_static_rocking_and_sliding_pass(self):
        result = evaluate_rigid_block_stability(
            weight_n=100_000.0,
            width_m=2.0,
            depth_m=2.0,
            height_m=3.0,
            shear_x_n=10_000.0,
            shear_z_n=5_000.0,
            load_height_m=1.0,
            friction_coefficient=0.60,
        )
        self.assertAlmostEqual(result["rocking_ratio_x"], 0.05)
        self.assertAlmostEqual(result["rocking_ratio_z"], 0.10)
        self.assertAlmostEqual(result["rocking_interaction"], 0.15)
        self.assertEqual(result["rocking_state"], "no_rocking")
        self.assertTrue(result["sliding_ok"])
        self.assertTrue(result["stable"])

    def test_rigid_block_detects_incipient_rocking_at_edge(self):
        result = evaluate_rigid_block_stability(
            100_000.0, 2.0, 2.0, 2.0,
            shear_x_n=50_000.0, load_height_m=2.0,
        )
        self.assertAlmostEqual(result["rocking_interaction"], 1.0)
        self.assertEqual(result["rocking_state"], "incipient_rocking")
        self.assertTrue(result["rocking_onset"])
        self.assertFalse(result["rocking_ok"])
        self.assertFalse(result["stable"])

    def test_rigid_block_detects_biaxial_overturning_interaction(self):
        safe = evaluate_rigid_block_stability(
            100_000.0, 2.0, 2.0, 2.0,
            shear_x_n=40_000.0, shear_z_n=40_000.0, load_height_m=1.0,
        )
        unstable = evaluate_rigid_block_stability(
            100_000.0, 2.0, 2.0, 2.0,
            shear_x_n=60_000.0, shear_z_n=60_000.0, load_height_m=1.0,
        )
        self.assertAlmostEqual(safe["rocking_interaction"], 0.8)
        self.assertTrue(safe["rocking_ok"])
        self.assertAlmostEqual(unstable["rocking_interaction"], 1.2)
        self.assertEqual(unstable["rocking_state"], "overturning")
        self.assertFalse(unstable["rocking_ok"])

    def test_rigid_block_detects_sliding_without_rocking(self):
        result = evaluate_rigid_block_stability(
            100_000.0, 4.0, 3.0, 2.0,
            shear_x_n=50_000.0, load_height_m=0.25,
            friction_coefficient=0.30,
        )
        self.assertTrue(result["rocking_ok"])
        self.assertFalse(result["sliding_ok"])
        self.assertFalse(result["stable"])

    def test_three_course_lateral_column_accumulates_each_load_at_correct_height(self):
        result = evaluate_lateral_masonry_column([
            LateralMasonryCourse(2.0, 3.0, 2.0, 100_000.0),
            LateralMasonryCourse(
                2.0, 2.0, 2.0, 100_000.0,
                lateral_force_z_n=5_000.0,
                load_height_m=0.5,
            ),
            LateralMasonryCourse(
                2.0, 2.0, 2.0, 100_000.0,
                lateral_force_x_n=10_000.0,
                load_height_m=1.0,
            ),
        ])
        self.assertEqual(result["course_count"], 3)
        self.assertEqual(result["joint_count"], 2)
        top_joint, lower_joint = result["joint_results"]
        self.assertAlmostEqual(top_joint["normal_force_n"], 100_000.0)
        self.assertAlmostEqual(top_joint["shear_x_n"], 10_000.0)
        self.assertAlmostEqual(top_joint["shear_z_n"], 0.0)
        self.assertAlmostEqual(top_joint["moment_z_nm"], 10_000.0)
        self.assertAlmostEqual(lower_joint["normal_force_n"], 200_000.0)
        self.assertAlmostEqual(lower_joint["shear_x_n"], 10_000.0)
        self.assertAlmostEqual(lower_joint["shear_z_n"], 5_000.0)
        self.assertAlmostEqual(lower_joint["moment_x_nm"], -2_500.0)
        self.assertAlmostEqual(lower_joint["moment_z_nm"], 30_000.0)
        self.assertAlmostEqual(result["total_vertical_reaction_n"], 300_000.0)
        self.assertAlmostEqual(result["base_overturning_moment_x_nm"], -12_500.0)
        self.assertAlmostEqual(result["base_overturning_moment_z_nm"], 50_000.0)
        self.assertTrue(result["all_horizontal_forces_conserved"])
        self.assertTrue(result["footing_contact"]["stable"])
        self.assertTrue(result["stable"])

    def test_lateral_column_detects_upper_joint_sliding(self):
        result = evaluate_lateral_masonry_column([
            LateralMasonryCourse(2.0, 2.0, 2.0, 100_000.0),
            LateralMasonryCourse(
                2.0, 2.0, 2.0, 50_000.0,
                lateral_force_x_n=40_000.0,
                load_height_m=1.0,
            ),
        ], friction_coefficient=0.30)
        self.assertFalse(result["joint_results"][0]["contact"]["sliding_ok"])
        self.assertFalse(result["stable"])

    def test_lateral_column_detects_footing_overturning(self):
        result = evaluate_lateral_masonry_column([
            LateralMasonryCourse(2.0, 2.0, 2.0, 100_000.0),
            LateralMasonryCourse(2.0, 2.0, 2.0, 100_000.0),
            LateralMasonryCourse(
                2.0, 2.0, 2.0, 100_000.0,
                lateral_force_x_n=50_000.0,
                load_height_m=2.0,
            ),
        ])
        self.assertEqual(
            result["footing_contact"]["contact_state"],
            "partial_contact_required",
        )
        self.assertFalse(result["stable"])

    def test_lateral_column_rejects_load_height_outside_course(self):
        with self.assertRaisesRegex(ValueError, "load height"):
            evaluate_lateral_masonry_column([
                LateralMasonryCourse(2.0, 2.0, 2.0, 100_000.0),
                LateralMasonryCourse(
                    2.0, 2.0, 2.0, 100_000.0,
                    lateral_force_x_n=10_000.0,
                    load_height_m=2.1,
                ),
            ])

    def test_dynamic_rocking_stays_at_rest_below_static_threshold(self):
        result = simulate_rigid_block_rocking(
            mass_kg=1000.0, width_m=2.0, height_m=2.0,
            outward_force_n=4000.0, load_height_m=2.0,
            duration_s=0.2, time_step_s=0.001,
        )
        self.assertEqual(result["state"], "resting")
        self.assertEqual(result["maximum_angle_rad"], 0.0)
        self.assertTrue(result["stable"])

    def test_dynamic_rocking_starts_above_static_threshold(self):
        result = simulate_rigid_block_rocking(
            mass_kg=1000.0, width_m=2.0, height_m=2.0,
            outward_force_n=6000.0, load_height_m=2.0,
            duration_s=0.2, time_step_s=0.001,
        )
        self.assertEqual(result["state"], "rocking")
        self.assertGreater(result["maximum_angle_rad"], 0.0)
        self.assertFalse(result["stable"])

    def test_dynamic_rocking_subcritical_initial_energy_returns_to_base(self):
        result = simulate_rigid_block_rocking(
            mass_kg=100.0, width_m=1.0, height_m=2.0,
            initial_angular_velocity_rad_s=0.8,
            duration_s=2.0, time_step_s=0.0005,
        )
        self.assertEqual(result["state"], "returned_to_base")
        self.assertLess(result["maximum_angle_rad"], result["critical_angle_rad"])
        self.assertGreater(result["impact_energy_loss_j"], 0.0)
        self.assertTrue(result["stable"])

    def test_dynamic_rocking_supercritical_energy_overturns(self):
        result = simulate_rigid_block_rocking(
            mass_kg=100.0, width_m=1.0, height_m=2.0,
            initial_angular_velocity_rad_s=1.5,
            duration_s=2.0, time_step_s=0.0005,
        )
        self.assertEqual(result["state"], "overturning")
        self.assertGreaterEqual(result["maximum_angle_rad"], result["critical_angle_rad"])
        self.assertFalse(result["stable"])

    def test_dynamic_rocking_energy_balance_converges_with_smaller_time_step(self):
        coarse = simulate_rigid_block_rocking(
            100.0, 1.0, 2.0, initial_angular_velocity_rad_s=0.8,
            duration_s=0.2, time_step_s=0.002,
        )
        fine = simulate_rigid_block_rocking(
            100.0, 1.0, 2.0, initial_angular_velocity_rad_s=0.8,
            duration_s=0.2, time_step_s=0.001,
        )
        self.assertLess(abs(fine["energy_balance_residual_j"]), abs(coarse["energy_balance_residual_j"]))
        self.assertLess(abs(fine["energy_balance_residual_j"]), 0.2)
        self.assertAlmostEqual(
            coarse["maximum_angle_rad"], fine["maximum_angle_rad"], delta=0.002
        )

    def test_dynamic_rocking_damping_reduces_excursion(self):
        undamped = simulate_rigid_block_rocking(
            100.0, 1.0, 2.0, initial_angular_velocity_rad_s=0.8,
            duration_s=0.2, time_step_s=0.001,
        )
        damped = simulate_rigid_block_rocking(
            100.0, 1.0, 2.0, initial_angular_velocity_rad_s=0.8,
            damping_nms=50.0, duration_s=0.2, time_step_s=0.001,
        )
        self.assertLess(damped["maximum_angle_rad"], undamped["maximum_angle_rad"])
        self.assertGreater(damped["damping_energy_j"], 0.0)

    def test_dynamic_rocking_rejects_invalid_inputs(self):
        with self.assertRaisesRegex(ValueError, "time step"):
            simulate_rigid_block_rocking(100.0, 1.0, 2.0, time_step_s=0.1)
        with self.assertRaisesRegex(ValueError, "load height"):
            simulate_rigid_block_rocking(100.0, 1.0, 2.0, load_height_m=2.1)

    def test_pivot_switching_uses_geometry_based_restitution_and_settles(self):
        result = simulate_rigid_block_pivot_switching(
            100.0, 1.0, 2.0,
            initial_angular_velocity_rad_s=0.8,
            duration_s=5.0, time_step_s=0.001,
        )
        self.assertAlmostEqual(result["impact_restitution"], 0.70)
        self.assertEqual(result["state"], "settled")
        self.assertGreater(result["impact_count"], 1)
        self.assertEqual(result["pivot_switch_count"], result["impact_count"])
        self.assertGreater(result["impact_energy_loss_j"], 0.0)
        self.assertLess(abs(result["energy_balance_residual_j"]), 2.0)
        self.assertTrue(result["stable"])

    def test_pivot_switching_zero_restitution_stops_on_first_landing(self):
        result = simulate_rigid_block_pivot_switching(
            100.0, 1.0, 2.0,
            initial_angular_velocity_rad_s=0.8,
            impact_restitution=0.0,
            duration_s=3.0, time_step_s=0.001,
        )
        self.assertEqual(result["state"], "settled")
        self.assertEqual(result["impact_count"], 1)
        self.assertEqual(result["final_angular_velocity_rad_s"], 0.0)

    def test_pivot_switching_energy_and_step_size_converge(self):
        coarse = simulate_rigid_block_pivot_switching(
            100.0, 1.0, 2.0,
            initial_angular_velocity_rad_s=0.8,
            duration_s=5.0, time_step_s=0.002,
        )
        fine = simulate_rigid_block_pivot_switching(
            100.0, 1.0, 2.0,
            initial_angular_velocity_rad_s=0.8,
            duration_s=5.0, time_step_s=0.001,
        )
        self.assertEqual(coarse["state"], fine["state"])
        self.assertLessEqual(abs(coarse["impact_count"] - fine["impact_count"]), 1)
        self.assertLess(abs(fine["energy_balance_residual_j"]), abs(coarse["energy_balance_residual_j"]))
        self.assertLess(abs(fine["energy_balance_residual_j"]), 2.0)

    def test_pivot_switching_reverses_pivot_for_opposite_initial_side(self):
        result = simulate_rigid_block_pivot_switching(
            100.0, 1.0, 2.0,
            initial_pivot_side=-1,
            initial_angular_velocity_rad_s=0.8,
            duration_s=1.5, time_step_s=0.001,
        )
        self.assertEqual(result["initial_pivot_side"], -1)
        self.assertEqual(result["final_pivot_side"], 1)
        self.assertGreater(result["impact_count"], 0)

    def test_pivot_switching_rejects_invalid_impact_parameters(self):
        with self.assertRaisesRegex(ValueError, "pivot side"):
            simulate_rigid_block_pivot_switching(
                100.0, 1.0, 2.0, initial_pivot_side=0
            )
        with self.assertRaisesRegex(ValueError, "impact restitution"):
            simulate_rigid_block_pivot_switching(
                100.0, 1.0, 2.0, impact_restitution=1.2
            )

    def test_invalid_material_parameters_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "mass_kg must be positive"):
            Block("bad", (0, 0, 0), mass_kg=0.0)

    def test_invalid_dimensions_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "dimensions_cells"):
            Block("bad", (0, 0, 0), dimensions_cells=(2, 0, 1))


    def test_two_block_impact_conserves_momentum_and_restitution(self):
        r = evaluate_block_impact(2.0, 2.0, (3.0, 0.0), (0.0, 0.0), (1.0, 0.0), 0.5)
        self.assertEqual(r["state"], "impact")
        self.assertAlmostEqual(r["normal_impulse_n_s"], 4.5)
        self.assertAlmostEqual(r["velocity_a_after_m_s"][0], 0.75)
        self.assertAlmostEqual(r["velocity_b_after_m_s"][0], 2.25)
        self.assertAlmostEqual(r["kinetic_energy_loss_j"], 3.375)
        self.assertLess(r["momentum_residual_kg_m_s"], 1e-12)

    def test_two_block_impact_preserves_tangential_velocity(self):
        r = evaluate_block_impact(2.0, 2.0, (3.0, 4.0), (0.0, -2.0), (7.0, 0.0), 0.5)
        self.assertAlmostEqual(r["velocity_a_after_m_s"][1], 4.0)
        self.assertAlmostEqual(r["velocity_b_after_m_s"][1], -2.0)
        self.assertLess(r["momentum_residual_kg_m_s"], 1e-12)

    def test_elastic_impact_conserves_kinetic_energy(self):
        r = evaluate_block_impact(2.0, 2.0, (3.0, 0.0), (0.0, 0.0), (1.0, 0.0), 1.0)
        self.assertAlmostEqual(r["kinetic_energy_loss_j"], 0.0, places=10)
        self.assertAlmostEqual(r["velocity_a_after_m_s"][0], 0.0)
        self.assertAlmostEqual(r["velocity_b_after_m_s"][0], 3.0)

    def test_separating_blocks_receive_no_impulse(self):
        r = evaluate_block_impact(2.0, 5.0, (-1.0, 0.0), (2.0, 0.0), (1.0, 0.0), 0.5)
        self.assertEqual(r["state"], "separating")
        self.assertEqual(r["normal_impulse_n_s"], 0.0)

    def test_block_impact_rejects_invalid_inputs(self):
        with self.assertRaisesRegex(ValueError, "masses must be positive"):
            evaluate_block_impact(0.0, 1.0, (1.0, 0.0), (0.0, 0.0), (1.0, 0.0))
        with self.assertRaisesRegex(ValueError, "contact normal"):
            evaluate_block_impact(1.0, 1.0, (1.0, 0.0), (0.0, 0.0), (0.0, 0.0))
        with self.assertRaisesRegex(ValueError, "restitution"):
            evaluate_block_impact(1.0, 1.0, (1.0, 0.0), (0.0, 0.0), (1.0, 0.0), 1.1)


    def test_bonded_two_course_stack_checks_joint_equilibrium_and_energy(self):
        courses = [
            LateralMasonryCourse(1.0, 1.0, 1.0, 10000.0),
            LateralMasonryCourse(1.0, 1.0, 1.0, 5000.0, lateral_force_x_n=1000.0),
        ]
        result = simulate_bonded_masonry_stack_rocking(
            courses,
            initial_angular_velocity_rad_s=0.4,
            time_step_s=0.0001,
        )
        joint = result["joint_results"][0]
        self.assertEqual(result["course_count"], 2)
        self.assertAlmostEqual(joint["normal_force_n"], 5000.0)
        self.assertAlmostEqual(joint["shear_x_n"], 1000.0)
        self.assertAlmostEqual(joint["moment_z_nm"], 500.0)
        self.assertAlmostEqual(result["base_overturning_moment_z_nm"], 1500.0)
        self.assertTrue(result["interface_equilibrium_ok"])
        self.assertTrue(result["all_interfaces_stable"])
        self.assertLess(result["maximum_interface_force_residual_n"], 1e-8)
        self.assertLess(result["maximum_interface_moment_residual_nm"], 1e-8)
        self.assertLess(abs(result["energy_balance_residual_j"]), 2.0)

    def test_bonded_stack_restitution_uses_composite_inertia(self):
        courses = [
            LateralMasonryCourse(1.0, 1.0, 1.0, 10000.0),
            LateralMasonryCourse(1.0, 1.0, 1.0, 5000.0),
        ]
        result = simulate_bonded_masonry_stack_rocking(courses, initial_angular_velocity_rad_s=0.4)
        expected = max(0.0, min(1.0, 1.0 - 2.0 * result["total_mass_kg"] * 0.25 / result["inertia_about_toe_kg_m2"]))
        self.assertAlmostEqual(result["impact_restitution"], expected)
        self.assertEqual(result["impact_count"], result["pivot_switch_count"])

    def test_bonded_stack_reports_unstable_joint_and_rejects_out_of_plane_loads(self):
        unstable = simulate_bonded_masonry_stack_rocking([
            LateralMasonryCourse(1.0, 1.0, 1.0, 10000.0),
            LateralMasonryCourse(1.0, 1.0, 1.0, 5000.0, lateral_force_x_n=3000.0),
        ], duration_s=0.1)
        self.assertFalse(unstable["all_interfaces_stable"])
        self.assertFalse(unstable["structurally_valid_as_masonry_stack"])
        with self.assertRaisesRegex(ValueError, "out-of-plane"):
            simulate_bonded_masonry_stack_rocking([
                LateralMasonryCourse(1.0, 1.0, 1.0, 10000.0),
                LateralMasonryCourse(1.0, 1.0, 1.0, 5000.0, lateral_force_z_n=100.0),
            ])


if __name__ == "__main__":
    unittest.main()
