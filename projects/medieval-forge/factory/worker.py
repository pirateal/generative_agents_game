"""CPU research workers for Medieval Forge."""
from __future__ import annotations
import argparse
import json
import os
import random
import time
from datetime import datetime, timezone
from pathlib import Path
from typing import Any
from tools.structural_model import (
    Block,
    evaluate_combined_contact,
    evaluate_structure,
    evaluate_two_block_lateral_system,
    evaluate_rigid_block_stability,
    LateralMasonryCourse,
    evaluate_lateral_masonry_column,
    evaluate_block_impact,
    simulate_rigid_block_rocking,
    simulate_rigid_block_pivot_switching,
    simulate_bonded_masonry_stack_rocking,
)
from tools.arch_model import (
    ArchPointLoad,
    MasonryCourse,
    evaluate_abutment_stability,
    evaluate_foundation_bearing,
    evaluate_masonry_joint_contact,
    evaluate_masonry_stack,
    evaluate_parabolic_arch,
)

WORKERS = (
    "load_path_scaling", "material_sensitivity",
    "masonry_contact_topology", "world_chunking", "cpu_scale_benchmark",
)


def _stack(height: int, mass_kg: float = 2200.0,
           strength_pa: float = 30.0e6, area_m2: float = 0.92,
           joint_efficiency: float = 0.22) -> list[Block]:
    return [
        Block(f"block_{i}", (0, i, 0), mass_kg, strength_pa, area_m2, joint_efficiency)
        for i in range(height)
    ]


def load_path_scaling() -> dict[str, Any]:
    heights = (1, 2, 4, 8, 16, 32, 64, 128, 192, 256)
    masses = (500.0, 1200.0, 2200.0, 4000.0)
    rows = []
    for mass in masses:
        for height in heights:
            result = evaluate_structure(_stack(height, mass_kg=mass))
            base = result["block_0"]
            expected = height * mass * 9.80665
            rows.append({
                "mass_kg_per_block": mass,
                "height_blocks": height,
                "foundation_load_n": base["applied_load_n"],
                "expected_load_n": expected,
                "load_conserved": abs(float(base["applied_load_n"]) - expected) < 1e-5,
                "stable_blocks": sum(bool(x["stable"]) for x in result.values()),
                "total_blocks": height,
            })
    return {
        "worker": "load_path_scaling",
        "title": "Vertical load-path scaling",
        "scope": "Current one-dimensional aligned-column reference solver.",
        "cases": len(rows),
        "all_loads_conserved": all(row["load_conserved"] for row in rows),
        "results": rows,
        "interpretation": (
            "Measures vertical force accumulation and the current solver's "
            "declared column behaviour. It does not test lateral wall stability."
        ),
    }


def material_sensitivity() -> dict[str, Any]:
    strengths = (5e6, 10e6, 20e6, 30e6, 50e6, 80e6)
    areas = (0.16, 0.36, 0.64, 0.92, 1.0)
    joints = (0.10, 0.22, 0.40, 0.65, 1.0)
    heights = (1, 2, 4, 8, 16, 32, 64, 128)
    rows = []
    for strength in strengths:
        for area in areas:
            for joint in joints:
                max_stable_height = 0
                for height in heights:
                    result = evaluate_structure(_stack(
                        height, strength_pa=strength,
                        area_m2=area, joint_efficiency=joint
                    ))
                    if all(bool(item["stable"]) for item in result.values()):
                        max_stable_height = height
                rows.append({
                    "compressive_strength_pa": strength,
                    "bearing_area_m2": area,
                    "joint_efficiency": joint,
                    "effective_capacity_n": strength * area * joint,
                    "max_stable_test_height_blocks": max_stable_height,
                })
    return {
        "worker": "material_sensitivity",
        "title": "Material and mortar sensitivity sweep",
        "scope": "Parameter sweep under the current vertical-column assumptions.",
        "cases": len(rows),
        "parameters": {
            "compressive_strength_pa": list(strengths),
            "bearing_area_m2": list(areas),
            "joint_efficiency": list(joints),
            "tested_heights_blocks": list(heights),
        },
        "results": rows,
        "interpretation": (
            "Shows how the prototype's simplified compressive capacity changes "
            "with stone strength, bearing area, and joint efficiency. Values are "
            "test inputs, not a regional material-property database."
        ),
    }


def _overlap(a_start: float, a_length: float,
             b_start: float, b_length: float) -> float:
    return max(0.0, min(a_start + a_length, b_start + b_length)
               - max(a_start, b_start))


def masonry_contact_topology() -> dict[str, Any]:
    block_length, block_depth = 2.0, 1.0
    lower = [float(x) for x in range(-12, 13, 2)]
    upper = {
        "stack_bond": [float(x) for x in range(-12, 13, 2)],
        "running_bond": [float(x) for x in range(-11, 12, 2)],
    }
    patterns = {}
    for pattern, starts in upper.items():
        support_counts, areas, pairs = [], [], 0
        total_area = 0.0
        for upper_start in starts:
            count, area_sum = 0, 0.0
            for lower_start in lower:
                overlap = _overlap(upper_start, block_length, lower_start, block_length)
                if overlap > 1e-9:
                    count += 1
                    pairs += 1
                    area_sum += overlap * block_depth
            support_counts.append(count)
            areas.append(area_sum)
            total_area += area_sum
        patterns[pattern] = {
            "upper_blocks": len(starts),
            "contact_pairs": pairs,
            "upper_blocks_with_multiple_lower_contacts": sum(n >= 2 for n in support_counts),
            "maximum_lower_contacts_per_upper": max(support_counts, default=0),
            "minimum_contact_area_m2": min(areas, default=0.0),
            "total_interface_area_m2": total_area,
            "support_counts": support_counts,
        }
    return {
        "worker": "masonry_contact_topology",
        "title": "Masonry bond contact topology",
        "scope": "Two-course rectangular footprint overlap study; geometry only.",
        "block_dimensions_m": {"length": block_length, "depth": block_depth},
        "patterns": patterns,
        "interpretation": (
            "Running bond creates more multi-block interface relationships in "
            "this idealised layout. This worker does not calculate arch thrust, "
            "mortar behaviour, friction, bending, or wall capacity."
        ),
    }


def world_chunking() -> dict[str, Any]:
    rng = random.Random(20261225)
    dimensions, edge = (64, 16, 64), 8
    total = dimensions[0] * dimensions[1] * dimensions[2]
    occupied_count = int(total * 0.30)
    dirty_count = int(occupied_count * 0.02)
    start = time.perf_counter()
    occupied = set()
    while len(occupied) < occupied_count:
        occupied.add((
            rng.randrange(dimensions[0]),
            rng.randrange(dimensions[1]),
            rng.randrange(dimensions[2]),
        ))
    dirty = set(rng.sample(sorted(occupied), dirty_count))
    dirty_chunks = {(x // edge, y // edge, z // edge) for x, y, z in dirty}
    all_chunks = (
        ((dimensions[0] + edge - 1) // edge)
        * ((dimensions[1] + edge - 1) // edge)
        * ((dimensions[2] + edge - 1) // edge)
    )
    elapsed_ms = (time.perf_counter() - start) * 1000.0
    return {
        "worker": "world_chunking",
        "title": "Construction-world chunking experiment",
        "scope": "Synthetic occupancy and dirty-cell distribution; CPU only.",
        "dimensions_cells": list(dimensions),
        "chunk_edge_cells": edge,
        "total_cells": total,
        "occupied_cells": occupied_count,
        "dirty_cells": dirty_count,
        "total_chunks": all_chunks,
        "dirty_chunks": len(dirty_chunks),
        "dirty_chunk_fraction": len(dirty_chunks) / all_chunks,
        "dirty_cell_fraction_of_world": dirty_count / total,
        "measurement_ms": elapsed_ms,
        "seed": 20261225,
        "interpretation": (
            "Estimates how many spatial chunks are touched by a small edit set. "
            "It is not a benchmark of the final Godot scene or MatrixFlow kernel."
        ),
    }


def cpu_scale_benchmark() -> dict[str, Any]:
    sizes = (100, 500, 1000, 2500, 5000, 10000)
    rows = []
    for count in sizes:
        blocks = [Block(f"b{i}", (i, 0, 0)) for i in range(count)]
        start = time.perf_counter()
        result = evaluate_structure(blocks)
        elapsed_ms = (time.perf_counter() - start) * 1000.0
        stable_count = sum(bool(item["stable"]) for item in result.values())
        rows.append({
            "blocks": count,
            "elapsed_ms": elapsed_ms,
            "stable_count": stable_count,
            "all_stable": stable_count == count,
        })
    return {
        "worker": "cpu_scale_benchmark",
        "title": "CPU structural reference scaling",
        "scope": "Python reference solver on independent ground-supported blocks.",
        "results": rows,
        "interpretation": (
            "Provides a local baseline for data structures and bookkeeping. "
            "Wall-clock values vary with hosted runner load and are not a frame-rate claim."
        ),
    }


def multi_contact_load_sharing() -> dict[str, Any]:
    """Sweep a wide masonry cap over multiple independent piers."""
    widths = (2, 3, 4, 8, 16, 32, 64, 128, 256)
    rows = []
    gravity = 9.80665
    for width in widths:
        piers = [Block(f"pier_{i}", (i, 0, 0)) for i in range(width)]
        cap = Block(
            "cap",
            (0, 1, 0),
            mass_kg=2200.0 * width,
            compressive_strength_pa=30.0e6,
            bearing_area_m2=0.92 * width,
            joint_efficiency=0.22,
            dimensions_cells=(width, 1, 1),
        )
        result = evaluate_structure([*piers, cap])
        expected = 4400.0 * gravity
        reactions = [float(result[f"pier_{i}"]["applied_load_n"]) for i in range(width)]
        reaction_error = max(abs(value - expected) for value in reactions)
        total_reaction = sum(reactions)
        expected_total = width * expected
        rows.append({
            "support_count": width,
            "cap_support_count": result["cap"]["support_count"],
            "reaction_per_pier_expected_n": expected,
            "reaction_per_pier_min_n": min(reactions),
            "reaction_per_pier_max_n": max(reactions),
            "maximum_reaction_error_n": reaction_error,
            "total_foundation_reaction_n": total_reaction,
            "expected_total_weight_n": expected_total,
            "force_conserved": abs(total_reaction - expected_total) < 1e-5,
            "all_piers_stable": all(bool(result[f"pier_{i}"]["stable"]) for i in range(width)),
            "cap_stable": bool(result["cap"]["stable"]),
        })
    return {
        "worker": "multi_contact_load_sharing",
        "title": "Multi-contact masonry load-sharing sweep",
        "scope": "Grid-aligned cap/lintel over multiple one-metre piers; vertical load only.",
        "cases": len(rows),
        "all_force_conserved": all(row["force_conserved"] for row in rows),
        "all_support_counts_match": all(
            row["cap_support_count"] == row["support_count"] for row in rows
        ),
        "maximum_reaction_error_n": max(
            row["maximum_reaction_error_n"] for row in rows
        ),
        "results": rows,
        "interpretation": (
            "Checks that a wide cap transfers its own weight across all contacted "
            "piers in proportion to discrete contact area. It does not test bending, "
            "shear, deflection, eccentricity, or real lintel capacity."
        ),
    }


def eccentricity_middle_third_sweep() -> dict[str, Any]:
    """Sweep compression-only bearing pressure across a three-metre base."""
    offsets = (-0.75, -0.55, -0.45, 0.0, 0.45, 0.55, 0.75)
    rows = []
    for offset in offsets:
        base = Block(
            "base",
            (0, 0, 0),
            mass_kg=1000.0,
            compressive_strength_pa=30.0e6,
            bearing_area_m2=3.0,
            joint_efficiency=1.0,
            dimensions_cells=(3, 1, 1),
        )
        assembly = [base]
        if offset != 0.0:
            top_mass = 1000.0 * abs(offset) / (1.0 - abs(offset))
            top_x = 2 if offset > 0.0 else 0
            assembly.append(Block(
                "eccentric_load",
                (top_x, 1, 0),
                mass_kg=top_mass,
                compressive_strength_pa=30.0e6,
                bearing_area_m2=0.92,
                joint_efficiency=1.0,
            ))
        result = evaluate_structure(assembly)
        base_result = result["base"]
        actual_e = float(base_result["eccentricity_x_m"])
        rows.append({
            "target_eccentricity_m": offset,
            "actual_eccentricity_m": actual_e,
            "kern_limit_m": 0.5,
            "minimum_pressure_pa": base_result["minimum_pressure_pa"],
            "maximum_pressure_pa": base_result["maximum_pressure_pa"],
            "middle_third_ok": base_result["middle_third_ok"],
            "stable": base_result["stable"],
            "classification_matches_kern": (
                bool(base_result["middle_third_ok"]) == (abs(actual_e) < 0.5)
            ),
        })
    return {
        "worker": "eccentricity_middle_third_sweep",
        "title": "Eccentric bearing and middle-third sweep",
        "scope": "Three-metre rectangular base, vertical point loads, compression-only linear pressure.",
        "cases": len(rows),
        "all_classifications_match": all(row["classification_matches_kern"] for row in rows),
        "results": rows,
        "interpretation": (
            "Checks the middle-third/kern boundary and the pressure plane for "
            "eccentric vertical loading. This remains a static simplified model; "
            "it does not model horizontal loads, bending deformation, cracking, "
            "or soil-structure interaction."
        ),
    }



def arch_thrust_sweep() -> dict[str, Any]:
    """Sweep arch geometry, load position, and pier widths for abutment stability."""
    spans = (8.0, 10.0, 12.0)
    rise_ratios = (0.20, 0.30, 0.40)
    ring_thicknesses = (0.25, 0.50, 1.00)
    abutment_widths = (1.0, 2.0, 3.0, 4.0)
    load_cases = (
        ("uniform_self_weight", None),
        ("quarter_left", (0.25, 0.25)),
        ("crown_load", (0.50, 0.50)),
        ("quarter_right", (0.75, 0.25)),
    )
    rows = []
    for span in spans:
        for ratio in rise_ratios:
            for thickness in ring_thicknesses:
                for load_name, load_case in load_cases:
                    count = 20
                    depth_m = 1.0
                    density_kg_m3 = 2200.0
                    segment_mass_kg = (span / count) * thickness * depth_m * density_kg_m3
                    segment_weight_n = segment_mass_kg * 9.80665
                    weights = [segment_weight_n] * count
                    total_arch_weight_n = sum(weights)
                    extra_loads = []
                    if load_case is not None:
                        fraction, load_fraction = load_case
                        extra_loads = [
                            ArchPointLoad(span * fraction, total_arch_weight_n * load_fraction)
                        ]
                    result = evaluate_parabolic_arch(
                        span_m=span,
                        rise_m=span * ratio,
                        ring_thickness_m=thickness,
                        voussoir_weights_n=weights,
                        point_loads=extra_loads,
                    )
                    reaction_sum = (
                        float(result["left_vertical_reaction_n"])
                        + float(result["right_vertical_reaction_n"])
                    )
                    total_load = float(result["total_vertical_load_n"])
                    for pier_width in abutment_widths:
                        left_pier = evaluate_abutment_stability(
                            vertical_reaction_n=float(result["left_vertical_reaction_n"]),
                            horizontal_thrust_n=float(result["horizontal_abutment_thrust_n"]),
                            width_m=pier_width,
                            depth_m=1.0,
                            height_m=1.0,
                            density_kg_m3=2200.0,
                            friction_coefficient=0.60,
                            load_height_m=1.0,
                        )
                        right_pier = evaluate_abutment_stability(
                            vertical_reaction_n=float(result["right_vertical_reaction_n"]),
                            horizontal_thrust_n=float(result["horizontal_abutment_thrust_n"]),
                            width_m=pier_width,
                            depth_m=1.0,
                            height_m=1.0,
                            density_kg_m3=2200.0,
                            friction_coefficient=0.60,
                            load_height_m=1.0,
                        )
                        combined_stable = (
                            bool(result["stable"])
                            and bool(left_pier["stable"])
                            and bool(right_pier["stable"])
                        )
                        rows.append({
                            "span_m": span,
                            "rise_m": span * ratio,
                            "rise_to_span": ratio,
                            "ring_thickness_m": thickness,
                            "load_case": load_name,
                            "abutment_width_m": pier_width,
                            "horizontal_abutment_thrust_n": result["horizontal_abutment_thrust_n"],
                            "maximum_thrust_line_deviation_m": result["maximum_thrust_line_deviation_m"],
                            "thrust_line_within_ring": result["thrust_line_within_ring"],
                            "left_sliding_safety_factor": left_pier["sliding_safety_factor"],
                            "right_sliding_safety_factor": right_pier["sliding_safety_factor"],
                            "left_overturning_safety_factor": left_pier["overturning_safety_factor"],
                            "right_overturning_safety_factor": right_pier["overturning_safety_factor"],
                            "abutments_stable": bool(left_pier["stable"] and right_pier["stable"]),
                            "stable": combined_stable,
                            "vertical_force_conserved": abs(reaction_sum - total_load) < 1e-6,
                        })
    return {
        "worker": "arch_thrust_sweep",
        "title": "Arch thrust-line and abutment stability sweep",
        "scope": "Three-hinged parabolic arch equilibrium with discrete voussoir self-weight, selected point loads, and simplified rectangular pier sliding/overturning checks.",
        "cases": len(rows),
        "all_vertical_reactions_conserved": all(
            row["vertical_force_conserved"] for row in rows
        ),
        "stable_case_count": sum(bool(row["stable"]) for row in rows),
        "unstable_case_count": sum(not bool(row["stable"]) for row in rows),
        "abutment_stable_case_count": sum(bool(row["abutments_stable"]) for row in rows),
        "abutment_unstable_case_count": sum(not bool(row["abutments_stable"]) for row in rows),
        "results": rows,
        "interpretation": (
            "Explores arch thrust-line containment and how pier width affects "
            "sliding and overturning safety factors under a rigid rectangular-pier "
            "gameplay approximation. It does not model soil failure, eccentric pier "
            "bearing, joint opening, pier bending, lateral wind, or code safety factors."
        ),
    }


def arch_profile_sweep() -> dict[str, Any]:
    """Compare four arch centreline families across geometry and load cases."""
    spans = (8.0, 10.0, 12.0)
    profiles = ("parabolic", "pointed", "segmental", "round")
    rise_ratios = (0.20, 0.30, 0.40)
    ring_thicknesses = (0.25, 0.50, 1.00)
    load_cases = (
        ("uniform_self_weight", None),
        ("quarter_left", (0.25, 0.25)),
        ("quarter_right", (0.75, 0.25)),
    )
    rows = []
    for span in spans:
        for arch_profile in profiles:
            profile_rise_ratios = (0.50,) if arch_profile == "round" else rise_ratios
            for ratio in profile_rise_ratios:
                for thickness in ring_thicknesses:
                    for load_name, load_case in load_cases:
                        count = 24
                        depth_m = 1.0
                        density_kg_m3 = 2200.0
                        effective_ratio = 0.50 if arch_profile == "round" else ratio
                        rise_m = span * effective_ratio
                        segment_mass_kg = (span / count) * thickness * depth_m * density_kg_m3
                        segment_weight_n = segment_mass_kg * 9.80665
                        weights = [segment_weight_n] * count
                        total_arch_weight_n = sum(weights)
                        extra_loads = []
                        if load_case is not None:
                            fraction, load_fraction = load_case
                            extra_loads = [
                                ArchPointLoad(span * fraction, total_arch_weight_n * load_fraction)
                            ]
                        result = evaluate_parabolic_arch(
                            span_m=span,
                            rise_m=rise_m,
                            ring_thickness_m=thickness,
                            voussoir_weights_n=weights,
                            point_loads=extra_loads,
                            arch_profile=arch_profile,
                        )
                        reaction_sum = (
                            float(result["left_vertical_reaction_n"])
                            + float(result["right_vertical_reaction_n"])
                        )
                        total_load = float(result["total_vertical_load_n"])
                        rows.append({
                            "span_m": span,
                            "arch_profile": arch_profile,
                            "rise_m": rise_m,
                            "rise_to_span": effective_ratio,
                            "ring_thickness_m": thickness,
                            "load_case": load_name,
                            "horizontal_abutment_thrust_n": result["horizontal_abutment_thrust_n"],
                            "maximum_thrust_line_deviation_m": result["maximum_thrust_line_deviation_m"],
                            "thrust_line_within_ring": result["thrust_line_within_ring"],
                            "stable": result["stable"],
                            "vertical_force_conserved": abs(reaction_sum - total_load) < 1e-6,
                        })
    by_profile = {}
    for profile in profiles:
        profile_rows = [row for row in rows if row["arch_profile"] == profile]
        by_profile[profile] = {
            "cases": len(profile_rows),
            "stable_cases": sum(bool(row["stable"]) for row in profile_rows),
            "unstable_cases": sum(not bool(row["stable"]) for row in profile_rows),
            "mean_thrust_n": sum(float(row["horizontal_abutment_thrust_n"]) for row in profile_rows)
            / len(profile_rows),
            "maximum_deviation_m": max(
                float(row["maximum_thrust_line_deviation_m"]) for row in profile_rows
            ),
        }
    return {
        "worker": "arch_profile_sweep",
        "title": "Comparative arch profile sweep",
        "scope": "Four centreline families under gravity self-weight and symmetric/off-centre vertical point loads. Supports are ideal pins; this worker does not model voussoir friction or soil.",
        "cases": len(rows),
        "all_vertical_reactions_conserved": all(
            row["vertical_force_conserved"] for row in rows
        ),
        "stable_case_count": sum(bool(row["stable"]) for row in rows),
        "unstable_case_count": sum(not bool(row["stable"]) for row in rows),
        "by_profile": by_profile,
        "results": rows,
        "interpretation": (
            "Compares thrust-line containment and horizontal reaction for parabolic, "
            "pointed power-curve, circular segmental and semicircular round centreline "
            "families. The pointed profile is an approximate geometric family, not a "
            "historic template; all results remain simplified equilibrium research."
        ),
    }


def foundation_bearing_sweep() -> dict[str, Any]:
    """Sweep footing eccentricity, size, load and provisional soil pressure."""
    widths = (1.0, 2.0, 3.0, 4.0, 6.0)
    depths = (1.0, 2.0)
    vertical_loads = (50_000.0, 150_000.0, 300_000.0)
    eccentricity_ratios = (0.0, 1.0 / 6.0, 0.25, 0.40, 0.49, 0.50, 0.51)
    allowable_pressures = (150_000.0, 250_000.0, 500_000.0)
    rows = []
    for width in widths:
        for depth in depths:
            for load in vertical_loads:
                for ratio in eccentricity_ratios:
                    for allowable in allowable_pressures:
                        eccentricity = width * ratio
                        result = evaluate_foundation_bearing(
                            vertical_load_n=load,
                            moment_nm=load * eccentricity,
                            width_m=width,
                            depth_m=depth,
                            allowable_bearing_pressure_pa=allowable,
                            subgrade_modulus_n_m3=50_000_000.0,
                        )
                        rows.append({
                            "width_m": width,
                            "depth_m": depth,
                            "vertical_load_n": load,
                            "eccentricity_ratio": ratio,
                            "eccentricity_m": eccentricity,
                            "allowable_bearing_pressure_pa": allowable,
                            "contact_state": result["contact_state"],
                            "contact_width_m": result["contact_width_m"],
                            "average_pressure_pa": result["average_pressure_pa"],
                            "maximum_pressure_pa": result["maximum_pressure_pa"],
                            "middle_third_ok": result["middle_third_ok"],
                            "bearing_capacity_ok": result["bearing_capacity_ok"],
                            "estimated_settlement_m": result["estimated_settlement_m"],
                            "stable": result["stable"],
                        })
    contact_counts = {
        state: sum(row["contact_state"] == state for row in rows)
        for state in ("full_compression", "partial_compression", "no_static_contact")
    }
    return {
        "worker": "foundation_bearing_sweep",
        "title": "Footing eccentric bearing and contact-state sweep",
        "scope": "Rigid rectangular footing, compression-only linear pressure plane, triangular partial-contact fallback, provisional allowable soil pressures and a linear settlement proxy.",
        "cases": len(rows),
        "full_compression_cases": contact_counts["full_compression"],
        "partial_compression_cases": contact_counts["partial_compression"],
        "no_contact_cases": contact_counts["no_static_contact"],
        "bearing_capacity_failures": sum(not row["bearing_capacity_ok"] for row in rows),
        "stable_case_count": sum(bool(row["stable"]) for row in rows),
        "results": rows,
        "interpretation": (
            "Maps the transition from full compression to partial contact and loss "
            "of static contact as eccentricity increases. Soil pressure limits and "
            "subgrade modulus are explicit provisional game inputs, not geotechnical "
            "design values for a real site."
        ),
    }


def joint_contact_sweep() -> dict[str, Any]:
    """Sweep local masonry joint compression, eccentricity, friction and cohesion."""
    normal_forces = (0.0, 50_000.0, 150_000.0, 300_000.0)
    shear_ratios = (0.0, 0.10, 0.30, 0.60, 1.0)
    eccentricity_ratios = (0.0, 1.0 / 6.0, 0.25, 0.40, 0.49, 0.51)
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 10_000.0)
    compressive_strengths = (50_000.0, 150_000.0, 500_000.0)
    joint_length_m, joint_depth_m = 2.0, 1.0
    rows = []
    for normal in normal_forces:
        for shear_ratio in shear_ratios:
            for eccentricity_ratio in eccentricity_ratios:
                for friction in friction_values:
                    for cohesion in cohesion_values:
                        for strength in compressive_strengths:
                            result = evaluate_masonry_joint_contact(
                                normal_force_n=normal,
                                shear_force_n=normal * shear_ratio,
                                moment_nm=normal * joint_length_m * eccentricity_ratio,
                                joint_length_m=joint_length_m,
                                joint_depth_m=joint_depth_m,
                                friction_coefficient=friction,
                                cohesion_pa=cohesion,
                                compressive_strength_pa=strength,
                            )
                            rows.append({
                                "normal_force_n": normal,
                                "shear_ratio": shear_ratio,
                                "eccentricity_ratio": eccentricity_ratio,
                                "friction_coefficient": friction,
                                "cohesion_pa": cohesion,
                                "compressive_strength_pa": strength,
                                "contact_state": result["contact_state"],
                                "contact_width_m": result["contact_width_m"],
                                "maximum_pressure_pa": result["maximum_pressure_pa"],
                                "shear_capacity_n": result["shear_capacity_n"],
                                "sliding_safety_factor": result["sliding_safety_factor"],
                                "compression_ok": result["compression_ok"],
                                "sliding_ok": result["sliding_ok"],
                                "stable": result["stable"],
                            })
    states = ("full_compression", "partial_compression", "no_static_contact", "open")
    by_state = {
        state: sum(row["contact_state"] == state for row in rows)
        for state in states
    }
    return {
        "worker": "joint_contact_sweep",
        "title": "Masonry joint contact and friction sweep",
        "scope": "Single planar rectangular joint; compression-only normal contact, eccentric pressure envelope, Coulomb friction plus cohesion and a local compressive pressure limit.",
        "cases": len(rows),
        "by_contact_state": by_state,
        "sliding_failures": sum(not bool(row["sliding_ok"]) for row in rows),
        "compression_failures": sum(not bool(row["compression_ok"]) for row in rows),
        "stable_case_count": sum(bool(row["stable"]) for row in rows),
        "unstable_case_count": sum(not bool(row["stable"]) for row in rows),
        "results": rows,
        "interpretation": (
            "Maps the local joint's transition between full contact, partial "
            "compression and loss of contact, while varying Coulomb friction, "
            "cohesion, shear demand and compression strength. This is a local "
            "constitutive primitive; it is not a global arch or wall equilibrium "
            "solution and does not predict compatible block motion."
        ),
    }


def masonry_stack_sweep() -> dict[str, Any]:
    """Sweep vertical stacks under combined eccentric and lateral loads."""
    course_counts = (2, 3, 4)
    top_vertical_loads = (0.0, 50_000.0, 150_000.0)
    top_lateral_loads = (-20_000.0, -5_000.0, 0.0, 5_000.0, 20_000.0)
    eccentricity_ratios = (-0.55, -0.30, 0.0, 0.30, 0.55)
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 2_500.0)
    course_height_m = 2.0
    course_width_m = 2.0
    course_depth_m = 1.0
    course_weight_n = 20_000.0
    compressive_strength_pa = 500_000.0
    rows = []
    contact_counts = {
        "full_compression": 0,
        "partial_compression": 0,
        "no_static_contact": 0,
        "open": 0,
    }
    sliding_failures = 0
    compression_failures = 0
    total_joint_checks = 0
    max_vertical_residual = 0.0
    max_lateral_residual = 0.0
    max_moment_residual = 0.0

    for count in course_counts:
        for top_vertical in top_vertical_loads:
            for top_lateral in top_lateral_loads:
                for eccentricity_ratio in eccentricity_ratios:
                    for friction in friction_values:
                        for cohesion in cohesion_values:
                            courses = [
                                MasonryCourse(
                                    height_m=course_height_m,
                                    width_m=course_width_m,
                                    depth_m=course_depth_m,
                                    weight_n=course_weight_n,
                                )
                                for _ in range(count)
                            ]
                            courses[-1] = MasonryCourse(
                                height_m=course_height_m,
                                width_m=course_width_m,
                                depth_m=course_depth_m,
                                weight_n=course_weight_n,
                                vertical_load_n=top_vertical,
                                vertical_load_eccentricity_m=eccentricity_ratio * course_width_m,
                                lateral_load_n=top_lateral,
                                lateral_load_height_m=course_height_m * 0.5,
                            )
                            result = evaluate_masonry_stack(
                                courses,
                                friction_coefficient=friction,
                                cohesion_pa=cohesion,
                                compressive_strength_pa=compressive_strength_pa,
                            )
                            max_stack_vertical_error = 0.0
                            max_stack_lateral_error = 0.0
                            max_stack_moment_error = 0.0
                            for joint in result["joints"]:
                                lower_index = int(joint["lower_course_index"])
                                above = courses[lower_index + 1:]
                                expected_vertical = sum(
                                    course.weight_n + course.vertical_load_n
                                    for course in above
                                )
                                expected_lateral = sum(
                                    course.lateral_load_n for course in above
                                )
                                expected_moment = 0.0
                                height_above = 0.0
                                for course in above:
                                    lateral_height = (
                                        course.height_m * 0.5
                                        if course.lateral_load_height_m is None
                                        else course.lateral_load_height_m
                                    )
                                    expected_moment += (
                                        course.applied_moment_nm
                                        + course.lateral_load_n * (height_above + lateral_height)
                                        + course.vertical_load_n * course.vertical_load_eccentricity_m
                                    )
                                    height_above += course.height_m
                                max_stack_vertical_error = max(
                                    max_stack_vertical_error,
                                    abs(float(joint["normal_force_n"]) - expected_vertical),
                                )
                                max_stack_lateral_error = max(
                                    max_stack_lateral_error,
                                    abs(float(joint["shear_force_n"]) - expected_lateral),
                                )
                                max_stack_moment_error = max(
                                    max_stack_moment_error,
                                    abs(float(joint["moment_nm"]) - expected_moment),
                                )
                                contact = joint["contact"]
                                contact_counts[str(contact["contact_state"])] += 1
                                sliding_failures += int(not bool(contact["sliding_ok"]))
                                compression_failures += int(not bool(contact["compression_ok"]))
                            total_joint_checks += int(result["joint_count"])
                            max_vertical_residual = max(max_vertical_residual, max_stack_vertical_error)
                            max_lateral_residual = max(max_lateral_residual, max_stack_lateral_error)
                            max_moment_residual = max(max_moment_residual, max_stack_moment_error)
                            rows.append({
                                "course_count": count,
                                "top_vertical_load_n": top_vertical,
                                "top_lateral_load_n": top_lateral,
                                "top_eccentricity_ratio": eccentricity_ratio,
                                "friction_coefficient": friction,
                                "cohesion_pa": cohesion,
                                "joint_count": result["joint_count"],
                                "stable_joint_count": result["stable_joint_count"],
                                "failed_joint_count": result["failed_joint_count"],
                                "stable": result["stable"],
                                "vertical_resultant_error_n": max_stack_vertical_error,
                                "lateral_resultant_error_n": max_stack_lateral_error,
                                "moment_resultant_error_nm": max_stack_moment_error,
                            })

    return {
        "worker": "masonry_stack_sweep",
        "title": "Multi-course masonry stack equilibrium sweep",
        "scope": "Two-, three- and four-course centred planar stacks with vertical weight, eccentric top loads, lateral shear, Coulomb friction, cohesion and local compression limits.",
        "cases": len(rows),
        "joint_checks": total_joint_checks,
        "contact_state_counts": contact_counts,
        "sliding_failures": sliding_failures,
        "compression_failures": compression_failures,
        "stable_stack_count": sum(bool(row["stable"]) for row in rows),
        "unstable_stack_count": sum(not bool(row["stable"]) for row in rows),
        "all_resultants_conserved": (
            max_vertical_residual < 1e-8
            and max_lateral_residual < 1e-8
            and max_moment_residual < 1e-8
        ),
        "maximum_vertical_resultant_error_n": max_vertical_residual,
        "maximum_lateral_resultant_error_n": max_lateral_residual,
        "maximum_moment_resultant_error_nm": max_moment_residual,
        "results": rows,
        "interpretation": (
            "Each joint resultant is accumulated from all courses above its "
            "interface. The sweep checks exact free-body summation and local "
            "compression/friction conditions. It remains a centred planar stack, "
            "not a global wall, arch, vault or deformable multi-contact solution."
        ),
    }


def adjacent_column_lintel_sweep() -> dict[str, Any]:
    """Sweep shared lintels over unequal piers with eccentric superimposed loads."""
    span_cells = 4
    support_splits = (1, 2, 3)
    top_positions = (0, 1, 2, 3)
    top_masses_kg = (500.0, 2200.0, 5000.0)
    density_kg_m3 = 2200.0
    gravity = 9.80665
    rows = []
    maximum_force_error_n = 0.0
    maximum_first_moment_error_nm = 0.0
    reaction_share_range = []

    for left_width in support_splits:
        right_width = span_cells - left_width
        for top_x in top_positions:
            for top_mass in top_masses_kg:
                left = Block(
                    "left_pier",
                    (0, 0, 0),
                    mass_kg=density_kg_m3 * left_width * 2.0,
                    bearing_area_m2=0.92 * left_width,
                    dimensions_cells=(left_width, 2, 1),
                )
                right = Block(
                    "right_pier",
                    (left_width, 0, 0),
                    mass_kg=density_kg_m3 * right_width * 2.0,
                    bearing_area_m2=0.92 * right_width,
                    dimensions_cells=(right_width, 2, 1),
                )
                lintel = Block(
                    "shared_lintel",
                    (0, 2, 0),
                    mass_kg=density_kg_m3 * span_cells,
                    bearing_area_m2=0.92 * span_cells,
                    dimensions_cells=(span_cells, 1, 1),
                )
                top_load = Block(
                    "top_load",
                    (top_x, 3, 0),
                    mass_kg=top_mass,
                )
                blocks = (left, right, lintel, top_load)
                result = evaluate_structure(blocks)
                support_ids = result["shared_lintel"]["support_ids"]
                left_reaction = float(result["left_pier"]["applied_load_n"])
                right_reaction = float(result["right_pier"]["applied_load_n"])
                total_reaction = left_reaction + right_reaction
                expected_force = sum(block.mass_kg for block in blocks) * gravity
                reaction_first_moment = (
                    left_reaction * float(result["left_pier"]["applied_resultant_x_m"])
                    + right_reaction * float(result["right_pier"]["applied_resultant_x_m"])
                )
                expected_first_moment = sum(
                    block.mass_kg * gravity
                    * (block.cell[0] + block.dimensions_cells[0] / 2.0)
                    for block in blocks
                )
                force_error = abs(total_reaction - expected_force)
                first_moment_error = abs(reaction_first_moment - expected_first_moment)
                maximum_force_error_n = max(maximum_force_error_n, force_error)
                maximum_first_moment_error_nm = max(
                    maximum_first_moment_error_nm, first_moment_error
                )
                total = max(1e-12, total_reaction)
                left_share = left_reaction / total
                reaction_share_range.append(left_share)
                rows.append({
                    "left_support_width_cells": left_width,
                    "right_support_width_cells": right_width,
                    "top_load_cell_x": top_x,
                    "top_load_mass_kg": top_mass,
                    "support_ids": support_ids,
                    "left_reaction_n": left_reaction,
                    "right_reaction_n": right_reaction,
                    "left_reaction_share": left_share,
                    "right_reaction_share": right_reaction / total,
                    "total_foundation_reaction_n": total_reaction,
                    "expected_total_weight_n": expected_force,
                    "force_error_n": force_error,
                    "first_moment_error_nm": first_moment_error,
                    "lintel_eccentricity_x_m": result["shared_lintel"]["eccentricity_x_m"],
                    "lintel_minimum_pressure_pa": result["shared_lintel"]["minimum_pressure_pa"],
                    "lintel_maximum_pressure_pa": result["shared_lintel"]["maximum_pressure_pa"],
                    "lintel_stable": bool(result["shared_lintel"]["stable"]),
                    "left_pier_stable": bool(result["left_pier"]["stable"]),
                    "right_pier_stable": bool(result["right_pier"]["stable"]),
                    "all_stable": all(bool(item["stable"]) for item in result.values()),
                })

    return {
        "worker": "adjacent_column_lintel_sweep",
        "title": "Adjacent-column shared lintel redistribution sweep",
        "scope": "Four-cell shared lintel over two unequal-height-matched piers, with different support widths and an eccentric top load. The existing grid-aligned linear compression-only pressure solver transfers reactions into the supports.",
        "cases": len(rows),
        "all_support_layouts_retained": all(
            len(row["support_ids"]) == 2 for row in rows
        ),
        "all_force_conserved": maximum_force_error_n < 1e-5,
        "all_first_moments_conserved": maximum_first_moment_error_nm < 1e-5,
        "maximum_force_error_n": maximum_force_error_n,
        "maximum_first_moment_error_nm": maximum_first_moment_error_nm,
        "minimum_left_reaction_share": min(reaction_share_range),
        "maximum_left_reaction_share": max(reaction_share_range),
        "stable_case_count": sum(bool(row["all_stable"]) for row in rows),
        "unstable_case_count": sum(not bool(row["all_stable"]) for row in rows),
        "results": rows,
        "interpretation": (
            "Measures load redistribution and horizontal first-moment conservation "
            "for unequal support widths and off-centre gravity loading. The support "
            "tops are level; the model remains a static vertical-load solver and "
            "does not include lintel bending, shear, deflection, or lateral loads."
        ),
    }


def combined_contact_sweep() -> dict[str, Any]:
    """Sweep biaxial compression, overturning, two-axis shear and friction."""
    normal_forces = (0.0, 50_000.0, 150_000.0, 300_000.0)
    shear_demands = (0.0, 25_000.0, 75_000.0, 150_000.0)
    shear_directions = ((1.0, 0.0), (0.0, 1.0), (2.0**-0.5, 2.0**-0.5))
    eccentricity_x_ratios = (-0.30, 0.0, 0.30)
    eccentricity_z_ratios = (-0.30, 0.0, 0.30)
    geometries = ((2.0, 1.0), (2.0, 2.0))
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 3_000.0)
    strengths = (150_000.0, 500_000.0)
    rows = []
    counts = {
        "open": 0,
        "full_compression": 0,
        "partial_contact_required": 0,
    }
    sliding_failures = 0
    bearing_failures = 0
    stable_cases = 0
    maximum_pressure_pa = 0.0
    maximum_shear_demand_n = 0.0

    for width, depth in geometries:
        for normal in normal_forces:
            for shear in shear_demands:
                for direction_x, direction_z in shear_directions:
                    for eccentricity_x_ratio in eccentricity_x_ratios:
                        for eccentricity_z_ratio in eccentricity_z_ratios:
                            for friction in friction_values:
                                for cohesion in cohesion_values:
                                    for strength in strengths:
                                        result = evaluate_combined_contact(
                                            normal_force_n=normal,
                                            shear_x_n=shear * direction_x,
                                            shear_z_n=shear * direction_z,
                                            moment_x_nm=-normal * eccentricity_z_ratio * depth,
                                            moment_z_nm=normal * eccentricity_x_ratio * width,
                                            width_m=width,
                                            depth_m=depth,
                                            friction_coefficient=friction,
                                            cohesion_pa=cohesion,
                                            compressive_strength_pa=strength,
                                        )
                                        state = str(result["contact_state"])
                                        counts[state] += 1
                                        sliding_failures += int(not bool(result["sliding_ok"]))
                                        bearing_failures += int(not bool(result["bearing_ok"]))
                                        stable_cases += int(bool(result["stable"]))
                                        q_max = result.get("maximum_pressure_pa")
                                        if q_max is not None:
                                            maximum_pressure_pa = max(
                                                maximum_pressure_pa, float(q_max)
                                            )
                                        maximum_shear_demand_n = max(
                                            maximum_shear_demand_n,
                                            float(result["shear_demand_n"]),
                                        )
                                        rows.append({
                                            "width_m": width,
                                            "depth_m": depth,
                                            "normal_force_n": normal,
                                            "shear_x_n": shear * direction_x,
                                            "shear_z_n": shear * direction_z,
                                            "shear_demand_n": result["shear_demand_n"],
                                            "eccentricity_x_ratio": eccentricity_x_ratio,
                                            "eccentricity_z_ratio": eccentricity_z_ratio,
                                            "friction_coefficient": friction,
                                            "cohesion_pa": cohesion,
                                            "compressive_strength_pa": strength,
                                            "contact_state": state,
                                            "minimum_pressure_pa": result["minimum_pressure_pa"],
                                            "maximum_pressure_pa": q_max,
                                            "shear_capacity_n": result["shear_capacity_n"],
                                            "sliding_safety_factor": result["sliding_safety_factor"],
                                            "bearing_ok": result["bearing_ok"],
                                            "sliding_ok": result["sliding_ok"],
                                            "stable": result["stable"],
                                        })

    return {
        "worker": "combined_contact_sweep",
        "title": "Biaxial combined-load masonry interface sweep",
        "scope": "Single rectangular interface under compression, two-axis shear, biaxial overturning moment, Coulomb friction, cohesion and a local compressive pressure limit. Partial-contact cases are flagged for a later nonlinear contact solver.",
        "cases": len(rows),
        "contact_state_counts": counts,
        "sliding_failures": sliding_failures,
        "bearing_failures": bearing_failures,
        "stable_case_count": stable_cases,
        "unstable_case_count": len(rows) - stable_cases,
        "maximum_pressure_pa": maximum_pressure_pa,
        "maximum_shear_demand_n": maximum_shear_demand_n,
        "all_results_json_safe": True,
        "results": rows,
        "interpretation": (
            "The sweep exercises pressure-plane biaxial resultants and vector "
            "Coulomb capacity. Cases outside the compression kern are deliberately "
            "not treated as stable because the current linear full-contact model "
            "cannot determine the nonlinear partial-contact patch."
        ),
    }


def two_block_lateral_sweep() -> dict[str, Any]:
    """Sweep horizontal loads through a stacked two-block wall/column."""
    geometries = ((2.0, 2.0), (3.0, 2.0))
    height_pairs = ((2.0, 2.0), (3.0, 2.0), (2.0, 3.0))
    lower_weights = (100_000.0, 200_000.0)
    upper_weights = (50_000.0, 150_000.0, 300_000.0)
    lateral_forces = (0.0, 10_000.0, 30_000.0, 60_000.0, 100_000.0)
    directions = ((1.0, 0.0), (0.0, 1.0), (2.0**-0.5, 2.0**-0.5))
    load_height_ratios = (0.25, 0.50, 0.75)
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 2_000.0)
    rows = []
    counts = {
        "interface_full": 0,
        "interface_partial_required": 0,
        "interface_open": 0,
        "footing_full": 0,
        "footing_partial_required": 0,
        "footing_open": 0,
    }
    interface_sliding_failures = 0
    footing_sliding_failures = 0
    interface_bearing_failures = 0
    footing_bearing_failures = 0
    stable_cases = 0
    force_conservation = True

    for lower_width, upper_width in geometries:
        for lower_height, upper_height in height_pairs:
            for lower_weight in lower_weights:
                for upper_weight in upper_weights:
                    for lateral_force in lateral_forces:
                        for direction_x, direction_z in directions:
                            for height_ratio in load_height_ratios:
                                for friction in friction_values:
                                    for cohesion in cohesion_values:
                                        result = evaluate_two_block_lateral_system(
                                            lower_height_m=lower_height,
                                            lower_width_m=lower_width,
                                            lower_depth_m=2.0,
                                            lower_weight_n=lower_weight,
                                            upper_height_m=upper_height,
                                            upper_width_m=upper_width,
                                            upper_depth_m=2.0,
                                            upper_weight_n=upper_weight,
                                            lateral_force_x_n=lateral_force * direction_x,
                                            lateral_force_z_n=lateral_force * direction_z,
                                            lateral_load_height_m=upper_height * height_ratio,
                                            friction_coefficient=friction,
                                            cohesion_pa=cohesion,
                                            compressive_strength_pa=500_000.0,
                                        )
                                        interface = result["interface_contact"]
                                        footing = result["footing_contact"]
                                        counts[f"interface_{'full' if interface['contact_state'] == 'full_compression' else 'partial_required' if interface['contact_state'] == 'partial_contact_required' else 'open'}"] += 1
                                        counts[f"footing_{'full' if footing['contact_state'] == 'full_compression' else 'partial_required' if footing['contact_state'] == 'partial_contact_required' else 'open'}"] += 1
                                        interface_sliding_failures += int(not bool(interface["sliding_ok"]))
                                        footing_sliding_failures += int(not bool(footing["sliding_ok"]))
                                        interface_bearing_failures += int(not bool(interface["bearing_ok"]))
                                        footing_bearing_failures += int(not bool(footing["bearing_ok"]))
                                        stable_cases += int(bool(result["stable"]))
                                        force_conservation = (
                                            force_conservation
                                            and bool(result["horizontal_force_conserved"])
                                            and bool(result["vertical_force_conserved"])
                                        )
                                        rows.append({
                                            "lower_width_m": lower_width,
                                            "upper_width_m": upper_width,
                                            "lower_height_m": lower_height,
                                            "upper_height_m": upper_height,
                                            "lower_weight_n": lower_weight,
                                            "upper_weight_n": upper_weight,
                                            "lateral_force_x_n": result["lateral_force_x_n"],
                                            "lateral_force_z_n": result["lateral_force_z_n"],
                                            "lateral_load_height_m": result["lateral_load_height_m"],
                                            "friction_coefficient": friction,
                                            "cohesion_pa": cohesion,
                                            "interface_state": interface["contact_state"],
                                            "footing_state": footing["contact_state"],
                                            "interface_eccentricity_x_m": interface["eccentricity_x_m"],
                                            "footing_eccentricity_x_m": footing["eccentricity_x_m"],
                                            "interface_sliding_ok": interface["sliding_ok"],
                                            "footing_sliding_ok": footing["sliding_ok"],
                                            "interface_bearing_ok": interface["bearing_ok"],
                                            "footing_bearing_ok": footing["bearing_ok"],
                                            "stable": result["stable"],
                                        })

    return {
        "worker": "two_block_lateral_sweep",
        "title": "Two-block horizontal load transfer and overturning sweep",
        "scope": "Centred stacked blocks with horizontal point loads on the upper block. The worker checks the upper masonry interface and lower footing independently, including friction, biaxial eccentricity and pressure-kern classification.",
        "cases": len(rows),
        "contact_state_counts": counts,
        "interface_sliding_failures": interface_sliding_failures,
        "footing_sliding_failures": footing_sliding_failures,
        "interface_bearing_failures": interface_bearing_failures,
        "footing_bearing_failures": footing_bearing_failures,
        "stable_case_count": stable_cases,
        "unstable_case_count": len(rows) - stable_cases,
        "all_horizontal_and_vertical_forces_conserved": force_conservation,
        "results": rows,
        "interpretation": (
            "Follows a horizontal force from the upper-block interface to the "
            "lower footing using the correct lever arm at each elevation. The "
            "model is static and centred; it does not compute block rotation, "
            "dynamic rocking, nonlinear partial-contact patches or side-by-side "
            "redistribution."
        ),
    }


def rigid_block_rocking_sweep() -> dict[str, Any]:
    """Sweep quasi-static rigid-block biaxial rocking and sliding thresholds."""
    weights = (50_000.0, 100_000.0, 200_000.0)
    footprints = ((2.0, 2.0), (4.0, 2.0), (2.0, 4.0))
    heights = (1.0, 2.0, 4.0)
    shear_demands = (0.0, 10_000.0, 50_000.0, 100_000.0)
    directions = ((1.0, 0.0), (0.0, 1.0), (2.0**-0.5, 2.0**-0.5))
    load_height_ratios = (0.25, 0.50, 1.0)
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 2_000.0)
    rows = []
    rocking_counts = {
        "no_rocking": 0,
        "incipient_rocking": 0,
        "overturning": 0,
    }
    sliding_failures = 0
    stable_cases = 0
    maximum_rocking_interaction = 0.0
    minimum_rocking_margin = 1.0

    for weight in weights:
        for width, depth in footprints:
            for height in heights:
                for shear in shear_demands:
                    for direction_x, direction_z in directions:
                        for height_ratio in load_height_ratios:
                            for friction in friction_values:
                                for cohesion in cohesion_values:
                                    result = evaluate_rigid_block_stability(
                                        weight_n=weight,
                                        width_m=width,
                                        depth_m=depth,
                                        height_m=height,
                                        shear_x_n=shear * direction_x,
                                        shear_z_n=shear * direction_z,
                                        load_height_m=height * height_ratio,
                                        friction_coefficient=friction,
                                        cohesion_pa=cohesion,
                                    )
                                    state = str(result["rocking_state"])
                                    rocking_counts[state] += 1
                                    sliding_failures += int(not bool(result["sliding_ok"]))
                                    stable_cases += int(bool(result["stable"]))
                                    maximum_rocking_interaction = max(
                                        maximum_rocking_interaction,
                                        float(result["rocking_interaction"]),
                                    )
                                    minimum_rocking_margin = min(
                                        minimum_rocking_margin,
                                        float(result["rocking_margin"]),
                                    )
                                    rows.append({
                                        "weight_n": weight,
                                        "width_m": width,
                                        "depth_m": depth,
                                        "height_m": height,
                                        "shear_x_n": result["shear_x_n"],
                                        "shear_z_n": result["shear_z_n"],
                                        "shear_demand_n": result["shear_demand_n"],
                                        "load_height_m": result["load_height_m"],
                                        "friction_coefficient": friction,
                                        "cohesion_pa": cohesion,
                                        "rocking_ratio_x": result["rocking_ratio_x"],
                                        "rocking_ratio_z": result["rocking_ratio_z"],
                                        "rocking_interaction": result["rocking_interaction"],
                                        "rocking_margin": result["rocking_margin"],
                                        "rocking_state": state,
                                        "sliding_ok": result["sliding_ok"],
                                        "stable": result["stable"],
                                    })

    return {
        "worker": "rigid_block_rocking_sweep",
        "title": "Rigid-block quasi-static rocking and sliding sweep",
        "scope": "Rectangular rigid block under horizontal force at varied elevations, biaxial rocking interaction and Coulomb sliding with optional cohesion.",
        "cases": len(rows),
        "rocking_state_counts": rocking_counts,
        "sliding_failures": sliding_failures,
        "stable_case_count": stable_cases,
        "unstable_case_count": len(rows) - stable_cases,
        "maximum_rocking_interaction": maximum_rocking_interaction,
        "minimum_rocking_margin": minimum_rocking_margin,
        "all_results_json_safe": True,
        "results": rows,
        "interpretation": (
            "Checks whether the static gravity resultant remains inside a "
            "rectangular footprint using a linear biaxial interaction. The model "
            "marks the edge as incipient rocking but does not integrate rotation, "
            "inertia, impacts, restitution or cyclic rocking."
        ),
    }


def lateral_masonry_column_sweep() -> dict[str, Any]:
    """Sweep two-to-four-course masonry columns with loads applied at different levels."""
    course_counts = (2, 3, 4)
    base_geometries = ((2.0, 2.0), (3.0, 2.0))
    top_weights = (50_000.0, 150_000.0)
    top_force_x_values = (-50_000.0, 0.0, 50_000.0)
    top_force_z_values = (-30_000.0, 0.0, 30_000.0)
    load_height_ratios = (0.25, 0.50, 0.75)
    friction_values = (0.30, 0.60, 0.90)
    cohesion_values = (0.0, 2_000.0)
    rows = []
    contact_counts = {
        "interface_full_compression": 0,
        "interface_partial_contact_required": 0,
        "interface_open": 0,
        "footing_full_compression": 0,
        "footing_partial_contact_required": 0,
        "footing_open": 0,
    }
    total_joint_checks = 0
    stable_columns = 0
    unstable_columns = 0
    conservation_failures = 0
    max_base_moment_x = 0.0
    max_base_moment_z = 0.0

    for course_count in course_counts:
        for base_width, base_depth in base_geometries:
            for top_weight in top_weights:
                for force_x in top_force_x_values:
                    for force_z in top_force_z_values:
                        for height_ratio in load_height_ratios:
                            for friction in friction_values:
                                for cohesion in cohesion_values:
                                    courses = []
                                    for index in range(course_count):
                                        width = base_width if index == 0 else 2.0
                                        depth = base_depth if index == 0 else 2.0
                                        weight = 100_000.0 if index < course_count - 1 else top_weight
                                        courses.append(LateralMasonryCourse(
                                            height_m=2.0,
                                            width_m=width,
                                            depth_m=depth,
                                            weight_n=weight,
                                        ))
                                    courses[-1] = LateralMasonryCourse(
                                        height_m=2.0,
                                        width_m=2.0,
                                        depth_m=2.0,
                                        weight_n=top_weight,
                                        lateral_force_x_n=force_x,
                                        lateral_force_z_n=force_z,
                                        load_height_m=2.0 * height_ratio,
                                    )
                                    # Apply a second independent lateral load to a middle
                                    # course so the shear carried by lower joints differs
                                    # from the shear carried by upper joints.
                                    if course_count >= 3:
                                        middle_index = course_count // 2
                                        middle = courses[middle_index]
                                        courses[middle_index] = LateralMasonryCourse(
                                            height_m=middle.height_m,
                                            width_m=middle.width_m,
                                            depth_m=middle.depth_m,
                                            weight_n=middle.weight_n,
                                            lateral_force_x_n=0.25 * force_x,
                                            lateral_force_z_n=-0.25 * force_z,
                                            load_height_m=1.0,
                                        )

                                    result = evaluate_lateral_masonry_column(
                                        courses,
                                        friction_coefficient=friction,
                                        cohesion_pa=cohesion,
                                        compressive_strength_pa=500_000.0,
                                    )
                                    for joint in result["joint_results"]:
                                        state = str(joint["contact"]["contact_state"])
                                        contact_counts[f"interface_{state}"] += 1
                                    footing_state = str(result["footing_contact"]["contact_state"])
                                    contact_counts[f"footing_{footing_state}"] += 1
                                    total_joint_checks += int(result["joint_count"])
                                    conservation_failures += int(
                                        not bool(result["all_horizontal_forces_conserved"])
                                    )
                                    stable_columns += int(bool(result["stable"]))
                                    unstable_columns += int(not bool(result["stable"]))
                                    max_base_moment_x = max(
                                        max_base_moment_x,
                                        abs(float(result["base_overturning_moment_x_nm"])),
                                    )
                                    max_base_moment_z = max(
                                        max_base_moment_z,
                                        abs(float(result["base_overturning_moment_z_nm"])),
                                    )
                                    rows.append({
                                        "course_count": course_count,
                                        "base_width_m": base_width,
                                        "base_depth_m": base_depth,
                                        "top_weight_n": top_weight,
                                        "top_force_x_n": force_x,
                                        "top_force_z_n": force_z,
                                        "top_load_height_ratio": height_ratio,
                                        "friction_coefficient": friction,
                                        "cohesion_pa": cohesion,
                                        "joint_count": result["joint_count"],
                                        "stable_joint_count": result["stable_joint_count"],
                                        "failed_joint_count": result["failed_joint_count"],
                                        "total_vertical_reaction_n": result["total_vertical_reaction_n"],
                                        "total_lateral_force_x_n": result["total_lateral_force_x_n"],
                                        "total_lateral_force_z_n": result["total_lateral_force_z_n"],
                                        "base_overturning_moment_x_nm": result["base_overturning_moment_x_nm"],
                                        "base_overturning_moment_z_nm": result["base_overturning_moment_z_nm"],
                                        "footing_contact_state": footing_state,
                                        "all_horizontal_forces_conserved": result["all_horizontal_forces_conserved"],
                                        "stable": result["stable"],
                                    })

    return {
        "worker": "lateral_masonry_column_sweep",
        "title": "Multi-course lateral masonry load-path sweep",
        "scope": "Two-, three- and four-course centred columns with lateral forces applied at top and middle courses. Each joint and the lower footing are checked for biaxial compression and sliding.",
        "cases": len(rows),
        "joint_checks": total_joint_checks,
        "contact_state_counts": contact_counts,
        "all_horizontal_forces_conserved": conservation_failures == 0,
        "conservation_failures": conservation_failures,
        "stable_column_count": stable_columns,
        "unstable_column_count": unstable_columns,
        "maximum_absolute_base_moment_x_nm": max_base_moment_x,
        "maximum_absolute_base_moment_z_nm": max_base_moment_z,
        "results": rows,
        "interpretation": (
            "Checks load-height-dependent lateral shear and overturning through "
            "every interface. Mixed force application heights ensure the shear "
            "above an upper joint is not incorrectly equated to total footing "
            "shear. This remains a centred static column model without rotation "
            "or nonlinear partial-contact redistribution."
        ),
    }


def rigid_block_dynamic_rocking_sweep() -> dict[str, Any]:
    """Sweep fixed-toe rocking trajectories, damping and load heights."""
    masses = (100.0, 500.0)
    widths = (1.0, 2.0)
    heights = (1.0, 2.0, 4.0)
    outward_forces = (0.0, 5_000.0, 15_000.0)
    initial_velocities = (0.0, 0.8, 1.5)
    load_height_ratios = (0.50, 1.0)
    damping_values = (0.0, 50.0)
    rows = []
    state_counts = {
        "resting": 0,
        "rocking": 0,
        "returned_to_base": 0,
        "overturning": 0,
    }
    maximum_abs_energy_residual = 0.0
    maximum_steps = 0
    outputs_finite = True

    for mass in masses:
        for width in widths:
            for height in heights:
                for force in outward_forces:
                    for initial_velocity in initial_velocities:
                        for height_ratio in load_height_ratios:
                            for damping in damping_values:
                                result = simulate_rigid_block_rocking(
                                    mass_kg=mass,
                                    width_m=width,
                                    height_m=height,
                                    outward_force_n=force,
                                    load_height_m=height * height_ratio,
                                    initial_angular_velocity_rad_s=initial_velocity,
                                    damping_nms=damping,
                                    time_step_s=0.001,
                                    duration_s=0.8,
                                )
                                state = str(result["state"])
                                state_counts[state] += 1
                                maximum_abs_energy_residual = max(
                                    maximum_abs_energy_residual,
                                    abs(float(result["energy_balance_residual_j"])),
                                )
                                maximum_steps = max(
                                    maximum_steps, int(result["integration_steps"])
                                )
                                outputs_finite = outputs_finite and all(
                                    math.isfinite(float(result[key]))
                                    for key in (
                                        "final_angle_rad", "maximum_angle_rad",
                                        "final_angular_velocity_rad_s",
                                        "energy_balance_residual_j", "energy_barrier_j",
                                    )
                                )
                                rows.append({
                                    "mass_kg": mass,
                                    "width_m": width,
                                    "height_m": height,
                                    "outward_force_n": force,
                                    "initial_angular_velocity_rad_s": initial_velocity,
                                    "load_height_ratio": height_ratio,
                                    "damping_nms": damping,
                                    "state": state,
                                    "critical_angle_rad": result["critical_angle_rad"],
                                    "maximum_angle_rad": result["maximum_angle_rad"],
                                    "final_angular_velocity_rad_s": result["final_angular_velocity_rad_s"],
                                    "energy_barrier_j": result["energy_barrier_j"],
                                    "initial_energy_above_flat_j": result["initial_energy_above_flat_j"],
                                    "external_work_j": result["external_work_j"],
                                    "damping_energy_j": result["damping_energy_j"],
                                    "impact_energy_loss_j": result["impact_energy_loss_j"],
                                    "energy_balance_residual_j": result["energy_balance_residual_j"],
                                    "integration_steps": result["integration_steps"],
                                })

    return {
        "worker": "rigid_block_dynamic_rocking_sweep",
        "title": "Fixed-toe rigid-block dynamic rocking sweep",
        "scope": "Single rigid block pivoting about one fixed toe, with gravity, constant horizontal outward force, angular inertia, viscous damping and perfectly inelastic first landing.",
        "cases": len(rows),
        "state_counts": state_counts,
        "maximum_absolute_energy_balance_residual_j": maximum_abs_energy_residual,
        "maximum_integration_steps": maximum_steps,
        "all_outputs_finite": outputs_finite,
        "stable_ending_count": state_counts["resting"] + state_counts["returned_to_base"],
        "unstable_ending_count": state_counts["rocking"] + state_counts["overturning"],
        "results": rows,
        "interpretation": (
            "Bounded single-pivot time integration intended to validate inertia, "
            "gravity torque, energy flow, damping and first ground re-contact. "
            "It does not switch pivots, calculate restitution, model block-block "
            "impact or simulate repeated rocking."
        ),
    }



def rigid_block_pivot_switching_sweep() -> dict[str, Any]:
    """Sweep alternating-toe rocking, impact restitution and repeated landings."""
    masses = (100.0, 500.0)
    widths = (0.5, 1.0)
    heights = (1.0, 2.0, 4.0)
    horizontal_forces = (0.0, 1000.0, 5000.0)
    initial_velocities = (0.4, 0.8, 1.5)
    load_height_ratios = (0.5, 1.0)
    damping_values = (0.0, 50.0)
    rows = []
    state_counts = {"resting": 0, "rocking": 0, "settled": 0, "overturning": 0}
    maximum_abs_energy_residual = 0.0
    maximum_steps = 0
    total_impacts = 0
    cases_with_impacts = 0
    cases_with_multiple_impacts = 0
    maximum_impacts = 0
    outputs_finite = True
    pivot_counts_match = True
    restitution_values_valid = True

    for mass in masses:
        for width in widths:
            for height in heights:
                for force in horizontal_forces:
                    for initial_velocity in initial_velocities:
                        for height_ratio in load_height_ratios:
                            for damping in damping_values:
                                result = simulate_rigid_block_pivot_switching(
                                    mass_kg=mass,
                                    width_m=width,
                                    height_m=height,
                                    horizontal_force_n=force,
                                    load_height_m=height * height_ratio,
                                    initial_angular_velocity_rad_s=initial_velocity,
                                    damping_nms=damping,
                                    time_step_s=0.002,
                                    duration_s=5.0,
                                )
                                state = str(result["state"])
                                state_counts[state] += 1
                                impact_count = int(result["impact_count"])
                                pivot_switch_count = int(result["pivot_switch_count"])
                                residual = abs(float(result["energy_balance_residual_j"]))
                                restitution = float(result["impact_restitution"])
                                maximum_abs_energy_residual = max(
                                    maximum_abs_energy_residual, residual
                                )
                                maximum_steps = max(maximum_steps, int(result["integration_steps"]))
                                total_impacts += impact_count
                                cases_with_impacts += int(impact_count > 0)
                                cases_with_multiple_impacts += int(impact_count > 1)
                                maximum_impacts = max(maximum_impacts, impact_count)
                                pivot_counts_match = pivot_counts_match and impact_count == pivot_switch_count
                                restitution_values_valid = restitution_values_valid and 0.0 <= restitution <= 1.0
                                outputs_finite = outputs_finite and all(
                                    math.isfinite(float(result[key]))
                                    for key in (
                                        "final_angle_rad", "maximum_angle_rad",
                                        "final_angular_velocity_rad_s", "impact_restitution",
                                        "energy_balance_residual_j", "impact_energy_loss_j",
                                        "external_work_j", "damping_energy_j",
                                    )
                                )
                                rows.append({
                                    "mass_kg": mass,
                                    "width_m": width,
                                    "height_m": height,
                                    "horizontal_force_n": force,
                                    "initial_angular_velocity_rad_s": initial_velocity,
                                    "load_height_ratio": height_ratio,
                                    "damping_nms": damping,
                                    "state": state,
                                    "impact_restitution": restitution,
                                    "impact_count": impact_count,
                                    "pivot_switch_count": pivot_switch_count,
                                    "maximum_angle_rad": result["maximum_angle_rad"],
                                    "final_angle_rad": result["final_angle_rad"],
                                    "final_angular_velocity_rad_s": result["final_angular_velocity_rad_s"],
                                    "impact_energy_loss_j": result["impact_energy_loss_j"],
                                    "energy_balance_residual_j": result["energy_balance_residual_j"],
                                    "integration_steps": result["integration_steps"],
                                })

    return {
        "worker": "rigid_block_pivot_switching_sweep",
        "title": "Alternating-pivot rigid-block rocking and restitution sweep",
        "scope": (
            "Single rigid rectangular block in 2D, alternating between ground toes "
            "with geometry-based impact restitution, optional damping and repeated "
            "landings. Sliding, deformation, block-block impact and 3D rocking are excluded."
        ),
        "cases": len(rows),
        "state_counts": state_counts,
        "total_impact_count": total_impacts,
        "cases_with_impacts": cases_with_impacts,
        "cases_with_multiple_impacts": cases_with_multiple_impacts,
        "maximum_impacts_per_case": maximum_impacts,
        "maximum_absolute_energy_balance_residual_j": maximum_abs_energy_residual,
        "maximum_integration_steps": maximum_steps,
        "all_outputs_finite": outputs_finite,
        "all_pivot_counts_match": pivot_counts_match,
        "all_restitution_values_valid": restitution_values_valid,
        "results": rows,
        "interpretation": (
            "Measures toe-to-toe pivot switching, shape-based restitution, impact "
            "energy loss, damping and repeated rocking cycles across 432 bounded CPU "
            "trajectories. It is a single-block reference model, not a masonry-stack "
            "or real-structure certification model."
        ),
    }



def block_impact_sweep() -> dict[str, Any]:
    """Sweep frictionless 2D two-block impulses and verify conservation."""
    mass_pairs = ((100.0, 100.0), (100.0, 500.0), (500.0, 100.0),
                  (500.0, 500.0), (250.0, 500.0), (500.0, 250.0))
    normal_speeds = (1.0, 3.0, 6.0)
    normal_angles = (0.0, 15.0, 30.0, 45.0)
    tangential_speeds = (0.0, 2.0)
    restitutions = (0.0, 0.25, 0.5)
    rows = []
    max_momentum_residual = 0.0
    max_energy_gain = 0.0
    all_momentum_conserved = True
    all_energy_nonincreasing = True
    all_outputs_finite = True
    for mass_a, mass_b in mass_pairs:
        for normal_speed in normal_speeds:
            for degrees in normal_angles:
                angle = math.radians(degrees)
                normal = (math.cos(angle), math.sin(angle))
                tangent = (-normal[1], normal[0])
                for tangent_speed in tangential_speeds:
                    velocity_a = (
                        normal_speed * normal[0] + tangent_speed * tangent[0],
                        normal_speed * normal[1] + tangent_speed * tangent[1],
                    )
                    for restitution in restitutions:
                        result = evaluate_block_impact(
                            mass_a, mass_b, velocity_a, (0.0, 0.0), normal, restitution
                        )
                        momentum_error = float(result["momentum_residual_kg_m_s"])
                        energy_gain = max(0.0, float(result["kinetic_energy_after_j"]) - float(result["kinetic_energy_before_j"]))
                        max_momentum_residual = max(max_momentum_residual, momentum_error)
                        max_energy_gain = max(max_energy_gain, energy_gain)
                        all_momentum_conserved = all_momentum_conserved and momentum_error < 1e-8
                        all_energy_nonincreasing = all_energy_nonincreasing and energy_gain < 1e-8
                        all_outputs_finite = all_outputs_finite and all(
                            math.isfinite(float(result[k])) for k in (
                                "normal_impulse_n_s", "momentum_residual_kg_m_s",
                                "kinetic_energy_before_j", "kinetic_energy_after_j",
                                "kinetic_energy_loss_j"
                            )
                        )
                        rows.append({
                            "mass_a_kg": mass_a, "mass_b_kg": mass_b,
                            "normal_speed_m_s": normal_speed,
                            "normal_angle_degrees": degrees,
                            "tangential_speed_m_s": tangent_speed,
                            "restitution": restitution,
                            "normal_impulse_n_s": result["normal_impulse_n_s"],
                            "momentum_residual_kg_m_s": momentum_error,
                            "kinetic_energy_before_j": result["kinetic_energy_before_j"],
                            "kinetic_energy_after_j": result["kinetic_energy_after_j"],
                            "kinetic_energy_loss_j": result["kinetic_energy_loss_j"],
                        })
    return {
        "worker": "block_impact_sweep",
        "title": "Two-block collision impulse and conservation sweep",
        "scope": "Analytical frictionless 2D point-normal impacts between two translating rigid blocks; no rotation, friction, deformation or multi-body resolution.",
        "cases": len(rows),
        "maximum_momentum_residual_kg_m_s": max_momentum_residual,
        "maximum_energy_gain_j": max_energy_gain,
        "all_momentum_conserved": all_momentum_conserved,
        "all_energy_nonincreasing": all_energy_nonincreasing,
        "all_outputs_finite": all_outputs_finite,
        "results": rows,
        "interpretation": "Tests 432 combinations of mass ratio, approach speed, normal direction, tangential velocity and restitution. This is an analytical benchmark, not yet the live Jolt collision response.",
    }



def bonded_stack_rocking_sweep() -> dict[str, Any]:
    """Sweep 2-4 course bonded-stack rocking and per-joint equilibrium."""
    rows = []
    states = {"resting": 0, "rocking": 0, "settled": 0, "overturning": 0}
    max_energy = max_force = max_moment = 0.0
    all_equilibrium = all_pivots = all_finite = True
    for count in (2, 3, 4):
        for width in (0.8, 1.0):
            for force in (0.0, 750.0, 1500.0):
                for velocity in (0.25, 0.8, 1.5):
                    for damping in (0.0, 20.0):
                        courses = [
                            LateralMasonryCourse(
                                height_m=1.0, width_m=width, depth_m=1.0,
                                weight_n=18000.0,
                                lateral_force_x_n=force if i == count - 1 else 0.0,
                                load_height_m=0.8,
                            ) for i in range(count)
                        ]
                        result = simulate_bonded_masonry_stack_rocking(
                            courses, initial_angular_velocity_rad_s=velocity,
                            damping_nms=damping, time_step_s=0.002, duration_s=5.0
                        )
                        state = str(result["state"])
                        states[state] += 1
                        e = abs(float(result["energy_balance_residual_j"]))
                        f = float(result["maximum_interface_force_residual_n"])
                        m = float(result["maximum_interface_moment_residual_nm"])
                        max_energy, max_force, max_moment = max(max_energy, e), max(max_force, f), max(max_moment, m)
                        all_equilibrium = all_equilibrium and bool(result["interface_equilibrium_ok"])
                        all_pivots = all_pivots and int(result["impact_count"]) == int(result["pivot_switch_count"])
                        all_finite = all_finite and all(math.isfinite(float(result[k])) for k in (
                            "total_mass_kg", "centre_of_mass_height_m", "inertia_about_toe_kg_m2",
                            "impact_restitution", "energy_balance_residual_j", "base_overturning_moment_z_nm"
                        ))
                        rows.append({
                            "course_count": count, "width_m": width, "lateral_force_n": force,
                            "initial_angular_velocity_rad_s": velocity, "damping_nms": damping,
                            "state": state, "interface_count": len(result["joint_results"]),
                            "all_interfaces_stable": result["all_interfaces_stable"],
                            "impact_count": result["impact_count"], "impact_restitution": result["impact_restitution"],
                            "energy_balance_residual_j": result["energy_balance_residual_j"],
                            "base_overturning_moment_z_nm": result["base_overturning_moment_z_nm"],
                        })
    return {
        "worker": "bonded_stack_rocking_sweep",
        "title": "Bonded multi-course masonry rocking and joint equilibrium",
        "scope": "Centred 2-4 course bonded rigid body during rocking, with separate static interface compression/friction checks; no relative course motion or dynamic joint opening/sliding.",
        "cases": len(rows), "state_counts": states,
        "maximum_absolute_energy_balance_residual_j": max_energy,
        "maximum_interface_force_residual_n": max_force,
        "maximum_interface_moment_residual_nm": max_moment,
        "all_interface_equilibrium_conserved": all_equilibrium,
        "all_pivot_counts_match": all_pivots, "all_outputs_finite": all_finite,
        "results": rows,
        "interpretation": "108 cases across 2, 3 and 4 courses, base widths, lateral load, initial angular velocity and damping. This is a baseline before joint-resolved multi-body contact.",
    }


WORKER_FUNCTIONS = {
    "load_path_scaling": load_path_scaling,
    "material_sensitivity": material_sensitivity,
    "masonry_contact_topology": masonry_contact_topology,
    "world_chunking": world_chunking,
    "cpu_scale_benchmark": cpu_scale_benchmark,
    "multi_contact_load_sharing": multi_contact_load_sharing,
    "eccentricity_middle_third_sweep": eccentricity_middle_third_sweep,
    "arch_thrust_sweep": arch_thrust_sweep,
    "arch_profile_sweep": arch_profile_sweep,
    "foundation_bearing_sweep": foundation_bearing_sweep,
    "joint_contact_sweep": joint_contact_sweep,
    "masonry_stack_sweep": masonry_stack_sweep,
    "adjacent_column_lintel_sweep": adjacent_column_lintel_sweep,
    "combined_contact_sweep": combined_contact_sweep,
    "two_block_lateral_sweep": two_block_lateral_sweep,
    "rigid_block_rocking_sweep": rigid_block_rocking_sweep,
    "lateral_masonry_column_sweep": lateral_masonry_column_sweep,
    "rigid_block_dynamic_rocking_sweep": rigid_block_dynamic_rocking_sweep,
    "rigid_block_pivot_switching_sweep": rigid_block_pivot_switching_sweep,
    "block_impact_sweep": block_impact_sweep,
    "bonded_stack_rocking_sweep": bonded_stack_rocking_sweep,
}
WORKERS = tuple(WORKER_FUNCTIONS)


def run_worker(name: str) -> dict[str, Any]:
    if name not in WORKER_FUNCTIONS:
        raise ValueError(f"Unknown worker {name!r}; expected one of {WORKERS}")
    return WORKER_FUNCTIONS[name]()


def write_worker_output(name: str, output_dir: Path) -> dict[str, Any]:
    output_dir.mkdir(parents=True, exist_ok=True)
    result = run_worker(name)
    result["schema_version"] = 1
    result["generated_utc"] = datetime.now(timezone.utc).isoformat()
    result["git_sha"] = os.environ.get("GITHUB_SHA", "local")
    result["github_run_id"] = os.environ.get("GITHUB_RUN_ID", "local")
    (output_dir / "result.json").write_text(
        json.dumps(result, indent=2, sort_keys=True, allow_nan=False) + "\n", encoding="utf-8"
    )
    markdown = [
        f"# {result['title']}", "",
        f"- Worker: {name}",
        f"- Generated: {result['generated_utc']}",
        f"- Git revision: {result['git_sha']}", "",
        result.get("scope", ""), "", "## Findings", "",
        result.get("interpretation", ""), "",
        "Full machine-readable results are in result.json.", "",
        "> Research output only. Not structural certification or a claim of real-world safety.",
    ]
    if name == "load_path_scaling":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Load conservation: {result['all_loads_conserved']}",
            "- Sample height range: 1 to 256 blocks",
        ])
    elif name == "material_sensitivity":
        markdown.extend([
            "", f"- Parameter combinations: {result['cases']}",
            f"- Material strengths: {len(result['parameters']['compressive_strength_pa'])}",
            f"- Joint-efficiency values: {len(result['parameters']['joint_efficiency'])}",
        ])
    elif name == "masonry_contact_topology":
        for pattern, values in result["patterns"].items():
            markdown.append(
                f"- {pattern}: {values['contact_pairs']} contact pairs; "
                f"{values['upper_blocks_with_multiple_lower_contacts']} upper "
                "blocks have multiple lower contacts"
            )
    elif name == "world_chunking":
        markdown.extend([
            "", f"- Occupied cells: {result['occupied_cells']}",
            f"- Dirty cells: {result['dirty_cells']}",
            f"- Dirty chunks: {result['dirty_chunks']} / {result['total_chunks']}",
            f"- Worker elapsed: {result['measurement_ms']:.3f} ms",
        ])
    elif name == "eccentricity_middle_third_sweep":
        markdown.extend(["", f"- Cases: {result['cases']}",
                         f"- All classifications match middle-third rule: {result['all_classifications_match']}",
                         "| Target eccentricity (m) | Actual (m) | Minimum pressure (Pa) | Middle-third OK |",
                         "|---:|---:|---:|:---:|"])
        for row in result["results"]:
            markdown.append(
                f"| {row['target_eccentricity_m']:.2f} | {row['actual_eccentricity_m']:.3f} | "
                f"{row['minimum_pressure_pa']:.3f} | {row['middle_third_ok']} |"
            )
    elif name == "arch_thrust_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Vertical reaction force conserved: {result['all_vertical_reactions_conserved']}",
            f"- Stable arch + abutment cases: {result['stable_case_count']}",
            f"- Thrust-line / combined failures: {result['unstable_case_count']}",
            f"- Abutments passing sliding + overturning: {result['abutment_stable_case_count']}",
            f"- Abutments failing: {result['abutment_unstable_case_count']}",
            "| Pier width (m) | Load case | Left sliding SF | Left overturning SF | Stable |",
            "|---:|:---|---:|---:|:---:|",
        ])
        for row in result["results"]:
            if row["span_m"] == 10.0 and row["rise_to_span"] == 0.30 and row["ring_thickness_m"] == 0.50:
                markdown.append(
                    f"| {row['abutment_width_m']:.1f} | {row['load_case']} | "
                    f"{row['left_sliding_safety_factor']:.3f} | "
                    f"{row['left_overturning_safety_factor']:.3f} | {row['stable']} |"
                )
    elif name == "rigid_block_dynamic_rocking_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Rocking states: {result['state_counts']}",
            f"- Stable endings: {result['stable_ending_count']}",
            f"- Unstable endings: {result['unstable_ending_count']}",
            f"- Maximum energy-balance residual: {result['maximum_absolute_energy_balance_residual_j']:.6f} J",
            f"- All outputs finite: {result['all_outputs_finite']}",
        ])
    elif name == "rigid_block_pivot_switching_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Rocking states: {result['state_counts']}",
            f"- Total impacts / pivot switches: {result['total_impact_count']}",
            f"- Cases with repeated impacts: {result['cases_with_multiple_impacts']}",
            f"- Maximum impacts in one case: {result['maximum_impacts_per_case']}",
            f"- Maximum energy-balance residual: {result['maximum_absolute_energy_balance_residual_j']:.6f} J",
            f"- All pivot counts match: {result['all_pivot_counts_match']}",
            f"- All restitution values valid: {result['all_restitution_values_valid']}",
            f"- All outputs finite: {result['all_outputs_finite']}",
        ])
    elif name == "lateral_masonry_column_sweep":
        markdown.extend([
            "", f"- Columns: {result['cases']}",
            f"- Individual interfaces checked: {result['joint_checks']}",
            f"- Contact states: {result['contact_state_counts']}",
            f"- Horizontal force conservation: **{result['all_horizontal_forces_conserved']}**",
            f"- Conservation failures: {result['conservation_failures']}",
            f"- Stable columns: {result['stable_column_count']}",
            f"- Unstable columns: {result['unstable_column_count']}",
            f"- Maximum base moments: Mx {result['maximum_absolute_base_moment_x_nm'] / 1000:.2f} kN·m; Mz {result['maximum_absolute_base_moment_z_nm'] / 1000:.2f} kN·m",
        ])
    elif name == "rigid_block_rocking_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Rocking states: {result['rocking_state_counts']}",
            f"- Sliding failures: {result['sliding_failures']}",
            f"- Stable blocks: {result['stable_case_count']}",
            f"- Unstable blocks: {result['unstable_case_count']}",
            f"- Maximum rocking interaction: {result['maximum_rocking_interaction']:.3f}",
            f"- Minimum rocking margin: {result['minimum_rocking_margin']:.3f}",
        ])
    elif name == "two_block_lateral_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- All horizontal/vertical forces conserved: {result['all_horizontal_and_vertical_forces_conserved']}",
            f"- Contact states: {result['contact_state_counts']}",
            f"- Interface sliding failures: {result['interface_sliding_failures']}",
            f"- Footing sliding failures: {result['footing_sliding_failures']}",
            f"- Interface bearing failures: {result['interface_bearing_failures']}",
            f"- Footing bearing failures: {result['footing_bearing_failures']}",
            f"- Stable systems: {result['stable_case_count']}",
            f"- Unstable systems: {result['unstable_case_count']}",
        ])
    elif name == "combined_contact_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Contact states: {result['contact_state_counts']}",
            f"- Sliding failures: {result['sliding_failures']}",
            f"- Bearing failures: {result['bearing_failures']}",
            f"- Stable cases: {result['stable_case_count']}",
            f"- Maximum pressure: {result['maximum_pressure_pa'] / 1000:.2f} kPa",
            f"- Maximum vector shear demand: {result['maximum_shear_demand_n'] / 1000:.2f} kN",
        ])
    elif name == "masonry_stack_sweep":
        markdown.extend([
            "", f"- Stacks: {result['cases']}",
            f"- Individual joints checked: {result['joint_checks']}",
            f"- Contact states: {result['contact_state_counts']}",
            f"- Sliding failures: {result['sliding_failures']}",
            f"- Compression failures: {result['compression_failures']}",
            f"- Stable stacks: {result['stable_stack_count']}",
            f"- All force/moment resultants conserved: {result['all_resultants_conserved']}",
            f"- Maximum residuals: vertical {result['maximum_vertical_resultant_error_n']:.3e} N; lateral {result['maximum_lateral_resultant_error_n']:.3e} N; moment {result['maximum_moment_resultant_error_nm']:.3e} N·m",
            "| Courses | Top vertical (kN) | Top lateral (kN) | e / B | μ | c (kPa) | Stable |",
            "|---:|---:|---:|---:|---:|---:|:---:|",
        ])
        for row in result["results"]:
            if row["friction_coefficient"] == 0.60 and row["cohesion_pa"] == 0.0 and row["top_lateral_load_n"] in (0.0, 20000.0) and row["top_eccentricity_ratio"] in (0.0, 0.55):
                markdown.append(
                    f"| {row['course_count']} | {row['top_vertical_load_n'] / 1000:.1f} | "
                    f"{row['top_lateral_load_n'] / 1000:.1f} | {row['top_eccentricity_ratio']:.2f} | "
                    f"{row['friction_coefficient']:.2f} | {row['cohesion_pa'] / 1000:.2f} | "
                    f"{row['stable']} |"
                )
    elif name == "joint_contact_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Contact states: {result['by_contact_state']}",
            f"- Sliding failures: {result['sliding_failures']}",
            f"- Compression failures: {result['compression_failures']}",
            f"- Stable cases: {result['stable_case_count']}",
            "| Normal (kN) | Shear / N | e / L | μ | Cohesion (kPa) | q max (kPa) | Contact | Sliding SF | Stable |",
            "|---:|---:|---:|---:|---:|---:|:---|---:|:---:|",
        ])
        for row in result["results"]:
            if row["normal_force_n"] == 150000.0 and row["friction_coefficient"] == 0.60 and row["cohesion_pa"] == 0.0 and row["compressive_strength_pa"] == 150000.0:
                qmax = row["maximum_pressure_pa"]
                sf = row["sliding_safety_factor"]
                markdown.append(
                    f"| {row['normal_force_n'] / 1000:.1f} | {row['shear_ratio']:.2f} | "
                    f"{row['eccentricity_ratio']:.3f} | {row['friction_coefficient']:.2f} | "
                    f"{row['cohesion_pa'] / 1000:.1f} | "
                    f"{'--' if qmax is None else f'{qmax / 1000:.2f}'} | "
                    f"{row['contact_state']} | {'--' if sf is None else f'{sf:.2f}'} | "
                    f"{row['stable']} |"
                )
    elif name == "foundation_bearing_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Full-compression cases: {result['full_compression_cases']}",
            f"- Partial-contact cases: {result['partial_compression_cases']}",
            f"- No-static-contact cases: {result['no_contact_cases']}",
            f"- Bearing-capacity failures: {result['bearing_capacity_failures']}",
            "| Width (m) | Depth (m) | Load (kN) | e/B | Contact state | q max (kPa) | Stable |",
            "|---:|---:|---:|---:|:---|---:|:---:|",
        ])
        for row in result["results"]:
            if row["width_m"] == 3.0 and row["depth_m"] == 1.0 and row["vertical_load_n"] == 150000.0:
                qmax = row["maximum_pressure_pa"]
                markdown.append(
                    f"| {row['width_m']:.1f} | {row['depth_m']:.1f} | "
                    f"{row['vertical_load_n'] / 1000:.1f} | "
                    f"{row['eccentricity_ratio']:.3f} | {row['contact_state']} | "
                    f"{'--' if qmax is None else f'{qmax / 1000:.2f}'} | {row['stable']} |"
                )
    elif name == "arch_profile_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Vertical force conserved: {result['all_vertical_reactions_conserved']}",
            "| Profile | Cases | Stable | Unstable | Mean thrust (N) |",
            "|:---|---:|---:|---:|---:|",
        ])
        for profile, values in result["by_profile"].items():
            markdown.append(
                f"| {profile} | {values['cases']} | {values['stable_cases']} | "
                f"{values['unstable_cases']} | {values['mean_thrust_n']:.2f} |"
            )
    elif name == "cpu_scale_benchmark":
        markdown.extend(["", "| Blocks | Elapsed ms | Stable |", "|---:|---:|---:|"])
        for row in result["results"]:
            markdown.append(
                f"| {row['blocks']} | {row['elapsed_ms']:.3f} | {row['stable_count']} |"
            )

    elif name == "block_impact_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- Maximum momentum residual: {result['maximum_momentum_residual_kg_m_s']:.3e} kg·m/s",
            f"- Maximum energy gain: {result['maximum_energy_gain_j']:.3e} J",
            f"- Momentum conserved: {result['all_momentum_conserved']}",
            f"- Kinetic energy non-increasing: {result['all_energy_nonincreasing']}",
            f"- All outputs finite: {result['all_outputs_finite']}",
        ])

    elif name == "bonded_stack_rocking_sweep":
        markdown.extend([
            "", f"- Cases: {result['cases']}",
            f"- State counts: {result['state_counts']}",
            f"- Maximum energy residual: {result['maximum_absolute_energy_balance_residual_j']:.6f} J",
            f"- Maximum interface force residual: {result['maximum_interface_force_residual_n']:.3e} N",
            f"- Maximum interface moment residual: {result['maximum_interface_moment_residual_nm']:.3e} N·m",
            f"- Interface equilibrium conserved: {result['all_interface_equilibrium_conserved']}",
            f"- All pivot counts match: {result['all_pivot_counts_match']}",
            f"- All outputs finite: {result['all_outputs_finite']}",
        ])
    (output_dir / "result.md").write_text("\n".join(markdown) + "\n", encoding="utf-8")
    return result


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--worker", choices=WORKERS, required=True)
    parser.add_argument("--output", type=Path, default=Path("worker-output"))
    args = parser.parse_args()
    write_worker_output(args.worker, args.output)


if __name__ == "__main__":
    main()
