"""Deterministic grid-aligned masonry reference model.

The solver supports vertical gravity loads distributed across multiple directly
contacting supports. It is a bounded gameplay/research model, not engineering
certification and not a replacement for a finite-element or masonry specialist.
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
    # Integer metre-grid dimensions (width, height, depth).
    dimensions_cells: tuple[int, int, int] = (1, 1, 1)

    def __post_init__(self) -> None:
        if not self.block_id:
            raise ValueError("block_id must not be empty")
        if len(self.cell) != 3 or any(type(value) is not int for value in self.cell):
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
            or any(type(value) is not int or value <= 0
                   for value in self.dimensions_cells)
        ):
            raise ValueError("dimensions_cells must contain three positive integers")


def evaluate_structure(
    blocks: Iterable[Block], gravity: float = 9.80665
) -> dict[str, dict[str, Any]]:
    """Evaluate vertical gravity loads across grid-aligned multi-block contacts.

    Each block footprint is an integer number of one-metre x/z cells. A support
    is a block whose top face is exactly at the upper block's bottom elevation
    and occupies one or more of the same x/z footprint cells. The upper block's
    load is split between supports in proportion to their shared cell count.

    A non-ground block must have its entire footprint supported, and every
    supporting block must itself be stable. The model omits lateral loads,
    eccentricity, friction, shear, bending, and arch/vault thrust.
    """
    block_list = list(blocks)
    if gravity <= 0:
        raise ValueError("gravity must be positive")

    by_id: dict[str, Block] = {}
    support_index: dict[tuple[int, int, int], str] = {}
    loads: dict[str, float] = {}

    for block in block_list:
        if block.block_id in by_id:
            raise ValueError(f"block_id values must be unique: {block.block_id}")
        by_id[block.block_id] = block
        loads[block.block_id] = block.mass_kg * gravity

        x0, y0, z0 = block.cell
        width, height, depth = block.dimensions_cells
        top_y = y0 + height
        for x in range(x0, x0 + width):
            for z in range(z0, z0 + depth):
                key = (top_y, x, z)
                if key in support_index:
                    other = support_index[key]
                    raise ValueError(
                        "overlapping block footprints at support plane: "
                        f"{other} and {block.block_id} at {key}"
                    )
                support_index[key] = block.block_id

    # Build support contact maps and area coverage once. The spatial hash avoids
    # all-pairs block comparisons for large, sparsely occupied construction grids.
    contacts: dict[str, dict[str, int]] = {}
    contact_cells: dict[str, int] = {}
    footprint_cells: dict[str, int] = {}

    for block in block_list:
        block_id = block.block_id
        x0, y0, z0 = block.cell
        width, _, depth = block.dimensions_cells
        footprint = width * depth
        found: dict[str, int] = {}
        if y0 > 0:
            for x in range(x0, x0 + width):
                for z in range(z0, z0 + depth):
                    support_id = support_index.get((y0, x, z))
                    if support_id is not None:
                        found[support_id] = found.get(support_id, 0) + 1
        contacts[block_id] = found
        contact_cells[block_id] = sum(found.values()) if y0 > 0 else footprint
        footprint_cells[block_id] = footprint

    # Accumulate load from upper blocks to their supports, top-down.
    for block in sorted(block_list, key=lambda item: item.cell[1], reverse=True):
        block_id = block.block_id
        found = contacts[block_id]
        total_contacts = sum(found.values())
        if total_contacts == 0:
            continue
        for support_id, shared_cells in found.items():
            share = loads[block_id] * (shared_cells / total_contacts)
            loads[support_id] += share

    # Evaluate stability bottom-up so every support classification is available.
    stable: dict[str, bool] = {}
    results: dict[str, dict[str, Any]] = {}
    for block in sorted(block_list, key=lambda item: item.cell[1]):
        block_id = block.block_id
        y0 = block.cell[1]
        footprint = footprint_cells[block_id]
        covered = contact_cells[block_id]
        found = contacts[block_id]

        fully_supported = y0 == 0 or covered == footprint
        supports_stable = all(stable.get(support_id, False) for support_id in found)
        supported = fully_supported and supports_stable

        contact_area = float(covered)
        effective_bearing_area = min(block.bearing_area_m2, contact_area)
        capacity = (
            block.compressive_strength_pa
            * effective_bearing_area
            * block.joint_efficiency
        )
        applied_load = loads[block_id]
        is_stable = supported and applied_load <= capacity
        stable[block_id] = is_stable
        results[block_id] = {
            "supported": supported,
            "support_count": len(found),
            "support_ids": sorted(found),
            "contact_area_m2": contact_area,
            "footprint_area_m2": float(footprint),
            "applied_load_n": applied_load,
            "capacity_n": capacity,
            "stable": is_stable,
        }

    return results
