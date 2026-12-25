# Medieval Forge Research Factory

- GitHub Actions run: 51776855494
- Run number: 315
- Source commit: c2e36e5a5a0a4b27e7a1e7d9c85e813e3a286077
- Report generated: 2026-12-25T11:20:37.780078+00:00
- Workers completed: **5**

## Parallel worker results

### CPU structural reference scaling

- Worker ID: cpu_scale_benchmark
- Scope: Python reference solver on independent ground-supported blocks.
- Interpretation: Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.
- Largest reference case: 10000 blocks in 54.746 ms

### Vertical load-path scaling

- Worker ID: load_path_scaling
- Scope: Current one-dimensional aligned-column reference solver.
- Interpretation: Measures vertical force accumulation and the current solver's declared column behaviour. It does not test lateral wall stability.
- Load conservation across 40 cases: **True**

### Masonry bond contact topology

- Worker ID: masonry_contact_topology
- Scope: Two-course rectangular footprint overlap study; geometry only.
- Interpretation: Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.
- running_bond: 24 contact pairs; 12 multi-support upper blocks
- stack_bond: 13 contact pairs; 0 multi-support upper blocks

### Material and mortar sensitivity sweep

- Worker ID: material_sensitivity
- Scope: Parameter sweep under the current vertical-column assumptions.
- Interpretation: Shows how the prototype's simplified compressive capacity changes with stone strength, bearing area, and joint efficiency. Values are test inputs, not a regional material-property database.
- Parameter combinations: 150

### Construction-world chunking experiment

- Worker ID: world_chunking
- Scope: Synthetic occupancy and dirty-cell distribution; CPU only.
- Interpretation: Estimates how many spatial chunks are touched by a small edit set. It is not a benchmark of the final Godot scene or MatrixFlow kernel.
- Dirty chunks: 118 / 128

## Missing workers

The following worker outputs were not present in this run:

- adjacent_column_lintel_sweep
- arch_profile_sweep
- arch_thrust_sweep
- block_impact_sweep
- bonded_stack_rocking_sweep
- combined_contact_sweep
- eccentricity_middle_third_sweep
- foundation_bearing_sweep
- joint_contact_sweep
- lateral_masonry_column_sweep
- masonry_stack_sweep
- multi_contact_load_sharing
- rigid_block_dynamic_rocking_sweep
- rigid_block_pivot_switching_sweep
- rigid_block_rocking_sweep
- two_block_lateral_sweep

## Engineering interpretation

These are bounded CPU experiments against the current prototype/reference model. Geometry-only and chunking studies do not establish structural capacity. The reference solver now supports grid-aligned vertical multi-contact load sharing, eccentric compression-only bearing, rigid footing full/partial/no contact, a provisional settlement proxy, four arch centreline families, single-joint friction, multi-course stack equilibrium, a biaxial combined-load contact primitive, two-block lateral load transfer, and Detailed voussoir-face compatibility, block-to-block collision, three-dimensional rocking, hinge formation, vault contact, pier bending, deformable soil, and material ageing remain unimplemented. Alternating-toe rocking is currently a single-block reference experiment and is not yet the live masonry collapse solver.

## Next implementation gates

1. Add two/three-block rocking and rotation thresholds from the contact edge.
2. Validate rigid-body rocking and hinge mechanisms against independent analytical free-body cases.
3. Connect validated joint resultants to the live arch placement and collapse runtime.
4. Extend the footing model to site-parameterized deformable soil, settlement over time, and water interaction.
5. Profile settlement updates and test MatrixFlow acceleration against CPU reference results.

> CPU research output only. It is not structural certification and must not be used to approve real buildings.
