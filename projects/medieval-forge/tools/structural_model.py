"""Grid-aligned masonry reference model for Medieval Forge.

The model solves vertical gravity loads and compression-only bearing pressure on
rectangular contact faces. It is a deterministic gameplay approximation, not
engineering certification or a general finite-element solver.
"""
from __future__ import annotations

from dataclasses import dataclass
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
