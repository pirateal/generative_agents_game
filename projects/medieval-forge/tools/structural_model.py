"""Deterministic first-pass masonry model used by CPU-only validation.

This model intentionally handles vertical, single-column load paths only.
It is a reference implementation for the game prototype, not engineering software.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Iterable


@dataclass(frozen=True)
class Block:
    block_id: str
    cell: tuple[int, int, int]
    mass_kg: float = 2200.0
    compressive_strength_pa: float = 30.0e6
    bearing_area_m2: float = 0.92
    joint_efficiency: float = 0.22

    def __post_init__(self) -> None:
        if not self.block_id:
            raise ValueError("block_id must not be empty")
        if len(self.cell) != 3:
            raise ValueError("cell must be an (x, y, z) tuple")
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


def evaluate_structure(
    blocks: Iterable[Block], gravity: float = 9.80665
) -> dict[str, dict[str, float | bool]]:
    """Return support, applied load, capacity, and stability for each block.

    Each block passes its own weight and all loads above it to one block in
    the same x/z cell directly below. A block at y=0 bears on the ground.
    """

    block_list = list(blocks)
    if gravity <= 0:
        raise ValueError("gravity must be positive")

    by_cell: dict[tuple[int, int, int], Block] = {}
    loads: dict[str, float] = {}
    for block in block_list:
        if block.cell in by_cell:
            raise ValueError(f"duplicate occupied cell: {block.cell}")
        by_cell[block.cell] = block
        loads[block.block_id] = block.mass_kg * gravity

    if len(loads) != len(block_list):
        raise ValueError("block_id values must be unique")

    # Accumulate gravity loads from the top of each column down to its base.
    for block in sorted(block_list, key=lambda item: item.cell[1], reverse=True):
        x, y, z = block.cell
        support = by_cell.get((x, y - 1, z))
        if support is not None:
            loads[support.block_id] += loads[block.block_id]

    # Evaluate support and compressive capacity from the ground upwards.
    stable: dict[str, bool] = {}
    results: dict[str, dict[str, float | bool]] = {}
    for block in sorted(block_list, key=lambda item: item.cell[1]):
        x, y, z = block.cell
        support = by_cell.get((x, y - 1, z))
        supported = y == 0 or (
            support is not None and stable.get(support.block_id, False)
        )

        capacity = (
            block.compressive_strength_pa
            * block.bearing_area_m2
            * block.joint_efficiency
        )
        applied_load = loads[block.block_id]
        is_stable = supported and applied_load <= capacity
        stable[block.block_id] = is_stable
        results[block.block_id] = {
            "supported": supported,
            "applied_load_n": applied_load,
            "capacity_n": capacity,
            "stable": is_stable,
        }

    return results
