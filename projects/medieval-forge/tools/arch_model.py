"""Simplified three-hinged parabolic masonry arch reference model.

This is a deterministic vertical-load thrust-line approximation for gameplay and
research. It is not a finite-element solver or a real structural certification.
"""
from __future__ import annotations

from dataclasses import dataclass
import math
from typing import Iterable


@dataclass(frozen=True)
class ArchPointLoad:
    x_m: float
    force_n: float

    def __post_init__(self) -> None:
        if self.x_m < 0:
            raise ValueError("point-load x_m must be >= 0")
        if self.force_n < 0:
            raise ValueError("point-load force_n must be >= 0")


@dataclass(frozen=True)
class MasonryCourse:
    """One centred, rectangular masonry course in a vertical planar stack."""

    height_m: float
    width_m: float
    depth_m: float
    weight_n: float
    vertical_load_n: float = 0.0
    vertical_load_eccentricity_m: float = 0.0
    lateral_load_n: float = 0.0
    lateral_load_height_m: float | None = None
    applied_moment_nm: float = 0.0


def arch_profile_height(x_m: float, span_m: float, rise_m: float,
                        arch_profile: str = "parabolic") -> float:
    """Return centreline height for one of the supported arch profiles."""
    if arch_profile not in {"parabolic", "pointed", "segmental", "round"}:
        raise ValueError(f"unsupported arch_profile: {arch_profile}")
    if arch_profile == "round":
        rise_m = span_m / 2.0
    u = x_m / span_m
    if arch_profile == "parabolic":
        return 4.0 * rise_m * u * (1.0 - u)
    if arch_profile == "pointed":
        # Symmetric cusp made from two power-law curves. The exponent is
        # intentionally below one to create a pointed crown.
        return rise_m * (1.0 - abs(2.0 * u - 1.0) ** 0.8)
    # Circular arc through both springings and the configured crown.
    radius = (span_m**2 + 4.0 * rise_m**2) / (8.0 * rise_m)
    root = max(0.0, radius**2 - (x_m - span_m / 2.0) ** 2) ** 0.5
    return rise_m - radius + root


def evaluate_parabolic_arch(
    span_m: float,
    rise_m: float,
    ring_thickness_m: float,
    voussoir_weights_n: Iterable[float],
    point_loads: Iterable[ArchPointLoad] = (),
    arch_profile: str = "parabolic",
) -> dict:
    """Calculate vertical reactions, crown-hinge horizontal thrust, and thrust line.

    Voussoir self-weights are applied at the centre of each equal-length segment.
    External point loads act at their specified horizontal positions. The model
    derives horizontal thrust by enforcing a hinge at the crown, then compares
    the resulting thrust line with the parabolic arch centreline at every
    voussoir joint.

    Compression-only stability is approximated by requiring the thrust line to
    remain within +/- ring_thickness_m / 2 of the arch centreline at each joint.
    It omits shear/friction, voussoir rotation, local crushing, lateral loads,
    transverse geometry, and dynamic collapse.
    """
    if arch_profile not in {"parabolic", "pointed", "segmental", "round"}:
        raise ValueError(f"unsupported arch_profile: {arch_profile}")
    if span_m <= 0:
        raise ValueError("span_m must be positive")
    if rise_m <= 0:
        raise ValueError("rise_m must be positive")
    if ring_thickness_m <= 0:
        raise ValueError("ring_thickness_m must be positive")

    weights = tuple(float(value) for value in voussoir_weights_n)
    if len(weights) < 3:
        raise ValueError("at least three voussoir weights are required")
    if any(value < 0 for value in weights):
        raise ValueError("voussoir weights must be non-negative")
    if sum(weights) <= 0:
        raise ValueError("total voussoir weight must be positive")

    if arch_profile == "round":
        rise_m = span_m / 2.0
    n = len(weights)
    segment_length = span_m / n
    loads: list[tuple[float, float]] = [
        ((index + 0.5) * segment_length, weight)
        for index, weight in enumerate(weights)
        if weight > 0
    ]
    external = tuple(point_loads)
    for load in external:
        if load.x_m > span_m:
            raise ValueError("point-load x_m must be within the arch span")
        if load.force_n > 0:
            loads.append((load.x_m, load.force_n))

    total_load = sum(force for _, force in loads)
    if total_load <= 0:
        raise ValueError("total arch load must be positive")

    vertical_left = sum(
        force * (span_m - x_position) / span_m
        for x_position, force in loads
    )
    vertical_right = total_load - vertical_left

    def beam_moment(x_position: float) -> float:
        return vertical_left * x_position - sum(
            force * max(0.0, x_position - load_x)
            for load_x, force in loads
        )

    crown_x = span_m / 2.0
    crown_moment = beam_moment(crown_x)
    if crown_moment <= 0:
        raise ValueError("loads produce no positive crown bending moment")
    crown_height = arch_profile_height(span_m / 2.0, span_m, rise_m, arch_profile)
    horizontal_thrust = crown_moment / crown_height
    if horizontal_thrust <= 0:
        raise ValueError("horizontal thrust must be positive")

    half_thickness = ring_thickness_m / 2.0
    samples = []
    deviations = []
    for joint_index in range(n + 1):
        x_position = joint_index * segment_length
        arch_y = arch_profile_height(x_position, span_m, rise_m, arch_profile)
        thrust_y = beam_moment(x_position) / horizontal_thrust
        deviation = thrust_y - arch_y
        deviations.append(abs(deviation))
        samples.append({
            "joint_index": joint_index,
            "x_m": x_position,
            "arch_centreline_y_m": arch_y,
            "thrust_line_y_m": thrust_y,
            "deviation_m": deviation,
            "inside_ring": abs(deviation) <= half_thickness + 1e-9,
        })

    maximum_deviation = max(deviations)
    stable = maximum_deviation <= half_thickness + 1e-9
    return {
        "span_m": span_m,
        "rise_m": rise_m,
        "arch_profile": arch_profile,
        "ring_thickness_m": ring_thickness_m,
        "voussoir_count": n,
        "total_vertical_load_n": total_load,
        "left_vertical_reaction_n": vertical_left,
        "right_vertical_reaction_n": vertical_right,
        "horizontal_abutment_thrust_n": horizontal_thrust,
        "maximum_thrust_line_deviation_m": maximum_deviation,
        "thrust_line_within_ring": stable,
        "stable": stable,
        "samples": samples,
        "assumptions": [
            f"{arch_profile} arch centreline",
            "equal horizontal voussoir segments",
            "vertical gravity and point loads only",
            "three-hinged equilibrium with crown hinge",
            "compression thrust line must remain within ring thickness",
        ],
    }



def evaluate_foundation_bearing(
    vertical_load_n: float,
    moment_nm: float,
    width_m: float,
    depth_m: float,
    allowable_bearing_pressure_pa: float = 250_000.0,
    subgrade_modulus_n_m3: float = 50_000_000.0,
) -> dict:
    """Estimate rigid rectangular footing pressure under a vertical load and moment.

    The model uses a linear pressure plane while the resultant remains in the
    middle third. Outside the middle third it switches to a triangular,
    compression-only contact patch. The stated bearing pressure and subgrade
    modulus are provisional game parameters, not site-specific soil properties.
    """
    if vertical_load_n <= 0:
        raise ValueError("foundation vertical load must be positive")
    if width_m <= 0 or depth_m <= 0:
        raise ValueError("foundation dimensions must be positive")
    if allowable_bearing_pressure_pa <= 0:
        raise ValueError("allowable bearing pressure must be positive")
    if subgrade_modulus_n_m3 <= 0:
        raise ValueError("subgrade modulus must be positive")

    eccentricity_m = abs(moment_nm) / vertical_load_n
    average_pressure_pa = vertical_load_n / (width_m * depth_m)
    middle_third_limit_m = width_m / 6.0
    half_width_m = width_m / 2.0

    if eccentricity_m >= half_width_m:
        contact_state = "no_static_contact"
        contact_width_m = 0.0
        minimum_pressure_pa = None
        maximum_pressure_pa = None
    elif eccentricity_m <= middle_third_limit_m:
        contact_state = "full_compression"
        contact_width_m = width_m
        minimum_pressure_pa = average_pressure_pa * (
            1.0 - 6.0 * eccentricity_m / width_m
        )
        maximum_pressure_pa = average_pressure_pa * (
            1.0 + 6.0 * eccentricity_m / width_m
        )
    else:
        contact_state = "partial_compression"
        contact_width_m = 3.0 * (half_width_m - eccentricity_m)
        minimum_pressure_pa = 0.0
        maximum_pressure_pa = (
            2.0 * vertical_load_n / (contact_width_m * depth_m)
        )

    bearing_capacity_ok = (
        maximum_pressure_pa is not None
        and maximum_pressure_pa <= allowable_bearing_pressure_pa
    )
    contact_exists = contact_width_m > 0.0
    return {
        "vertical_load_n": vertical_load_n,
        "moment_nm": moment_nm,
        "eccentricity_m": eccentricity_m,
        "middle_third_limit_m": middle_third_limit_m,
        "middle_third_ok": eccentricity_m <= middle_third_limit_m,
        "contact_state": contact_state,
        "contact_width_m": contact_width_m,
        "contact_area_m2": contact_width_m * depth_m,
        "average_pressure_pa": average_pressure_pa,
        "minimum_pressure_pa": minimum_pressure_pa,
        "maximum_pressure_pa": maximum_pressure_pa,
        "allowable_bearing_pressure_pa": allowable_bearing_pressure_pa,
        "bearing_capacity_ok": bearing_capacity_ok,
        "estimated_settlement_m": average_pressure_pa / subgrade_modulus_n_m3,
        "settlement_model": "uniform-pressure Winkler estimate using a provisional subgrade modulus",
        "stable": contact_exists and bearing_capacity_ok,
    }


def evaluate_masonry_joint_contact(
    normal_force_n: float,
    shear_force_n: float,
    moment_nm: float,
    joint_length_m: float,
    joint_depth_m: float,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
) -> dict:
    """Check a single rectangular masonry interface under a planar force resultant.

    Compression is positive. The normal force and bending moment define a
    compression-only pressure patch using the same full/partial/no-contact
    footing envelope as the reference foundation model. Shear is resisted by
    Coulomb friction plus an optional cohesion term over the compressed area.

    This is a local joint constitutive check. It does not solve an arch's global
    equilibrium, block rotations, compatible displacement, or a multi-joint
    contact network.
    """
    if joint_length_m <= 0 or joint_depth_m <= 0:
        raise ValueError("joint dimensions must be positive")
    if friction_coefficient < 0:
        raise ValueError("friction_coefficient must be non-negative")
    if cohesion_pa < 0:
        raise ValueError("cohesion_pa must be non-negative")
    if compressive_strength_pa <= 0:
        raise ValueError("compressive_strength_pa must be positive")

    if normal_force_n <= 0:
        return {
            "normal_force_n": normal_force_n,
            "shear_force_n": abs(shear_force_n),
            "moment_nm": moment_nm,
            "contact_state": "open",
            "contact_width_m": 0.0,
            "contact_area_m2": 0.0,
            "maximum_pressure_pa": None,
            "compression_ok": False,
            "friction_capacity_n": 0.0,
            "cohesion_capacity_n": 0.0,
            "shear_capacity_n": 0.0,
            "sliding_safety_factor": 0.0 if shear_force_n else None,
            "sliding_ok": shear_force_n == 0,
            "stable": False,
        }

    bearing = evaluate_foundation_bearing(
        vertical_load_n=normal_force_n,
        moment_nm=moment_nm,
        width_m=joint_length_m,
        depth_m=joint_depth_m,
        allowable_bearing_pressure_pa=compressive_strength_pa,
        subgrade_modulus_n_m3=50_000_000.0,
    )
    contact_area = float(bearing["contact_area_m2"])
    friction_capacity = friction_coefficient * normal_force_n
    cohesion_capacity = cohesion_pa * contact_area
    shear_capacity = friction_capacity + cohesion_capacity
    shear_demand = abs(shear_force_n)
    sliding_safety_factor = None if shear_demand == 0 else shear_capacity / shear_demand
    sliding_ok = True if sliding_safety_factor is None else sliding_safety_factor >= 1.0
    compression_ok = bool(bearing["bearing_capacity_ok"])
    contact_ok = str(bearing["contact_state"]) != "no_static_contact"
    return {
        "normal_force_n": normal_force_n,
        "shear_force_n": shear_demand,
        "moment_nm": moment_nm,
        "contact_state": bearing["contact_state"],
        "contact_width_m": bearing["contact_width_m"],
        "contact_area_m2": contact_area,
        "eccentricity_m": bearing["eccentricity_m"],
        "maximum_pressure_pa": bearing["maximum_pressure_pa"],
        "compressive_strength_pa": compressive_strength_pa,
        "compression_ok": compression_ok,
        "friction_coefficient": friction_coefficient,
        "friction_capacity_n": friction_capacity,
        "cohesion_pa": cohesion_pa,
        "cohesion_capacity_n": cohesion_capacity,
        "shear_capacity_n": shear_capacity,
        "sliding_safety_factor": sliding_safety_factor,
        "sliding_ok": sliding_ok,
        "stable": contact_ok and compression_ok and sliding_ok,
    }


def evaluate_masonry_stack(
    courses: Iterable[MasonryCourse],
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
) -> dict:
    """Check every interface in a centred vertical stack of masonry courses.

    Courses are ordered bottom-to-top. For each interface, the resultant is
    accumulated from all courses above it: vertical compression, horizontal
    shear, and the moment of lateral/vertical eccentric loads about the joint.
    Different course widths/depths are treated as centred, so the joint face is
    the overlap of the two adjacent rectangles.

    This is an exact free-body resultant calculation for a one-dimensional
    stack with planar interfaces. It does not solve a 2D/3D contact network,
    block rotations, non-centred support topology, or displacement compatibility.
    """
    course_list = list(courses)
    if len(course_list) < 2:
        raise ValueError("masonry stack must contain at least two courses")
    if friction_coefficient < 0 or cohesion_pa < 0 or compressive_strength_pa <= 0:
        raise ValueError("joint material parameters are invalid")

    for index, course in enumerate(course_list):
        values = (
            course.height_m, course.width_m, course.depth_m, course.weight_n,
            course.vertical_load_n, course.vertical_load_eccentricity_m,
            course.lateral_load_n, course.applied_moment_nm,
        )
        if not all(math.isfinite(value) for value in values):
            raise ValueError(f"course {index} contains a non-finite property")
        if course.height_m <= 0 or course.width_m <= 0 or course.depth_m <= 0:
            raise ValueError(f"course {index} dimensions must be positive")
        if course.weight_n < 0 or course.vertical_load_n < 0:
            raise ValueError(f"course {index} vertical loads must be non-negative")
        if course.lateral_load_height_m is not None:
            if not math.isfinite(course.lateral_load_height_m):
                raise ValueError(f"course {index} lateral load height must be finite")
            if not 0 <= course.lateral_load_height_m <= course.height_m:
                raise ValueError(f"course {index} lateral load height is outside the course")

    joint_results = []
    for lower_index in range(len(course_list) - 1):
        normal_force_n = 0.0
        shear_force_n = 0.0
        moment_nm = 0.0
        height_above_joint_m = 0.0
        for course in course_list[lower_index + 1:]:
            normal_force_n += course.weight_n + course.vertical_load_n
            shear_force_n += course.lateral_load_n
            load_height = (
                course.height_m * 0.5
                if course.lateral_load_height_m is None
                else course.lateral_load_height_m
            )
            moment_nm += (
                course.applied_moment_nm
                + course.lateral_load_n * (height_above_joint_m + load_height)
                + course.vertical_load_n * course.vertical_load_eccentricity_m
            )
            height_above_joint_m += course.height_m

        lower_course = course_list[lower_index]
        upper_course = course_list[lower_index + 1]
        joint_length_m = min(lower_course.width_m, upper_course.width_m)
        joint_depth_m = min(lower_course.depth_m, upper_course.depth_m)
        contact = evaluate_masonry_joint_contact(
            normal_force_n=normal_force_n,
            shear_force_n=shear_force_n,
            moment_nm=moment_nm,
            joint_length_m=joint_length_m,
            joint_depth_m=joint_depth_m,
            friction_coefficient=friction_coefficient,
            cohesion_pa=cohesion_pa,
            compressive_strength_pa=compressive_strength_pa,
        )
        joint_results.append({
            "lower_course_index": lower_index,
            "upper_course_index": lower_index + 1,
            "normal_force_n": normal_force_n,
            "shear_force_n": shear_force_n,
            "moment_nm": moment_nm,
            "joint_length_m": joint_length_m,
            "joint_depth_m": joint_depth_m,
            "contact": contact,
            "stable": bool(contact["stable"]),
        })

    return {
        "course_count": len(course_list),
        "joint_count": len(joint_results),
        "stable_joint_count": sum(bool(item["stable"]) for item in joint_results),
        "failed_joint_count": sum(not bool(item["stable"]) for item in joint_results),
        "stable": all(bool(item["stable"]) for item in joint_results),
        "joints": joint_results,
        "equilibrium_note": (
            "Each joint resultant is accumulated from all applied loads above "
            "that interface; the stack is a centred planar free-body model."
        ),
    }


def evaluate_abutment_stability(
    vertical_reaction_n: float,
    horizontal_thrust_n: float,
    width_m: float,
    depth_m: float,
    height_m: float,
    density_kg_m3: float = 2200.0,
    friction_coefficient: float = 0.60,
    load_height_m: float | None = None,
    allowable_bearing_pressure_pa: float = 250_000.0,
    subgrade_modulus_n_m3: float = 50_000_000.0,
) -> dict:
    """Run a bounded gameplay sliding/overturning check for one rectangular pier.

    The vertical arch reaction and the pier's own weight provide the normal
    force. Sliding resistance is mu*N. Overturning resistance is N*width/2,
    compared with horizontal thrust acting at load_height_m. The model assumes
    centred vertical force and a rigid rectangular base; it omits soil failure,
    eccentric vertical bearing, joint opening, pier bending, and safety-code
    partial factors. It is an early gameplay filter, not engineering certification.
    """
    if vertical_reaction_n < 0 or horizontal_thrust_n < 0:
        raise ValueError("abutment reactions must be non-negative")
    if width_m <= 0 or depth_m <= 0 or height_m <= 0:
        raise ValueError("abutment dimensions must be positive")
    if density_kg_m3 <= 0:
        raise ValueError("abutment density must be positive")
    if not 0 < friction_coefficient <= 1:
        raise ValueError("friction_coefficient must be in (0, 1]")
    application_height = height_m if load_height_m is None else load_height_m
    if application_height < 0:
        raise ValueError("load_height_m must be non-negative")

    pier_weight_n = width_m * depth_m * height_m * density_kg_m3 * 9.80665
    normal_force_n = vertical_reaction_n + pier_weight_n
    sliding_capacity_n = friction_coefficient * normal_force_n
    sliding_safety_factor = (
        float("inf") if horizontal_thrust_n == 0
        else sliding_capacity_n / horizontal_thrust_n
    )
    overturning_resistance_nm = normal_force_n * width_m * 0.5
    overturning_demand_nm = horizontal_thrust_n * application_height
    overturning_safety_factor = (
        float("inf") if overturning_demand_nm == 0
        else overturning_resistance_nm / overturning_demand_nm
    )
    sliding_ok = sliding_safety_factor >= 1.0
    overturning_ok = overturning_safety_factor >= 1.0
    foundation_bearing = evaluate_foundation_bearing(
        vertical_load_n=normal_force_n,
        moment_nm=overturning_demand_nm,
        width_m=width_m,
        depth_m=depth_m,
        allowable_bearing_pressure_pa=allowable_bearing_pressure_pa,
        subgrade_modulus_n_m3=subgrade_modulus_n_m3,
    )

    return {
        "vertical_reaction_n": vertical_reaction_n,
        "horizontal_thrust_n": horizontal_thrust_n,
        "pier_weight_n": pier_weight_n,
        "normal_force_n": normal_force_n,
        "sliding_capacity_n": sliding_capacity_n,
        "sliding_safety_factor": sliding_safety_factor,
        "overturning_resistance_nm": overturning_resistance_nm,
        "overturning_demand_nm": overturning_demand_nm,
        "overturning_safety_factor": overturning_safety_factor,
        "sliding_ok": sliding_ok,
        "overturning_ok": overturning_ok,
        "foundation_bearing": foundation_bearing,
        "stable": sliding_ok and overturning_ok and foundation_bearing["stable"],
    }
