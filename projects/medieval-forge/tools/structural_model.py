"""Grid-aligned masonry reference model for Medieval Forge.

The model solves vertical gravity loads and compression-only bearing pressure on
rectangular contact faces. It is a deterministic gameplay approximation, not
engineering certification or a general finite-element solver.
"""
from __future__ import annotations

from dataclasses import dataclass
import math
from typing import Any, Iterable


@dataclass(frozen=True)
class Block:
    block_id: str
    cell: tuple[int, int, int]
    mass_kg: float = 2200.0
    compressive_strength_pa: float = 30.0e6
    bearing_area_m2: float = 0.92
    joint_efficiency: float = 0.22
    dimensions_cells: tuple[int, int, int] = (1, 1, 1)

    def __post_init__(self) -> None:
        if not self.block_id:
            raise ValueError("block_id must not be empty")
        if len(self.cell) != 3 or any(type(v) is not int for v in self.cell):
            raise ValueError("cell must contain three integer grid coordinates")
        if self.cell[1] < 0:
            raise ValueError("block y-cell must be >= 0")
        if self.mass_kg <= 0:
            raise ValueError("mass_kg must be positive")
        if self.compressive_strength_pa <= 0:
            raise ValueError("compressive_strength_pa must be positive")
        if self.bearing_area_m2 <= 0:
            raise ValueError("bearing_area_m2 must be positive")
        if not 0 < self.joint_efficiency <= 1:
            raise ValueError("joint_efficiency must be in (0, 1]")
        if (
            len(self.dimensions_cells) != 3
            or any(type(v) is not int or v <= 0 for v in self.dimensions_cells)
        ):
            raise ValueError("dimensions_cells must contain three positive integers")


@dataclass(frozen=True)
class LateralMasonryCourse:
    """One centred course in a vertical masonry column with optional lateral loads."""

    height_m: float
    width_m: float
    depth_m: float
    weight_n: float
    lateral_force_x_n: float = 0.0
    lateral_force_z_n: float = 0.0
    load_height_m: float | None = None
    applied_moment_x_nm: float = 0.0
    applied_moment_z_nm: float = 0.0
    vertical_load_n: float = 0.0
    vertical_eccentricity_x_m: float = 0.0
    vertical_eccentricity_z_m: float = 0.0


def _bearing_pressure(
    force_n: float,
    resultant_x_m: float,
    resultant_z_m: float,
    centre_x_m: float,
    centre_z_m: float,
    width_m: float,
    depth_m: float,
) -> dict[str, float | bool]:
    """Linear compression-only pressure plane over a rectangular bearing face.

    The pressure plane is chosen to conserve vertical force and first moments.
    A negative edge pressure means tension would be required and full contact
    is not possible in this compression-only model.
    """
    area = width_m * depth_m
    if force_n <= 0.0 or area <= 0.0:
        raise ValueError("bearing force and area must be positive")
    eccentricity_x = resultant_x_m - centre_x_m
    eccentricity_z = resultant_z_m - centre_z_m
    mean_pressure = force_n / area
    gradient_x = 12.0 * force_n * eccentricity_x / (area * width_m**2)
    gradient_z = 12.0 * force_n * eccentricity_z / (area * depth_m**2)
    edge_pressure_delta = (
        abs(gradient_x) * width_m / 2.0
        + abs(gradient_z) * depth_m / 2.0
    )
    minimum_pressure = mean_pressure - edge_pressure_delta
    maximum_pressure = mean_pressure + edge_pressure_delta
    # This is the rectangular kern/middle-third condition for biaxial
    # eccentricity under a linear compression-only pressure assumption.
    middle_third_ok = minimum_pressure >= -1e-8
    return {
        "eccentricity_x_m": eccentricity_x,
        "eccentricity_z_m": eccentricity_z,
        "mean_pressure_pa": mean_pressure,
        "pressure_gradient_x_pa_per_m": gradient_x,
        "pressure_gradient_z_pa_per_m": gradient_z,
        "minimum_pressure_pa": minimum_pressure,
        "maximum_pressure_pa": maximum_pressure,
        "middle_third_ok": middle_third_ok,
    }


def evaluate_combined_contact(
    normal_force_n: float,
    shear_x_n: float,
    shear_z_n: float,
    moment_x_nm: float,
    moment_z_nm: float,
    width_m: float,
    depth_m: float,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
) -> dict[str, Any]:
    """Evaluate one rectangular masonry interface under biaxial combined loading.

    Positive normal force is compression. Moments are defined so that the
    vertical pressure resultant is offset by ex = Mz/N and ez = -Mx/N.
    The pressure plane exactly conserves normal force and both first moments
    while full compression contact is maintained. If its minimum pressure is
    negative, the model marks partial-contact analysis as required rather than
    pretending a tensile masonry interface can carry load.

    Tangential shear is resisted by the scalar Coulomb/cohesion envelope
    sqrt(Vx² + Vz²) <= mu*N + c*A. This is a local contact primitive, not a
    displacement-compatible multi-block solver.
    """
    values = (
        normal_force_n, shear_x_n, shear_z_n, moment_x_nm, moment_z_nm,
        width_m, depth_m, friction_coefficient, cohesion_pa,
        compressive_strength_pa,
    )
    if not all(value == value and abs(value) != float("inf") for value in values):
        raise ValueError("combined contact inputs must be finite")
    if width_m <= 0.0 or depth_m <= 0.0:
        raise ValueError("contact dimensions must be positive")
    if friction_coefficient < 0.0 or cohesion_pa < 0.0:
        raise ValueError("friction and cohesion must be non-negative")
    if compressive_strength_pa <= 0.0:
        raise ValueError("compressive strength must be positive")

    shear_demand = (shear_x_n**2 + shear_z_n**2) ** 0.5
    area = width_m * depth_m
    if normal_force_n <= 0.0:
        return {
            "contact_state": "open",
            "normal_force_n": normal_force_n,
            "shear_x_n": shear_x_n,
            "shear_z_n": shear_z_n,
            "shear_demand_n": shear_demand,
            "moment_x_nm": moment_x_nm,
            "moment_z_nm": moment_z_nm,
            "eccentricity_x_m": None,
            "eccentricity_z_m": None,
            "minimum_pressure_pa": None,
            "maximum_pressure_pa": None,
            "friction_capacity_n": 0.0,
            "cohesion_capacity_n": 0.0,
            "shear_capacity_n": 0.0,
            "sliding_safety_factor": 0.0 if shear_demand else None,
            "bearing_ok": False,
            "sliding_ok": shear_demand == 0.0,
            "stable": False,
        }

    centre_x = width_m / 2.0
    centre_z = depth_m / 2.0
    eccentricity_x = moment_z_nm / normal_force_n
    eccentricity_z = -moment_x_nm / normal_force_n
    pressure = _bearing_pressure(
        normal_force_n,
        centre_x + eccentricity_x,
        centre_z + eccentricity_z,
        centre_x,
        centre_z,
        width_m,
        depth_m,
    )
    if pressure["minimum_pressure_pa"] >= -1e-8:
        contact_state = "full_compression"
    else:
        contact_state = "partial_contact_required"

    maximum_pressure = float(pressure["maximum_pressure_pa"])
    bearing_ok = (
        contact_state == "full_compression"
        and maximum_pressure <= compressive_strength_pa
    )
    friction_capacity = friction_coefficient * normal_force_n
    cohesion_capacity = cohesion_pa * area
    shear_capacity = friction_capacity + cohesion_capacity
    sliding_factor = None if shear_demand == 0.0 else shear_capacity / shear_demand
    sliding_ok = True if sliding_factor is None else sliding_factor >= 1.0
    return {
        **pressure,
        "contact_state": contact_state,
        "normal_force_n": normal_force_n,
        "shear_x_n": shear_x_n,
        "shear_z_n": shear_z_n,
        "shear_demand_n": shear_demand,
        "moment_x_nm": moment_x_nm,
        "moment_z_nm": moment_z_nm,
        "eccentricity_x_m": eccentricity_x,
        "eccentricity_z_m": eccentricity_z,
        "friction_coefficient": friction_coefficient,
        "friction_capacity_n": friction_capacity,
        "cohesion_pa": cohesion_pa,
        "cohesion_capacity_n": cohesion_capacity,
        "shear_capacity_n": shear_capacity,
        "sliding_safety_factor": sliding_factor,
        "compressive_strength_pa": compressive_strength_pa,
        "bearing_ok": bearing_ok,
        "sliding_ok": sliding_ok,
        "stable": bearing_ok and sliding_ok,
    }


def evaluate_two_block_lateral_system(
    lower_height_m: float,
    lower_width_m: float,
    lower_depth_m: float,
    lower_weight_n: float,
    upper_height_m: float,
    upper_width_m: float,
    upper_depth_m: float,
    upper_weight_n: float,
    lateral_force_x_n: float = 0.0,
    lateral_force_z_n: float = 0.0,
    lateral_load_height_m: float | None = None,
    applied_moment_x_nm: float = 0.0,
    applied_moment_z_nm: float = 0.0,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
) -> dict[str, Any]:
    """Check a centred two-block stack under a horizontal load on the upper block.

    The upper interface sees the upper block's normal load and the lateral load
    acting at its specified height above that interface. The lower footing sees
    the combined block weights and the same horizontal force acting through the
    full height above ground. Both interfaces are checked with the biaxial
    combined-contact primitive. No block rotation or nonlinear partial-contact
    redistribution is solved.
    """
    values = (
        lower_height_m, lower_width_m, lower_depth_m, lower_weight_n,
        upper_height_m, upper_width_m, upper_depth_m, upper_weight_n,
        lateral_force_x_n, lateral_force_z_n, applied_moment_x_nm,
        applied_moment_z_nm, friction_coefficient, cohesion_pa,
        compressive_strength_pa,
    )
    if not all(value == value and abs(value) != float("inf") for value in values):
        raise ValueError("two-block system inputs must be finite")
    if min(lower_height_m, lower_width_m, lower_depth_m,
           upper_height_m, upper_width_m, upper_depth_m) <= 0.0:
        raise ValueError("two-block geometry must be positive")
    if lower_weight_n <= 0.0 or upper_weight_n <= 0.0:
        raise ValueError("two-block weights must be positive")
    load_height = upper_height_m * 0.5 if lateral_load_height_m is None else lateral_load_height_m
    if not 0.0 <= load_height <= upper_height_m:
        raise ValueError("lateral load height must lie within the upper block")
    if friction_coefficient < 0.0 or cohesion_pa < 0.0 or compressive_strength_pa <= 0.0:
        raise ValueError("contact material parameters are invalid")

    interface_width = min(lower_width_m, upper_width_m)
    interface_depth = min(lower_depth_m, upper_depth_m)
    interface_moment_x = applied_moment_x_nm - lateral_force_z_n * load_height
    interface_moment_z = applied_moment_z_nm + lateral_force_x_n * load_height
    interface_contact = evaluate_combined_contact(
        normal_force_n=upper_weight_n,
        shear_x_n=lateral_force_x_n,
        shear_z_n=lateral_force_z_n,
        moment_x_nm=interface_moment_x,
        moment_z_nm=interface_moment_z,
        width_m=interface_width,
        depth_m=interface_depth,
        friction_coefficient=friction_coefficient,
        cohesion_pa=cohesion_pa,
        compressive_strength_pa=compressive_strength_pa,
    )

    total_weight = lower_weight_n + upper_weight_n
    total_height = lower_height_m + load_height
    base_moment_x = applied_moment_x_nm - lateral_force_z_n * total_height
    base_moment_z = applied_moment_z_nm + lateral_force_x_n * total_height
    footing_contact = evaluate_combined_contact(
        normal_force_n=total_weight,
        shear_x_n=lateral_force_x_n,
        shear_z_n=lateral_force_z_n,
        moment_x_nm=base_moment_x,
        moment_z_nm=base_moment_z,
        width_m=lower_width_m,
        depth_m=lower_depth_m,
        friction_coefficient=friction_coefficient,
        cohesion_pa=cohesion_pa,
        compressive_strength_pa=compressive_strength_pa,
    )
    return {
        "lower_weight_n": lower_weight_n,
        "upper_weight_n": upper_weight_n,
        "total_vertical_reaction_n": total_weight,
        "lateral_force_x_n": lateral_force_x_n,
        "lateral_force_z_n": lateral_force_z_n,
        "lateral_load_height_m": load_height,
        "total_height_to_load_m": total_height,
        "interface_contact": interface_contact,
        "footing_contact": footing_contact,
        "horizontal_force_conserved": (
            interface_contact["shear_x_n"] == footing_contact["shear_x_n"]
            and interface_contact["shear_z_n"] == footing_contact["shear_z_n"]
        ),
        "vertical_force_conserved": (
            total_weight == lower_weight_n + upper_weight_n
        ),
        "stable": bool(interface_contact["stable"] and footing_contact["stable"]),
        "scope": (
            "Centred two-block static system; checks local interface and footing "
            "pressure/shear. It does not compute displacement, rotation, rocking "
            "history, or nonlinear partial-contact redistribution."
        ),
    }


def evaluate_rigid_block_stability(
    weight_n: float,
    width_m: float,
    depth_m: float,
    height_m: float,
    shear_x_n: float = 0.0,
    shear_z_n: float = 0.0,
    load_height_m: float | None = None,
    applied_moment_x_nm: float = 0.0,
    applied_moment_z_nm: float = 0.0,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
) -> dict[str, Any]:
    """Estimate quasi-static sliding and rocking onset for one rigid rectangular block.

    Overturning about the two horizontal footprint axes is checked with a linear
    interaction: |Mx|/(W*depth/2) + |Mz|/(W*width/2). A value below one keeps
    the gravity resultant inside the footprint; one is incipient rocking; above
    one is static overturning. Horizontal sliding uses a Coulomb-plus-cohesion
    resistance. This is a threshold model, not a time-domain rocking simulation.
    """
    values = (
        weight_n, width_m, depth_m, height_m, shear_x_n, shear_z_n,
        applied_moment_x_nm, applied_moment_z_nm, friction_coefficient,
        cohesion_pa,
    )
    if not all(value == value and abs(value) != float("inf") for value in values):
        raise ValueError("rigid-block inputs must be finite")
    if min(weight_n, width_m, depth_m, height_m) <= 0.0:
        raise ValueError("rigid-block weight and geometry must be positive")
    load_height = height_m * 0.5 if load_height_m is None else load_height_m
    if not 0.0 <= load_height <= height_m:
        raise ValueError("load height must lie within the block")
    if friction_coefficient < 0.0 or cohesion_pa < 0.0:
        raise ValueError("friction and cohesion must be non-negative")

    moment_x = applied_moment_x_nm - shear_z_n * load_height
    moment_z = applied_moment_z_nm + shear_x_n * load_height
    restoring_moment_x = weight_n * depth_m * 0.5
    restoring_moment_z = weight_n * width_m * 0.5
    rocking_ratio_x = abs(moment_x) / restoring_moment_x
    rocking_ratio_z = abs(moment_z) / restoring_moment_z
    rocking_interaction = rocking_ratio_x + rocking_ratio_z
    rocking_margin = 1.0 - rocking_interaction
    rocking_onset = rocking_interaction >= 1.0
    rocking_ok = not rocking_onset

    shear_demand = (shear_x_n**2 + shear_z_n**2) ** 0.5
    contact_area = width_m * depth_m
    friction_capacity = friction_coefficient * weight_n
    cohesion_capacity = cohesion_pa * contact_area
    sliding_capacity = friction_capacity + cohesion_capacity
    sliding_factor = None if shear_demand == 0.0 else sliding_capacity / shear_demand
    sliding_ok = True if sliding_factor is None else sliding_factor >= 1.0
    return {
        "weight_n": weight_n,
        "width_m": width_m,
        "depth_m": depth_m,
        "height_m": height_m,
        "load_height_m": load_height,
        "shear_x_n": shear_x_n,
        "shear_z_n": shear_z_n,
        "shear_demand_n": shear_demand,
        "moment_x_nm": moment_x,
        "moment_z_nm": moment_z,
        "restoring_moment_x_nm": restoring_moment_x,
        "restoring_moment_z_nm": restoring_moment_z,
        "rocking_ratio_x": rocking_ratio_x,
        "rocking_ratio_z": rocking_ratio_z,
        "rocking_interaction": rocking_interaction,
        "rocking_margin": rocking_margin,
        "rocking_onset": rocking_onset,
        "rocking_state": (
            "overturning" if rocking_interaction > 1.0
            else "incipient_rocking" if rocking_onset
            else "no_rocking"
        ),
        "rocking_safety_factor": (
            None if rocking_interaction == 0.0 else 1.0 / rocking_interaction
        ),
        "friction_capacity_n": friction_capacity,
        "cohesion_capacity_n": cohesion_capacity,
        "sliding_capacity_n": sliding_capacity,
        "sliding_safety_factor": sliding_factor,
        "sliding_ok": sliding_ok,
        "rocking_ok": rocking_ok,
        "stable": rocking_ok and sliding_ok,
        "scope": (
            "Quasi-static rigid-block threshold using a linear biaxial rocking "
            "interaction and Coulomb sliding; no inertia, impact, restitution, "
            "cyclic rocking or displacement integration."
        ),
    }


def evaluate_lateral_masonry_column(
    courses: Iterable[LateralMasonryCourse],
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
) -> dict[str, Any]:
    """Accumulate lateral forces and overturning moments through a centred course stack.

    Courses are ordered bottom-to-top. At each interface, all loads from courses
    above that interface are accumulated at their correct vertical lever arms.
    The same total shear reaches the lower footing; its overturning moment uses
    the full load height from ground. Each interface is checked independently
    with the biaxial combined-contact law.
    """
    course_list = list(courses)
    if len(course_list) < 2:
        raise ValueError("lateral masonry column requires at least two courses")
    if friction_coefficient < 0.0 or cohesion_pa < 0.0 or compressive_strength_pa <= 0.0:
        raise ValueError("lateral masonry column material parameters are invalid")

    for index, course in enumerate(course_list):
        values = (
            course.height_m, course.width_m, course.depth_m, course.weight_n,
            course.lateral_force_x_n, course.lateral_force_z_n,
            course.applied_moment_x_nm, course.applied_moment_z_nm,
            course.vertical_load_n, course.vertical_eccentricity_x_m,
            course.vertical_eccentricity_z_m,
        )
        if not all(value == value and abs(value) != float("inf") for value in values):
            raise ValueError(f"course {index} contains non-finite loads or geometry")
        if min(course.height_m, course.width_m, course.depth_m, course.weight_n) <= 0.0:
            raise ValueError(f"course {index} geometry and weight must be positive")
        if course.vertical_load_n < 0.0:
            raise ValueError(f"course {index} vertical load must be non-negative")
        load_height = (
            course.height_m * 0.5
            if course.load_height_m is None else course.load_height_m
        )
        if not 0.0 <= load_height <= course.height_m:
            raise ValueError(f"course {index} lateral load height must lie within the course")

    joint_results = []
    for lower_index in range(len(course_list) - 2, -1, -1):
        above = course_list[lower_index + 1:]
        normal_force = 0.0
        shear_x = 0.0
        shear_z = 0.0
        moment_x = 0.0
        moment_z = 0.0
        height_above_joint = 0.0
        for course in above:
            load_height = (
                course.height_m * 0.5
                if course.load_height_m is None else course.load_height_m
            )
            lever_arm = height_above_joint + load_height
            normal_force += course.weight_n + course.vertical_load_n
            shear_x += course.lateral_force_x_n
            shear_z += course.lateral_force_z_n
            moment_x += (
                course.applied_moment_x_nm
                - course.lateral_force_z_n * lever_arm
                - course.vertical_load_n * course.vertical_eccentricity_z_m
            )
            moment_z += (
                course.applied_moment_z_nm
                + course.lateral_force_x_n * lever_arm
                + course.vertical_load_n * course.vertical_eccentricity_x_m
            )
            height_above_joint += course.height_m

        lower = course_list[lower_index]
        upper = course_list[lower_index + 1]
        width = min(lower.width_m, upper.width_m)
        depth = min(lower.depth_m, upper.depth_m)
        contact = evaluate_combined_contact(
            normal_force_n=normal_force,
            shear_x_n=shear_x,
            shear_z_n=shear_z,
            moment_x_nm=moment_x,
            moment_z_nm=moment_z,
            width_m=width,
            depth_m=depth,
            friction_coefficient=friction_coefficient,
            cohesion_pa=cohesion_pa,
            compressive_strength_pa=compressive_strength_pa,
        )
        joint_results.append({
            "lower_course_index": lower_index,
            "upper_course_index": lower_index + 1,
            "normal_force_n": normal_force,
            "shear_x_n": shear_x,
            "shear_z_n": shear_z,
            "moment_x_nm": moment_x,
            "moment_z_nm": moment_z,
            "joint_width_m": width,
            "joint_depth_m": depth,
            "contact": contact,
            "stable": bool(contact["stable"]),
        })

    total_normal = 0.0
    total_shear_x = 0.0
    total_shear_z = 0.0
    base_moment_x = 0.0
    base_moment_z = 0.0
    height_above_ground = 0.0
    for course in course_list:
        load_height = (
            course.height_m * 0.5
            if course.load_height_m is None else course.load_height_m
        )
        absolute_load_height = height_above_ground + load_height
        total_normal += course.weight_n + course.vertical_load_n
        total_shear_x += course.lateral_force_x_n
        total_shear_z += course.lateral_force_z_n
        base_moment_x += (
            course.applied_moment_x_nm
            - course.lateral_force_z_n * absolute_load_height
            - course.vertical_load_n * course.vertical_eccentricity_z_m
        )
        base_moment_z += (
            course.applied_moment_z_nm
            + course.lateral_force_x_n * absolute_load_height
            + course.vertical_load_n * course.vertical_eccentricity_x_m
        )
        height_above_ground += course.height_m

    footing = evaluate_combined_contact(
        normal_force_n=total_normal,
        shear_x_n=total_shear_x,
        shear_z_n=total_shear_z,
        moment_x_nm=base_moment_x,
        moment_z_nm=base_moment_z,
        width_m=course_list[0].width_m,
        depth_m=course_list[0].depth_m,
        friction_coefficient=friction_coefficient,
        cohesion_pa=cohesion_pa,
        compressive_strength_pa=compressive_strength_pa,
    )
    return {
        "course_count": len(course_list),
        "joint_count": len(joint_results),
        "joint_results": joint_results,
        "total_vertical_reaction_n": total_normal,
        "total_lateral_force_x_n": total_shear_x,
        "total_lateral_force_z_n": total_shear_z,
        "base_overturning_moment_x_nm": base_moment_x,
        "base_overturning_moment_z_nm": base_moment_z,
        "footing_contact": footing,
        "all_horizontal_forces_conserved": (
            all(
                abs(
                    item["shear_x_n"] - sum(
                        course.lateral_force_x_n
                        for course in course_list[item["upper_course_index"]:]
                    )
                ) < 1e-8
                and abs(
                    item["shear_z_n"] - sum(
                        course.lateral_force_z_n
                        for course in course_list[item["upper_course_index"]:]
                    )
                ) < 1e-8
                for item in joint_results
            )
            and abs(total_shear_x - sum(c.lateral_force_x_n for c in course_list)) < 1e-8
            and abs(total_shear_z - sum(c.lateral_force_z_n for c in course_list)) < 1e-8
        ),
        "stable_joint_count": sum(bool(item["stable"]) for item in joint_results),
        "failed_joint_count": sum(not bool(item["stable"]) for item in joint_results),
        "stable": (
            all(bool(item["stable"]) for item in joint_results)
            and bool(footing["stable"])
        ),
        "scope": (
            "Centred vertical course stack with horizontal loads and rigid "
            "biaxial interfaces; no lateral side contacts, block rotation, "
            "rocking dynamics or nonlinear partial-contact redistribution."
        ),
    }


def simulate_rigid_block_rocking(
    mass_kg: float,
    width_m: float,
    height_m: float,
    outward_force_n: float = 0.0,
    load_height_m: float | None = None,
    applied_moment_nm: float = 0.0,
    initial_angle_rad: float = 0.0,
    initial_angular_velocity_rad_s: float = 0.0,
    damping_nms: float = 0.0,
    gravity: float = 9.80665,
    time_step_s: float = 0.001,
    duration_s: float = 1.0,
) -> dict[str, Any]:
    """Integrate one rigid block rocking about a fixed toe using symplectic Euler.

    Positive angle is the outward rocking direction about the selected toe.
    The far edge lifts as the block rotates; gravity provides a restoring
    moment until the centre of mass passes over the pivot. The block is stopped
    at first ground re-contact using a perfectly inelastic landing (zero
    restitution). This prototype does not switch pivots, calculate block-block
    impacts, or simulate repeated rocking cycles.
    """
    finite_values = (
        mass_kg, width_m, height_m, outward_force_n, applied_moment_nm,
        initial_angle_rad, initial_angular_velocity_rad_s, damping_nms,
        gravity, time_step_s, duration_s,
    )
    if not all(math.isfinite(value) for value in finite_values):
        raise ValueError("rocking inputs must be finite")
    if min(mass_kg, width_m, height_m, gravity, time_step_s) <= 0.0:
        raise ValueError("rocking mass, geometry, gravity and time step must be positive")
    if duration_s < 0.0 or damping_nms < 0.0:
        raise ValueError("rocking duration and damping must be non-negative")
    if time_step_s > 0.02:
        raise ValueError("time step must be <= 0.02 seconds")
    step_count = math.ceil(duration_s / time_step_s) if duration_s else 0
    if step_count > 250_000:
        raise ValueError("rocking simulation exceeds 250000 integration steps")

    load_height = height_m * 0.5 if load_height_m is None else load_height_m
    if not math.isfinite(load_height) or not 0.0 <= load_height <= height_m:
        raise ValueError("load height must lie within the block")

    half_width = width_m * 0.5
    half_height = height_m * 0.5
    critical_angle = math.atan2(half_width, half_height)
    if initial_angle_rad < 0.0:
        raise ValueError("initial rocking angle must be non-negative")

    inertia_about_toe = mass_kg * (width_m**2 + height_m**2) / 3.0
    restoring_moment_at_rest = mass_kg * gravity * half_width
    radius_to_centre = math.hypot(half_width, half_height)
    potential_at_rest = mass_kg * gravity * half_height
    energy_barrier = mass_kg * gravity * (radius_to_centre - half_height)

    angle = initial_angle_rad
    angular_velocity = initial_angular_velocity_rad_s
    maximum_angle = angle
    elapsed = 0.0
    external_work = 0.0
    damping_energy = 0.0
    impact_energy_loss = 0.0
    steps = 0
    state = "rocking"

    if angle >= critical_angle:
        angle = critical_angle
        state = "overturning"
    elif angle == 0.0 and angular_velocity <= 0.0:
        initial_torque = (
            outward_force_n * load_height
            + applied_moment_nm
            - restoring_moment_at_rest
        )
        if initial_torque <= 0.0:
            angular_velocity = 0.0
            state = "resting"

    while steps < step_count and state not in ("resting", "returned_to_base", "overturning"):
        dt = min(time_step_s, duration_s - elapsed)
        if dt <= 0.0:
            break

        external_torque = (
            outward_force_n * (
                half_width * math.sin(angle) + load_height * math.cos(angle)
            )
            + applied_moment_nm
        )
        gravity_torque = -mass_kg * gravity * (
            half_width * math.cos(angle) - half_height * math.sin(angle)
        )
        damping_torque = -damping_nms * angular_velocity
        total_torque = external_torque + gravity_torque + damping_torque
        angular_acceleration = total_torque / inertia_about_toe

        previous_velocity = angular_velocity
        angular_velocity += angular_acceleration * dt
        average_velocity = 0.5 * (previous_velocity + angular_velocity)
        external_work += external_torque * average_velocity * dt
        damping_energy += damping_nms * average_velocity**2 * dt
        next_angle = angle + angular_velocity * dt

        elapsed += dt
        steps += 1

        if next_angle >= critical_angle:
            angle = critical_angle
            maximum_angle = max(maximum_angle, angle)
            state = "overturning"
            break

        if next_angle <= 0.0 and angular_velocity < 0.0:
            impact_energy_loss += 0.5 * inertia_about_toe * angular_velocity**2
            angle = 0.0
            angular_velocity = 0.0
            state = "returned_to_base"
            break

        angle = max(0.0, next_angle)
        maximum_angle = max(maximum_angle, angle)

    if state == "rocking" and elapsed >= duration_s:
        state = "rocking"

    kinetic_energy = 0.5 * inertia_about_toe * angular_velocity**2
    potential_energy = mass_kg * gravity * (
        half_width * math.sin(angle) + half_height * math.cos(angle)
    )
    initial_potential_energy = mass_kg * gravity * (
        half_width * math.sin(initial_angle_rad)
        + half_height * math.cos(initial_angle_rad)
    )
    initial_energy = (
        0.5 * inertia_about_toe * initial_angular_velocity_rad_s**2
        + initial_potential_energy
    )
    final_energy = kinetic_energy + potential_energy
    energy_balance_residual = (
        final_energy - initial_energy
        - external_work + damping_energy + impact_energy_loss
    )
    energy_above_flat = initial_energy - potential_at_rest

    return {
        "state": state,
        "mass_kg": mass_kg,
        "width_m": width_m,
        "height_m": height_m,
        "load_height_m": load_height,
        "critical_angle_rad": critical_angle,
        "final_angle_rad": angle,
        "maximum_angle_rad": maximum_angle,
        "final_angular_velocity_rad_s": angular_velocity,
        "inertia_about_toe_kg_m2": inertia_about_toe,
        "restoring_moment_at_rest_nm": restoring_moment_at_rest,
        "energy_barrier_j": energy_barrier,
        "initial_energy_above_flat_j": energy_above_flat,
        "final_kinetic_energy_j": kinetic_energy,
        "final_gravitational_potential_j": potential_energy,
        "external_work_j": external_work,
        "damping_energy_j": damping_energy,
        "impact_energy_loss_j": impact_energy_loss,
        "energy_balance_residual_j": energy_balance_residual,
        "elapsed_time_s": elapsed,
        "integration_steps": steps,
        "time_step_s": time_step_s,
        "integrator": "symplectic_euler",
        "landing_model": "perfectly_inelastic_fixed_toe",
        "stable": state in ("resting", "returned_to_base"),
        "scope": (
            "Single rigid block about one fixed toe; symplectic Euler, gravity, "
            "constant outward load and viscous rotational damping. First landing "
            "is perfectly inelastic. No pivot switching, restitution, block-block "
            "impact, or repeated rocking cycles."
        ),
    }


def simulate_rigid_block_pivot_switching(
    mass_kg: float,
    width_m: float,
    height_m: float,
    horizontal_force_n: float = 0.0,
    load_height_m: float | None = None,
    applied_moment_nm: float = 0.0,
    initial_angle_rad: float = 0.0,
    initial_angular_velocity_rad_s: float = 0.0,
    initial_pivot_side: int = 1,
    impact_restitution: float | None = None,
    damping_nms: float = 0.0,
    angular_velocity_tolerance_rad_s: float = 0.005,
    gravity: float = 9.80665,
    time_step_s: float = 0.001,
    duration_s: float = 5.0,
) -> dict[str, Any]:
    """Integrate alternating fixed-toe rocking with a geometry-based impact map.

    The impact restitution is the ideal rigid-rectangle Housner angular-velocity
    ratio e = 1 - 1.5*sin(alpha)^2, where tan(alpha) = half-width/half-height.
    A caller may supply an override in [0, 1]. The model linearly interpolates
    the first ground-contact time, switches pivot sides, and applies e to the
    incoming angular velocity. It remains a 2D, single-block, rigid-body model.
    """
    values = (
        mass_kg, width_m, height_m, horizontal_force_n, applied_moment_nm,
        initial_angle_rad, initial_angular_velocity_rad_s, damping_nms,
        angular_velocity_tolerance_rad_s, gravity, time_step_s, duration_s,
    )
    if not all(math.isfinite(value) for value in values):
        raise ValueError("pivot-switching inputs must be finite")
    if min(mass_kg, width_m, height_m, gravity, time_step_s) <= 0.0:
        raise ValueError("pivot-switching mass, geometry, gravity and time step must be positive")
    if duration_s < 0.0 or damping_nms < 0.0 or angular_velocity_tolerance_rad_s < 0.0:
        raise ValueError("duration, damping and velocity tolerance must be non-negative")
    if time_step_s > 0.02:
        raise ValueError("time step must be <= 0.02 seconds")
    step_count = math.ceil(duration_s / time_step_s) if duration_s else 0
    if step_count > 250_000:
        raise ValueError("pivot-switching simulation exceeds 250000 integration steps")
    if initial_pivot_side not in (-1, 1):
        raise ValueError("initial pivot side must be -1 or 1")
    if initial_angle_rad < 0.0:
        raise ValueError("initial angle must be non-negative")
    if initial_angular_velocity_rad_s < 0.0 and initial_angle_rad == 0.0:
        raise ValueError("negative initial angular velocity requires a positive initial angle")

    load_height = height_m * 0.5 if load_height_m is None else load_height_m
    if not math.isfinite(load_height) or not 0.0 <= load_height <= height_m:
        raise ValueError("load height must lie within the block")
    if impact_restitution is not None:
        if not math.isfinite(impact_restitution) or not 0.0 <= impact_restitution <= 1.0:
            raise ValueError("impact restitution must lie between zero and one")

    half_width = width_m * 0.5
    half_height = height_m * 0.5
    critical_angle = math.atan2(half_width, half_height)
    sin_alpha_squared = half_width**2 / (half_width**2 + half_height**2)
    raw_restitution = 1.0 - 1.5 * sin_alpha_squared
    geometry_restitution = max(0.0, min(1.0, raw_restitution))
    restitution = geometry_restitution if impact_restitution is None else impact_restitution
    inertia_about_toe = mass_kg * (width_m**2 + height_m**2) / 3.0
    restoring_moment = mass_kg * gravity * half_width
    radius_to_centre = math.hypot(half_width, half_height)
    energy_barrier = mass_kg * gravity * (radius_to_centre - half_height)
    potential_at_rest = mass_kg * gravity * half_height

    angle = initial_angle_rad
    angular_velocity = initial_angular_velocity_rad_s
    pivot_side = initial_pivot_side
    maximum_angle = angle
    elapsed = 0.0
    external_work = 0.0
    damping_energy = 0.0
    impact_energy_loss = 0.0
    impact_count = 0
    steps = 0
    state = "rocking"

    if angle >= critical_angle:
        angle = critical_angle
        state = "overturning"
    elif angle == 0.0 and angular_velocity <= 0.0:
        initial_torque = (
            pivot_side * (horizontal_force_n * load_height + applied_moment_nm)
            - restoring_moment
        )
        if initial_torque <= 0.0:
            angular_velocity = 0.0
            state = "resting"

    while steps < step_count and state not in ("resting", "settled", "overturning"):
        dt = min(time_step_s, duration_s - elapsed)
        if dt <= 0.0:
            break
        external_torque = pivot_side * (
            horizontal_force_n * (
                half_width * math.sin(angle) + load_height * math.cos(angle)
            )
            + applied_moment_nm
        )
        gravity_torque = -mass_kg * gravity * (
            half_width * math.cos(angle) - half_height * math.sin(angle)
        )
        damping_torque = -damping_nms * angular_velocity
        angular_acceleration = (
            external_torque + gravity_torque + damping_torque
        ) / inertia_about_toe

        previous_velocity = angular_velocity
        next_velocity = angular_velocity + angular_acceleration * dt
        next_angle = angle + next_velocity * dt

        if next_angle >= critical_angle and next_velocity > 0.0:
            hit_time = max(0.0, min(dt, (critical_angle - angle) / next_velocity))
            hit_velocity = previous_velocity + angular_acceleration * hit_time
            average_velocity = 0.5 * (previous_velocity + hit_velocity)
            external_work += external_torque * average_velocity * hit_time
            damping_energy += damping_nms * average_velocity**2 * hit_time
            elapsed += hit_time
            steps += 1
            angle = critical_angle
            angular_velocity = hit_velocity
            maximum_angle = max(maximum_angle, angle)
            state = "overturning"
            break

        if next_angle <= 0.0 and next_velocity < 0.0:
            denominator = angle - next_angle
            hit_time = dt if denominator <= 0.0 else max(
                0.0, min(dt, angle / denominator * dt)
            )
            hit_velocity = previous_velocity + angular_acceleration * hit_time
            average_velocity = 0.5 * (previous_velocity + hit_velocity)
            external_work += external_torque * average_velocity * hit_time
            damping_energy += damping_nms * average_velocity**2 * hit_time
            elapsed += hit_time
            steps += 1
            angle = 0.0

            energy_before = 0.5 * inertia_about_toe * hit_velocity**2
            velocity_after = restitution * abs(hit_velocity)
            energy_after = 0.5 * inertia_about_toe * velocity_after**2
            impact_energy_loss += max(0.0, energy_before - energy_after)
            impact_count += 1
            pivot_side *= -1
            angular_velocity = velocity_after

            if velocity_after <= angular_velocity_tolerance_rad_s:
                impact_energy_loss += energy_after
                angular_velocity = 0.0
                state = "settled"
                break
            continue

        average_velocity = 0.5 * (previous_velocity + next_velocity)
        external_work += external_torque * average_velocity * dt
        damping_energy += damping_nms * average_velocity**2 * dt
        angle = max(0.0, next_angle)
        angular_velocity = next_velocity
        elapsed += dt
        steps += 1
        maximum_angle = max(maximum_angle, angle)

    kinetic_energy = 0.5 * inertia_about_toe * angular_velocity**2
    potential_energy = mass_kg * gravity * (
        half_width * math.sin(angle) + half_height * math.cos(angle)
    )
    initial_potential = mass_kg * gravity * (
        half_width * math.sin(initial_angle_rad) + half_height * math.cos(initial_angle_rad)
    )
    initial_energy = (
        0.5 * inertia_about_toe * initial_angular_velocity_rad_s**2
        + initial_potential
    )
    energy_residual = (
        kinetic_energy + potential_energy - initial_energy
        - external_work + damping_energy + impact_energy_loss
    )

    return {
        "state": state,
        "mass_kg": mass_kg,
        "width_m": width_m,
        "height_m": height_m,
        "load_height_m": load_height,
        "critical_angle_rad": critical_angle,
        "impact_restitution": restitution,
        "raw_geometry_restitution": raw_restitution,
        "initial_pivot_side": initial_pivot_side,
        "final_pivot_side": pivot_side,
        "final_angle_rad": angle,
        "maximum_angle_rad": maximum_angle,
        "final_angular_velocity_rad_s": angular_velocity,
        "inertia_about_toe_kg_m2": inertia_about_toe,
        "restoring_moment_at_rest_nm": restoring_moment,
        "energy_barrier_j": energy_barrier,
        "initial_energy_above_flat_j": initial_energy - potential_at_rest,
        "final_kinetic_energy_j": kinetic_energy,
        "final_gravitational_potential_j": potential_energy,
        "external_work_j": external_work,
        "damping_energy_j": damping_energy,
        "impact_energy_loss_j": impact_energy_loss,
        "energy_balance_residual_j": energy_residual,
        "impact_count": impact_count,
        "pivot_switch_count": impact_count,
        "elapsed_time_s": elapsed,
        "integration_steps": steps,
        "time_step_s": time_step_s,
        "integrator": "symplectic_euler_with_contact_interpolation",
        "impact_model": "rectangular_block_housner_angular_velocity_ratio",
        "landing_model": "alternating_toe_with_restitution",
        "stable": state in ("resting", "settled"),
        "scope": (
            "Single rigid rectangular block in 2D with alternating ground pivots; "
            "geometry-based impact map and first-contact interpolation. No sliding, "
            "deformation, block-block collision or three-dimensional rocking."
        ),
    }


def evaluate_structure(
    blocks: Iterable[Block], gravity: float = 9.80665
) -> dict[str, dict[str, Any]]:
    """Evaluate vertical load paths, multi-contact reactions, and bearing pressure.

    Blocks occupy integer-metre rectangular footprints. A support must meet the
    upper block's bottom face and cover its entire footprint. The solver:
      1. accumulates block self-weight and incoming vertical forces/moments;
      2. computes a linear pressure plane over the rectangular bearing face;
      3. rejects a block if any bearing edge would need tensile pressure;
      4. integrates pressure over each one-square-metre contact cell and passes
         the cell's force and local resultant position to its supporting block.

    The support reactions conserve vertical force and both horizontal first
    moments to floating-point precision. Lateral forces, shear, bending and
    dynamic collapse are outside this model.
    """
    block_list = list(blocks)
    if gravity <= 0:
        raise ValueError("gravity must be positive")

    by_id: dict[str, Block] = {}
    support_index: dict[tuple[int, int, int], str] = {}
    occupied: dict[tuple[int, int, int], str] = {}
    loads: dict[str, float] = {}
    moment_x: dict[str, float] = {}
    moment_z: dict[str, float] = {}
    for block in block_list:
        if block.block_id in by_id:
            raise ValueError(f"block_id values must be unique: {block.block_id}")
        by_id[block.block_id] = block
        x0, y0, z0 = block.cell
        width, height, depth = block.dimensions_cells
        centre_x = x0 + width / 2.0
        centre_z = z0 + depth / 2.0
        weight = block.mass_kg * gravity
        loads[block.block_id] = weight
        moment_x[block.block_id] = weight * centre_x
        moment_z[block.block_id] = weight * centre_z

        # Reject intersecting solid volumes, not just duplicate base cells.
        for y in range(y0, y0 + height):
            for x in range(x0, x0 + width):
                for z in range(z0, z0 + depth):
                    volume_key = (x, y, z)
                    if volume_key in occupied:
                        raise ValueError(
                            f"overlapping block volumes: {occupied[volume_key]} "
                            f"and {block.block_id} at {volume_key}"
                        )
                    occupied[volume_key] = block.block_id

        top_y = y0 + height
        for x in range(x0, x0 + width):
            for z in range(z0, z0 + depth):
                face_key = (top_y, x, z)
                if face_key in support_index:
                    raise ValueError(
                        "overlapping block top faces: "
                        f"{support_index[face_key]} and {block.block_id}"
                    )
                support_index[face_key] = block.block_id

    contacts: dict[str, list[tuple[str, int, int]]] = {}
    footprint_cells: dict[str, int] = {}
    for block in block_list:
        block_id = block.block_id
        x0, y0, z0 = block.cell
        width, _, depth = block.dimensions_cells
        footprint_cells[block_id] = width * depth
        found: list[tuple[str, int, int]] = []
        if y0 > 0:
            for x in range(x0, x0 + width):
                for z in range(z0, z0 + depth):
                    support_id = support_index.get((y0, x, z))
                    if support_id is not None:
                        found.append((support_id, x, z))
        contacts[block_id] = found

    bearing: dict[str, dict[str, Any]] = {}
    # Process high blocks first so their reactions are present before a support
    # block's own bearing interface is evaluated.
    for block in sorted(block_list, key=lambda item: item.cell[1], reverse=True):
        block_id = block.block_id
        x0, y0, z0 = block.cell
        width_cells, _, depth_cells = block.dimensions_cells
        width = float(width_cells)
        depth = float(depth_cells)
        centre_x = x0 + width / 2.0
        centre_z = z0 + depth / 2.0
        force = loads[block_id]
        resultant_x = moment_x[block_id] / force
        resultant_z = moment_z[block_id] / force
        contact_list = contacts[block_id]
        footprint = footprint_cells[block_id]
        full_contact = y0 == 0 or len(contact_list) == footprint

        pressure = _bearing_pressure(
            force, resultant_x, resultant_z, centre_x, centre_z, width, depth
        )
        bearing_ok = full_contact and bool(pressure["middle_third_ok"])
        bearing[block_id] = {
            **pressure,
            "bearing_ok": bearing_ok,
            "full_contact": full_contact,
        }

        # A compression-only block that loses contact cannot pass a valid
        # reaction into the supports beneath it. It is classified as failed.
        if y0 <= 0 or not bearing_ok:
            continue

        gx = float(pressure["pressure_gradient_x_pa_per_m"])
        gz = float(pressure["pressure_gradient_z_pa_per_m"])
        mean_pressure = float(pressure["mean_pressure_pa"])
        for support_id, x, z in contact_list:
            dx = (x + 0.5) - centre_x
            dz = (z + 0.5) - centre_z
            cell_pressure = mean_pressure + gx * dx + gz * dz
            if cell_pressure < -1e-8:
                # Defensive guard; the corner check above should already reject it.
                bearing[block_id]["bearing_ok"] = False
                break
            reaction = max(0.0, cell_pressure)  # one m² contact cell
            if reaction <= 0.0:
                continue
            # Integrate the linear pressure within this unit square. The small
            # centroid shift preserves first moments even for a one-cell-wide pier.
            reaction_x = x + 0.5 + gx / (12.0 * cell_pressure)
            reaction_z = z + 0.5 + gz / (12.0 * cell_pressure)
            loads[support_id] += reaction
            moment_x[support_id] += reaction * reaction_x
            moment_z[support_id] += reaction * reaction_z

    # Classify from the ground upwards after all forces and moments are known.
    stable: dict[str, bool] = {}
    results: dict[str, dict[str, Any]] = {}
    for block in sorted(block_list, key=lambda item: item.cell[1]):
        block_id = block.block_id
        x0, y0, z0 = block.cell
        width_cells, _, depth_cells = block.dimensions_cells
        footprint = footprint_cells[block_id]
        found = contacts[block_id]
        support_ids = sorted({item[0] for item in found})
        covered = len(found)
        full_contact = y0 == 0 or covered == footprint
        supports_stable = all(stable.get(support_id, False) for support_id in support_ids)
        supported = full_contact and supports_stable

        applied_load = loads[block_id]
        resultant_x = moment_x[block_id] / applied_load
        resultant_z = moment_z[block_id] / applied_load
        bearing_data = bearing[block_id]
        contact_area = float(footprint if y0 == 0 else covered)
        effective_area = min(by_id[block_id].bearing_area_m2, contact_area)
        capacity = (
            by_id[block_id].compressive_strength_pa
            * effective_area
            * by_id[block_id].joint_efficiency
        )
        bearing_ok = bool(bearing_data["bearing_ok"])
        is_stable = supported and bearing_ok and applied_load <= capacity
        stable[block_id] = is_stable
        results[block_id] = {
            "supported": supported,
            "support_count": len(support_ids),
            "support_ids": support_ids,
            "contact_area_m2": contact_area,
            "footprint_area_m2": float(footprint),
            "applied_load_n": applied_load,
            "applied_resultant_x_m": resultant_x,
            "applied_resultant_z_m": resultant_z,
            "capacity_n": capacity,
            **bearing_data,
            "stable": is_stable,
        }

    return results


def evaluate_block_impact(
    mass_a_kg: float,
    mass_b_kg: float,
    velocity_a_m_s: tuple[float, float],
    velocity_b_m_s: tuple[float, float],
    contact_normal: tuple[float, float],
    restitution: float = 0.0,
) -> dict[str, Any]:
    """Resolve a frictionless 2D impact with a scalar normal impulse.

    The contact normal points from A toward B. Tangential velocity is unchanged.
    Rotation, friction, finite contact duration and deformation are excluded.
    """
    if not all(math.isfinite(v) for v in (mass_a_kg, mass_b_kg, restitution)):
        raise ValueError("impact masses and restitution must be finite")
    if mass_a_kg <= 0.0 or mass_b_kg <= 0.0:
        raise ValueError("impact masses must be positive")
    if not 0.0 <= restitution <= 1.0:
        raise ValueError("restitution must be between zero and one")
    vectors = (velocity_a_m_s, velocity_b_m_s, contact_normal)
    if any(len(v) != 2 for v in vectors):
        raise ValueError("impact vectors must contain two components")
    if not all(math.isfinite(float(x)) for v in vectors for x in v):
        raise ValueError("impact vector components must be finite")
    normal_length = math.hypot(float(contact_normal[0]), float(contact_normal[1]))
    if normal_length <= 1e-12:
        raise ValueError("contact normal must be non-zero")
    nx, ny = float(contact_normal[0]) / normal_length, float(contact_normal[1]) / normal_length
    ax, ay = map(float, velocity_a_m_s)
    bx, by = map(float, velocity_b_m_s)
    relative_normal_speed = (bx - ax) * nx + (by - ay) * ny
    momentum_before = (mass_a_kg * ax + mass_b_kg * bx, mass_a_kg * ay + mass_b_kg * by)
    energy_before = 0.5 * mass_a_kg * (ax * ax + ay * ay) + 0.5 * mass_b_kg * (bx * bx + by * by)
    impulse = 0.0
    state = "separating"
    if relative_normal_speed < 0.0:
        impulse = -(1.0 + restitution) * relative_normal_speed / (1.0 / mass_a_kg + 1.0 / mass_b_kg)
        ax -= impulse * nx / mass_a_kg
        ay -= impulse * ny / mass_a_kg
        bx += impulse * nx / mass_b_kg
        by += impulse * ny / mass_b_kg
        state = "impact"
    momentum_after = (mass_a_kg * ax + mass_b_kg * bx, mass_a_kg * ay + mass_b_kg * by)
    energy_after = 0.5 * mass_a_kg * (ax * ax + ay * ay) + 0.5 * mass_b_kg * (bx * bx + by * by)
    return {
        "state": state,
        "normal_impulse_n_s": impulse,
        "relative_normal_speed_before_m_s": relative_normal_speed,
        "velocity_a_after_m_s": [ax, ay],
        "velocity_b_after_m_s": [bx, by],
        "momentum_before_kg_m_s": list(momentum_before),
        "momentum_after_kg_m_s": list(momentum_after),
        "momentum_residual_kg_m_s": math.hypot(
            momentum_after[0] - momentum_before[0], momentum_after[1] - momentum_before[1]
        ),
        "kinetic_energy_before_j": energy_before,
        "kinetic_energy_after_j": energy_after,
        "kinetic_energy_loss_j": max(0.0, energy_before - energy_after),
        "restitution": restitution,
        "scope": "Frictionless 2D normal impulse for two translating blocks; no rotation, friction or deformation.",
    }


def simulate_bonded_masonry_stack_rocking(
    courses: Iterable[LateralMasonryCourse],
    initial_angle_rad: float = 0.0,
    initial_angular_velocity_rad_s: float = 0.0,
    initial_pivot_side: int = 1,
    impact_restitution: float | None = None,
    damping_nms: float = 0.0,
    angular_velocity_tolerance_rad_s: float = 0.005,
    friction_coefficient: float = 0.60,
    cohesion_pa: float = 0.0,
    compressive_strength_pa: float = 20_000_000.0,
    gravity: float = 9.80665,
    time_step_s: float = 0.001,
    duration_s: float = 5.0,
) -> dict[str, Any]:
    """Rock a centred, rigidly bonded stack; check each static joint separately.

    Courses act as one rigid body during motion. Relative joint rotation,
    opening/sliding dynamics and 3D motion are outside this reference model.
    Only in-plane x loads and z-axis applied couples are supported.
    """
    course_list = list(courses)
    if len(course_list) < 2:
        raise ValueError("bonded masonry stack requires at least two courses")
    scalars = (initial_angle_rad, initial_angular_velocity_rad_s, damping_nms,
               angular_velocity_tolerance_rad_s, friction_coefficient,
               cohesion_pa, compressive_strength_pa, gravity, time_step_s, duration_s)
    if not all(math.isfinite(v) for v in scalars):
        raise ValueError("bonded masonry rocking inputs must be finite")
    if min(compressive_strength_pa, gravity, time_step_s) <= 0.0:
        raise ValueError("compressive strength, gravity and time step must be positive")
    if damping_nms < 0.0 or angular_velocity_tolerance_rad_s < 0.0 or duration_s < 0.0:
        raise ValueError("damping, velocity tolerance and duration must be non-negative")
    if friction_coefficient < 0.0 or cohesion_pa < 0.0:
        raise ValueError("interface friction and cohesion must be non-negative")
    if time_step_s > 0.02:
        raise ValueError("time step must be <= 0.02 seconds")
    step_count = math.ceil(duration_s / time_step_s) if duration_s else 0
    if step_count > 250_000:
        raise ValueError("bonded masonry simulation exceeds 250000 integration steps")
    if initial_pivot_side not in (-1, 1):
        raise ValueError("initial pivot side must be -1 or 1")
    if initial_angle_rad < 0.0:
        raise ValueError("initial angle must be non-negative")
    if initial_angular_velocity_rad_s < 0.0 and initial_angle_rad == 0.0:
        raise ValueError("negative initial angular velocity requires a positive initial angle")
    if impact_restitution is not None and (
        not math.isfinite(impact_restitution) or not 0.0 <= impact_restitution <= 1.0
    ):
        raise ValueError("impact restitution must lie between zero and one")

    base_width, base_depth = course_list[0].width_m, course_list[0].depth_m
    total_height = total_mass = weighted_height = 0.0
    data = []
    for index, course in enumerate(course_list):
        values = (course.height_m, course.width_m, course.depth_m, course.weight_n,
                  course.lateral_force_x_n, course.lateral_force_z_n,
                  course.applied_moment_x_nm, course.applied_moment_z_nm,
                  course.vertical_load_n, course.vertical_eccentricity_x_m,
                  course.vertical_eccentricity_z_m)
        if not all(math.isfinite(v) for v in values):
            raise ValueError(f"course {index} contains non-finite values")
        if min(course.height_m, course.width_m, course.depth_m, course.weight_n) <= 0.0:
            raise ValueError(f"course {index} geometry and weight must be positive")
        if any(abs(v) > 1e-12 for v in (
            course.lateral_force_z_n, course.applied_moment_x_nm,
            course.vertical_load_n, course.vertical_eccentricity_x_m,
            course.vertical_eccentricity_z_m
        )):
            raise ValueError("out-of-plane and superimposed vertical loads are unsupported")
        local_h = course.height_m * 0.5 if course.load_height_m is None else course.load_height_m
        if not math.isfinite(local_h) or not 0.0 <= local_h <= course.height_m:
            raise ValueError(f"course {index} lateral load height must lie within the course")
        mass = course.weight_n / gravity
        centre_y = total_height + course.height_m * 0.5
        data.append({"course": course, "mass_kg": mass, "centre_height_m": centre_y,
                     "absolute_load_height_m": total_height + local_h})
        total_mass += mass
        weighted_height += mass * centre_y
        total_height += course.height_m

    centre_height = weighted_height / total_mass
    half_width = base_width * 0.5
    critical_angle = math.atan2(half_width, centre_height)
    inertia = sum(
        item["mass_kg"] * (
            (item["course"].width_m**2 + item["course"].height_m**2) / 12.0
            + half_width**2 + item["centre_height_m"]**2
        ) for item in data
    )
    restoring_moment = total_mass * gravity * half_width
    barrier = total_mass * gravity * (math.hypot(half_width, centre_height) - centre_height)
    raw_restitution = 1.0 - 2.0 * total_mass * half_width**2 / inertia
    restitution = max(0.0, min(1.0, raw_restitution)) if impact_restitution is None else impact_restitution

    joints = []
    max_force_residual = max_moment_residual = 0.0
    for lower_index in range(len(data) - 1):
        above = data[lower_index + 1:]
        normal = shear = moment = height_above = 0.0
        for item in above:
            course = item["course"]
            local_h = course.height_m * 0.5 if course.load_height_m is None else course.load_height_m
            normal += course.weight_n
            shear += course.lateral_force_x_n
            moment += course.applied_moment_z_nm + course.lateral_force_x_n * (height_above + local_h)
            height_above += course.height_m
        lower, upper = data[lower_index]["course"], data[lower_index + 1]["course"]
        contact = evaluate_combined_contact(
            normal, shear, 0.0, 0.0, moment,
            min(lower.width_m, upper.width_m), min(lower.depth_m, upper.depth_m),
            friction_coefficient, cohesion_pa, compressive_strength_pa
        )
        direct_normal = sum(x["course"].weight_n for x in above)
        direct_shear = sum(x["course"].lateral_force_x_n for x in above)
        direct_moment = 0.0
        direct_height = 0.0
        for item in above:
            course = item["course"]
            local_h = course.height_m * 0.5 if course.load_height_m is None else course.load_height_m
            direct_moment += course.applied_moment_z_nm + course.lateral_force_x_n * (direct_height + local_h)
            direct_height += course.height_m
        force_error = math.hypot(normal - direct_normal, shear - direct_shear)
        moment_error = abs(moment - direct_moment)
        max_force_residual = max(max_force_residual, force_error)
        max_moment_residual = max(max_moment_residual, moment_error)
        joints.append({
            "lower_course_index": lower_index, "upper_course_index": lower_index + 1,
            "normal_force_n": normal, "shear_x_n": shear, "moment_z_nm": moment,
            "contact": contact, "force_balance_residual_n": force_error,
            "moment_balance_residual_nm": moment_error, "stable": bool(contact["stable"])
        })

    total_shear = sum(x["course"].lateral_force_x_n for x in data)
    base_moment = sum(
        x["course"].applied_moment_z_nm + x["course"].lateral_force_x_n * x["absolute_load_height_m"]
        for x in data
    )
    footing = evaluate_combined_contact(
        sum(x["course"].weight_n for x in data), total_shear, 0.0, 0.0,
        base_moment, base_width, base_depth, friction_coefficient,
        cohesion_pa, compressive_strength_pa
    )
    all_joints_stable = all(x["stable"] for x in joints)
    equilibrium_ok = max_force_residual < 1e-8 and max_moment_residual < 1e-8

    def torque_at(angle: float, side: int) -> float:
        moment = sum(
            x["course"].lateral_force_x_n * (
                half_width * math.sin(angle) + x["absolute_load_height_m"] * math.cos(angle)
            ) + x["course"].applied_moment_z_nm
            for x in data
        )
        return side * moment

    angle, omega, side = initial_angle_rad, initial_angular_velocity_rad_s, initial_pivot_side
    max_angle = angle
    elapsed = external_work = damping_energy = impact_loss = 0.0
    impacts = steps = 0
    state = "rocking"
    if angle >= critical_angle:
        angle, state = critical_angle, "overturning"
    elif angle == 0.0 and omega <= 0.0 and torque_at(0.0, side) - restoring_moment <= 0.0:
        omega, state = 0.0, "resting"

    while steps < step_count and state not in ("resting", "settled", "overturning"):
        dt = min(time_step_s, duration_s - elapsed)
        if dt <= 0.0:
            break
        torque = torque_at(angle, side)
        gravity_torque = -total_mass * gravity * (
            half_width * math.cos(angle) - centre_height * math.sin(angle)
        )
        acceleration = (torque + gravity_torque - damping_nms * omega) / inertia
        old_omega = omega
        next_omega = omega + acceleration * dt
        next_angle = angle + next_omega * dt
        if next_angle >= critical_angle and next_omega > 0.0:
            hit_time = max(0.0, min(dt, (critical_angle - angle) / next_omega))
            hit_omega = old_omega + acceleration * hit_time
            avg = 0.5 * (old_omega + hit_omega)
            external_work += torque * avg * hit_time
            damping_energy += damping_nms * avg**2 * hit_time
            elapsed += hit_time
            steps += 1
            angle, omega, max_angle, state = critical_angle, hit_omega, max(max_angle, critical_angle), "overturning"
            break
        if next_angle <= 0.0 and next_omega < 0.0:
            denom = angle - next_angle
            hit_time = dt if denom <= 0.0 else max(0.0, min(dt, angle / denom * dt))
            hit_omega = old_omega + acceleration * hit_time
            avg = 0.5 * (old_omega + hit_omega)
            external_work += torque * avg * hit_time
            damping_energy += damping_nms * avg**2 * hit_time
            elapsed += hit_time
            steps += 1
            angle = 0.0
            e_before = 0.5 * inertia * hit_omega**2
            new_omega = restitution * abs(hit_omega)
            e_after = 0.5 * inertia * new_omega**2
            impact_loss += max(0.0, e_before - e_after)
            impacts += 1
            side *= -1
            omega = new_omega
            if new_omega <= angular_velocity_tolerance_rad_s:
                impact_loss += e_after
                omega, state = 0.0, "settled"
                break
            continue
        avg = 0.5 * (old_omega + next_omega)
        external_work += torque * avg * dt
        damping_energy += damping_nms * avg**2 * dt
        angle, omega = max(0.0, next_angle), next_omega
        elapsed += dt
        steps += 1
        max_angle = max(max_angle, angle)

    kinetic = 0.5 * inertia * omega**2
    potential = total_mass * gravity * (half_width * math.sin(angle) + centre_height * math.cos(angle))
    initial_potential = total_mass * gravity * (
        half_width * math.sin(initial_angle_rad) + centre_height * math.cos(initial_angle_rad)
    )
    initial_energy = 0.5 * inertia * initial_angular_velocity_rad_s**2 + initial_potential
    energy_residual = kinetic + potential - initial_energy - external_work + damping_energy + impact_loss
    return {
        "state": state, "course_count": len(data), "total_mass_kg": total_mass,
        "total_height_m": total_height, "centre_of_mass_height_m": centre_height,
        "base_width_m": base_width, "critical_angle_rad": critical_angle,
        "inertia_about_toe_kg_m2": inertia, "restoring_moment_at_rest_nm": restoring_moment,
        "energy_barrier_j": barrier, "impact_restitution": restitution,
        "raw_angular_momentum_restitution": raw_restitution,
        "initial_pivot_side": initial_pivot_side, "final_pivot_side": side,
        "final_angle_rad": angle, "maximum_angle_rad": max_angle,
        "final_angular_velocity_rad_s": omega, "impact_count": impacts,
        "pivot_switch_count": impacts, "integration_steps": steps, "elapsed_time_s": elapsed,
        "final_kinetic_energy_j": kinetic, "final_gravitational_potential_j": potential,
        "external_work_j": external_work, "damping_energy_j": damping_energy,
        "impact_energy_loss_j": impact_loss, "energy_balance_residual_j": energy_residual,
        "joint_results": joints, "footing_contact": footing,
        "all_interfaces_stable": all_joints_stable, "interface_equilibrium_ok": equilibrium_ok,
        "maximum_interface_force_residual_n": max_force_residual,
        "maximum_interface_moment_residual_nm": max_moment_residual,
        "total_lateral_force_x_n": total_shear, "base_overturning_moment_z_nm": base_moment,
        "structurally_valid_as_masonry_stack": all_joints_stable and bool(footing["stable"]),
        "stable": state in ("resting", "settled") and all_joints_stable and bool(footing["stable"]),
        "integrator": "symplectic_euler_with_contact_interpolation",
        "impact_model": "composite_stack_angular_momentum_about_alternate_toe",
        "scope": "Centred courses move as one rigid bonded body. Joint checks use initial static load resultants; relative course rotation, dynamic joint opening/sliding and 3D rocking are not resolved."
    }
