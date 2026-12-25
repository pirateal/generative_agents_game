import json
import unittest

from factory.worker import (
    WORKERS,
    arch_thrust_sweep,
    arch_profile_sweep,
    foundation_bearing_sweep,
    joint_contact_sweep,
    masonry_stack_sweep,
    adjacent_column_lintel_sweep,
    combined_contact_sweep,
    two_block_lateral_sweep,
    rigid_block_rocking_sweep,
    lateral_masonry_column_sweep,
    rigid_block_dynamic_rocking_sweep,
    rigid_block_pivot_switching_sweep,
    block_impact_sweep,
    bonded_stack_rocking_sweep,
    cpu_scale_benchmark,
    eccentricity_middle_third_sweep,
    load_path_scaling,
    multi_contact_load_sharing,
    masonry_contact_topology,
    material_sensitivity,
    world_chunking,
)


class ResearchFactoryTests(unittest.TestCase):
    def test_worker_queue_contains_five_cpu_workers(self):
        self.assertEqual(len(WORKERS), 5)
        self.assertEqual(set(WORKERS), {
            "load_path_scaling",
            "material_sensitivity",
            "masonry_contact_topology",
            "world_chunking",
            "cpu_scale_benchmark",
        })

    def test_vertical_load_sweep_conserves_force(self):
        result = load_path_scaling()
        self.assertTrue(result["all_loads_conserved"])
        self.assertEqual(result["cases"], 40)

    def test_arch_thrust_sweep_conserves_abutment_reactions(self):
        result = arch_thrust_sweep()
        self.assertEqual(result["cases"], 432)
        self.assertTrue(result["all_vertical_reactions_conserved"])
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)
        self.assertGreater(result["abutment_stable_case_count"], 0)
        self.assertGreater(result["abutment_unstable_case_count"], 0)

    def test_arch_profile_sweep_compares_four_profiles(self):
        result = arch_profile_sweep()
        self.assertEqual(result["cases"], 270)
        self.assertTrue(result["all_vertical_reactions_conserved"])
        self.assertEqual(set(result["by_profile"]), {
            "parabolic", "pointed", "segmental", "round"
        })
        self.assertEqual(result["by_profile"]["round"]["cases"], 27)
        self.assertTrue(all(
            result["by_profile"][name]["cases"] == 81
            for name in ("parabolic", "pointed", "segmental")
        ))
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)

    def test_masonry_stack_sweep_conserves_joint_resultants(self):
        result = masonry_stack_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 1350)
        self.assertEqual(result["joint_checks"], 2700)
        self.assertTrue(result["all_resultants_conserved"])
        self.assertLess(result["maximum_vertical_resultant_error_n"], 1e-8)
        self.assertLess(result["maximum_lateral_resultant_error_n"], 1e-8)
        self.assertLess(result["maximum_moment_resultant_error_nm"], 1e-8)
        self.assertEqual(
            sum(result["contact_state_counts"].values()),
            result["joint_checks"],
        )
        self.assertGreater(result["stable_stack_count"], 0)
        self.assertGreater(result["unstable_stack_count"], 0)
        self.assertGreater(result["sliding_failures"], 0)
        self.assertGreater(result["compression_failures"], 0)

    def test_dynamic_rocking_sweep_covers_return_and_overturning(self):
        result = rigid_block_dynamic_rocking_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 432)
        self.assertEqual(sum(result["state_counts"].values()), result["cases"])
        self.assertGreater(result["state_counts"]["resting"], 0)
        self.assertGreater(result["state_counts"]["returned_to_base"], 0)
        self.assertGreater(result["state_counts"]["overturning"], 0)
        self.assertGreater(result["unstable_ending_count"], 0)
        self.assertGreater(result["stable_ending_count"], 0)
        self.assertTrue(result["all_outputs_finite"])
        self.assertLess(result["maximum_absolute_energy_balance_residual_j"], 5.0)

    def test_pivot_switching_sweep_tracks_repeated_impacts_and_energy(self):
        result = rigid_block_pivot_switching_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 432)
        self.assertEqual(sum(result["state_counts"].values()), result["cases"])
        self.assertGreater(result["total_impact_count"], 0)
        self.assertGreater(result["cases_with_impacts"], 0)
        self.assertGreater(result["cases_with_multiple_impacts"], 0)
        self.assertGreaterEqual(result["maximum_impacts_per_case"], 2)
        self.assertTrue(result["all_pivot_counts_match"])
        self.assertTrue(result["all_restitution_values_valid"])
        self.assertTrue(result["all_outputs_finite"])
        self.assertLess(result["maximum_absolute_energy_balance_residual_j"], 10.0)

    def test_lateral_masonry_column_sweep_checks_each_course_interface(self):
        result = lateral_masonry_column_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 1944)
        self.assertEqual(result["joint_checks"], 3888)
        self.assertTrue(result["all_horizontal_forces_conserved"])
        self.assertEqual(result["conservation_failures"], 0)
        self.assertEqual(
            sum(result["contact_state_counts"].values()),
            result["joint_checks"] + result["cases"],
        )
        self.assertGreater(result["stable_column_count"], 0)
        self.assertGreater(result["unstable_column_count"], 0)

    def test_rigid_block_rocking_sweep_covers_onset_overturning_and_sliding(self):
        result = rigid_block_rocking_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 5832)
        self.assertEqual(sum(result["rocking_state_counts"].values()), result["cases"])
        self.assertGreater(result["rocking_state_counts"]["no_rocking"], 0)
        self.assertGreater(result["rocking_state_counts"]["overturning"], 0)
        self.assertGreater(result["sliding_failures"], 0)
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)
        self.assertTrue(result["all_results_json_safe"])

    def test_two_block_lateral_sweep_tracks_load_to_footing(self):
        result = two_block_lateral_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 9720)
        self.assertTrue(result["all_horizontal_and_vertical_forces_conserved"])
        self.assertEqual(
            sum(value for key, value in result["contact_state_counts"].items() if key.startswith("interface_")),
            result["cases"],
        )
        self.assertEqual(
            sum(value for key, value in result["contact_state_counts"].items() if key.startswith("footing_")),
            result["cases"],
        )
        self.assertGreater(result["interface_sliding_failures"], 0)
        self.assertGreater(result["footing_sliding_failures"], 0)
        self.assertGreater(result["interface_bearing_failures"], 0)
        self.assertGreater(result["footing_bearing_failures"], 0)
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)

    def test_combined_contact_sweep_covers_biaxial_load_cases(self):
        result = combined_contact_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 10368)
        self.assertEqual(
            sum(result["contact_state_counts"].values()),
            result["cases"],
        )
        self.assertGreater(result["contact_state_counts"]["open"], 0)
        self.assertGreater(result["contact_state_counts"]["full_compression"], 0)
        self.assertGreater(result["contact_state_counts"]["partial_contact_required"], 0)
        self.assertGreater(result["sliding_failures"], 0)
        self.assertGreater(result["bearing_failures"], 0)
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)
        self.assertTrue(result["all_results_json_safe"])

    def test_adjacent_column_lintel_sweep_conserves_reactions(self):
        result = adjacent_column_lintel_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 36)
        self.assertTrue(result["all_support_layouts_retained"])
        self.assertTrue(result["all_force_conserved"])
        self.assertTrue(result["all_first_moments_conserved"])
        self.assertLess(result["maximum_force_error_n"], 1e-5)
        self.assertLess(result["maximum_first_moment_error_nm"], 1e-5)
        self.assertGreater(result["maximum_left_reaction_share"], 0.5)
        self.assertLess(result["minimum_left_reaction_share"], 0.5)
        self.assertGreater(result["stable_case_count"], 0)

    def test_joint_contact_sweep_covers_friction_and_contact_states(self):
        result = joint_contact_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 2160)
        self.assertEqual(set(result["by_contact_state"]), {
            "full_compression", "partial_compression", "no_static_contact", "open"
        })
        self.assertGreater(result["by_contact_state"]["open"], 0)
        self.assertGreater(result["by_contact_state"]["full_compression"], 0)
        self.assertGreater(result["by_contact_state"]["partial_compression"], 0)
        self.assertGreater(result["by_contact_state"]["no_static_contact"], 0)
        self.assertGreater(result["sliding_failures"], 0)
        self.assertGreater(result["compression_failures"], 0)
        self.assertGreater(result["stable_case_count"], 0)
        self.assertGreater(result["unstable_case_count"], 0)

    def test_foundation_bearing_sweep_covers_contact_transitions(self):
        result = foundation_bearing_sweep()
        self.assertEqual(result["cases"], 630)
        self.assertGreater(result["full_compression_cases"], 0)
        self.assertGreater(result["partial_compression_cases"], 0)
        self.assertGreater(result["no_contact_cases"], 0)
        self.assertGreater(result["bearing_capacity_failures"], 0)
        self.assertGreater(result["stable_case_count"], 0)

    def test_eccentricity_sweep_matches_middle_third_boundary(self):
        result = eccentricity_middle_third_sweep()
        self.assertEqual(result["cases"], 7)
        self.assertTrue(result["all_classifications_match"])
        self.assertTrue(all(
            row["classification_matches_kern"] for row in result["results"]
        ))

    def test_multi_contact_load_sweep_conserves_reactions(self):
        result = multi_contact_load_sharing()
        self.assertEqual(result["cases"], 9)
        self.assertTrue(result["all_force_conserved"])
        self.assertTrue(result["all_support_counts_match"])
        self.assertTrue(all(row["cap_stable"] for row in result["results"]))

    def test_material_sweep_has_expected_combinations(self):
        result = material_sensitivity()
        self.assertEqual(result["cases"], 150)
        self.assertTrue(all(
            row["effective_capacity_n"] > 0 for row in result["results"]
        ))

    def test_running_bond_creates_multi_contact_candidates(self):
        result = masonry_contact_topology()
        stack = result["patterns"]["stack_bond"]
        running = result["patterns"]["running_bond"]
        self.assertGreater(
            running["upper_blocks_with_multiple_lower_contacts"],
            stack["upper_blocks_with_multiple_lower_contacts"],
        )

    def test_chunking_identifies_dirty_chunks(self):
        first = world_chunking()
        second = world_chunking()
        self.assertEqual(first["dirty_chunks"], second["dirty_chunks"])
        self.assertGreater(first["dirty_chunks"], 0)
        self.assertLessEqual(first["dirty_chunks"], first["total_chunks"])

    def test_cpu_scale_benchmark_preserves_test_blocks(self):
        result = cpu_scale_benchmark()
        self.assertEqual(result["results"][-1]["blocks"], 10000)
        self.assertTrue(all(row["all_stable"] for row in result["results"]))


    def test_block_impact_sweep_conserves_momentum_and_energy(self):
        result = block_impact_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 432)
        self.assertTrue(result["all_momentum_conserved"])
        self.assertTrue(result["all_energy_nonincreasing"])
        self.assertTrue(result["all_outputs_finite"])
        self.assertLess(result["maximum_momentum_residual_kg_m_s"], 1e-8)
        self.assertLess(result["maximum_energy_gain_j"], 1e-8)


    def test_bonded_stack_rocking_sweep_conserves_all_interface_resultants(self):
        result = bonded_stack_rocking_sweep()
        json.dumps(result, allow_nan=False)
        self.assertEqual(result["cases"], 108)
        self.assertTrue(result["all_interface_equilibrium_conserved"])
        self.assertTrue(result["all_pivot_counts_match"])
        self.assertTrue(result["all_outputs_finite"])
        self.assertLess(result["maximum_interface_force_residual_n"], 1e-8)
        self.assertLess(result["maximum_interface_moment_residual_nm"], 1e-8)


if __name__ == "__main__":
    unittest.main()
