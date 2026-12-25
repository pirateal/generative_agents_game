# Medieval Forge Research Factory

- GitHub Actions run: 51758430277
- Run number: 269
- Source commit: 4294d581b879afbe19801f5870b9c36edf68f197
- Report generated: 2026-12-25T10:13:59.624984+00:00
- Workers completed: **2**

## Parallel worker results

### CPU structural reference scaling

- Worker ID: cpu_scale_benchmark
- Scope: Python reference solver on independent ground-supported blocks.
- Interpretation: Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.
- Largest reference case: 10000 blocks in 50.023 ms

### Material and mortar sensitivity sweep

- Worker ID: material_sensitivity
- Scope: Parameter sweep under the current vertical-column assumptions.
- Interpretation: Shows how the prototype's simplified compressive capacity changes with stone strength, bearing area, and joint efficiency. Values are test inputs, not a regional material-property database.
- Parameter combinations: 150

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
- load_path_scaling
- masonry_contact_topology
- masonry_stack_sweep
- multi_contact_load_sharing
- rigid_block_dynamic_rocking_sweep
- rigid_block_pivot_switching_sweep
- rigid_block_rocking_sweep
- two_block_lateral_sweep
- world_chunking

## Engineering interpretation

These are bounded CPU experiments against the current prototype/reference model. Geometry-only and chunking studies do not establish structural capacity. The reference solver now supports grid-aligned vertical multi-contact load sharing, eccentric compression-only bearing, rigid footing full/partial/no contact, a provisional settlement proxy, four arch centreline families, single-joint friction, multi-course stack equilibrium, a biaxial combined-load contact primitive, two-block lateral load transfer, and Detailed voussoir-face compatibility, block-to-block collision, three-dimensional rocking, hinge formation, vault contact, pier bending, deformable soil, and material ageing remain unimplemented. Alternating-toe rocking is currently a single-block reference experiment and is not yet the live masonry collapse solver.

## Next implementation gates

1. Add two/three-block rocking and rotation thresholds from the contact edge.
2. Validate rigid-body rocking and hinge mechanisms against independent analytical free-body cases.
3. Connect validated joint resultants to the live arch placement and collapse runtime.
4. Extend the footing model to site-parameterized deformable soil, settlement over time, and water interaction.
5. Profile settlement updates and test MatrixFlow acceleration against CPU reference results.

> CPU research output only. It is not structural certification and must not be used to approve real buildings.
