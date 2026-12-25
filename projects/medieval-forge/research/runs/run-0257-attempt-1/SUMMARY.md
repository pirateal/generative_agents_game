# Medieval Forge Research Factory

- GitHub Actions run: 51758246469
- Run number: 257
- Source commit: 2d377d95e047057553d7aaff00a101d13fc2da8e
- Report generated: 2026-12-25T08:53:13.757981+00:00
- Workers completed: **15**

## Parallel worker results

### Adjacent-column shared lintel redistribution sweep

- Worker ID: adjacent_column_lintel_sweep
- Scope: Four-cell shared lintel over two unequal-height-matched piers, with different support widths and an eccentric top load. The existing grid-aligned linear compression-only pressure solver transfers reactions into the supports.
- Interpretation: Measures load redistribution and horizontal first-moment conservation for unequal support widths and off-centre gravity loading. The support tops are level; the model remains a static vertical-load solver and does not include lintel bending, shear, deflection, or lateral loads.
- Cases: 36; all supports present: True; force conserved: **True**; first moments conserved: **True**; left support reaction share: 0.183–0.817; stable cases: 36

### Comparative arch profile sweep

- Worker ID: arch_profile_sweep
- Scope: Four centreline families under gravity self-weight and symmetric/off-centre vertical point loads. Supports are ideal pins; this worker does not model voussoir friction or soil.
- Interpretation: Compares thrust-line containment and horizontal reaction for parabolic, pointed power-curve, circular segmental and semicircular round centreline families. The pointed profile is an approximate geometric family, not a historic template; all results remain simplified equilibrium research.
- Cases: 270; vertical reactions conserved: **True**; stable profile cases: 70; unstable profile cases: 200
- parabolic: 41 / 81 stable; mean thrust 66276.23 N
- pointed: 0 / 81 stable; mean thrust 66276.23 N
- round: 0 / 27 stable; mean thrust 36706.84 N
- segmental: 29 / 81 stable; mean thrust 66276.23 N

### Arch thrust-line and abutment stability sweep

- Worker ID: arch_thrust_sweep
- Scope: Three-hinged parabolic arch equilibrium with discrete voussoir self-weight, selected point loads, and simplified rectangular pier sliding/overturning checks.
- Interpretation: Explores arch thrust-line containment and how pier width affects sliding and overturning safety factors under a rigid rectangular-pier gameplay approximation. It does not model soil failure, eccentric pier bearing, joint opening, pier bending, lateral wind, or code safety factors.
- Cases: 432; vertical reactions conserved: **True**; stable arch+piers: 89; ring failures: 343; abutment checks pass: 229; abutment checks fail: 203

### Biaxial combined-load masonry interface sweep

- Worker ID: combined_contact_sweep
- Scope: Single rectangular interface under compression, two-axis shear, biaxial overturning moment, Coulomb friction, cohesion and a local compressive pressure limit. Partial-contact cases are flagged for a later nonlinear contact solver.
- Interpretation: The sweep exercises pressure-plane biaxial resultants and vector Coulomb capacity. Cases outside the compression kern are deliberately not treated as stable because the current linear full-contact model cannot determine the nonlinear partial-contact patch.
- Cases: 10368; contact states: {'full_compression': 864, 'open': 2592, 'partial_contact_required': 6912}; sliding failures: 4482; bearing failures: 9504; stable cases: 582; max pressure: 690.00 kPa

### CPU structural reference scaling

- Worker ID: cpu_scale_benchmark
- Scope: Python reference solver on independent ground-supported blocks.
- Interpretation: Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.
- Largest reference case: 10000 blocks in 63.089 ms

### Eccentric bearing and middle-third sweep

- Worker ID: eccentricity_middle_third_sweep
- Scope: Three-metre rectangular base, vertical point loads, compression-only linear pressure.
- Interpretation: Checks the middle-third/kern boundary and the pressure plane for eccentric vertical loading. This remains a static simplified model; it does not model horizontal loads, bending deformation, cracking, or soil-structure interaction.
- Cases: 7; middle-third classifications match: **True**

### Footing eccentric bearing and contact-state sweep

- Worker ID: foundation_bearing_sweep
- Scope: Rigid rectangular footing, compression-only linear pressure plane, triangular partial-contact fallback, provisional allowable soil pressures and a linear settlement proxy.
- Interpretation: Maps the transition from full compression to partial contact and loss of static contact as eccentricity increases. Soil pressure limits and subgrade modulus are explicit provisional game inputs, not geotechnical design values for a real site.
- Cases: 630; full compression: 180; partial contact: 270; no contact: 180; bearing failures: 341

### Masonry joint contact and friction sweep

- Worker ID: joint_contact_sweep
- Scope: Single planar rectangular joint; compression-only normal contact, eccentric pressure envelope, Coulomb friction plus cohesion and a local compressive pressure limit.
- Interpretation: Maps the local joint's transition between full contact, partial compression and loss of contact, while varying Coulomb friction, cohesion, shear demand and compression strength. This is a local constitutive primitive; it is not a global arch or wall equilibrium solution and does not predict compatible block motion.
- Cases: 2160; contact states: {'full_compression': 540, 'no_static_contact': 270, 'open': 540, 'partial_compression': 810}; sliding failures: 396; compression failures: 1620; stable: 424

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

### Multi-course masonry stack equilibrium sweep

- Worker ID: masonry_stack_sweep
- Scope: Two-, three- and four-course centred planar stacks with vertical weight, eccentric top loads, lateral shear, Coulomb friction, cohesion and local compression limits.
- Interpretation: Each joint resultant is accumulated from all courses above its interface. The sweep checks exact free-body summation and local compression/friction conditions. It remains a centred planar stack, not a global wall, arch, vault or deformable multi-contact solution.
- Stacks: 1350; individual joints checked: 2700; contact states: {'full_compression': 900, 'no_static_contact': 576, 'open': 0, 'partial_compression': 1224}; stable stacks: 894; unstable stacks: 456; resultants conserved: **True**; maximum moment residual: 0.000e+00 N·m

### Material and mortar sensitivity sweep

- Worker ID: material_sensitivity
- Scope: Parameter sweep under the current vertical-column assumptions.
- Interpretation: Shows how the prototype's simplified compressive capacity changes with stone strength, bearing area, and joint efficiency. Values are test inputs, not a regional material-property database.
- Parameter combinations: 150

### Multi-contact masonry load-sharing sweep

- Worker ID: multi_contact_load_sharing
- Scope: Grid-aligned cap/lintel over multiple one-metre piers; vertical load only.
- Interpretation: Checks that a wide cap transfers its own weight across all contacted piers in proportion to discrete contact area. It does not test bending, shear, deflection, eccentricity, or real lintel capacity.
- Cases: 9; force conserved: **True**; maximum reaction error: 0.000000 N

### Two-block horizontal load transfer and overturning sweep

- Worker ID: two_block_lateral_sweep
- Scope: Centred stacked blocks with horizontal point loads on the upper block. The worker checks the upper masonry interface and lower footing independently, including friction, biaxial eccentricity and pressure-kern classification.
- Interpretation: Follows a horizontal force from the upper-block interface to the lower footing using the correct lever arm at each elevation. The model is static and centred; it does not compute block rotation, dynamic rocking, nonlinear partial-contact patches or side-by-side redistribution.
- Cases: 9720; force conservation: **True**; interface sliding failures: 2412; footing sliding failures: 513; interface bearing failures: 3648; footing bearing failures: 4842; stable systems: 4686

### Construction-world chunking experiment

- Worker ID: world_chunking
- Scope: Synthetic occupancy and dirty-cell distribution; CPU only.
- Interpretation: Estimates how many spatial chunks are touched by a small edit set. It is not a benchmark of the final Godot scene or MatrixFlow kernel.
- Dirty chunks: 118 / 128

## Missing workers

The following worker outputs were not present in this run:

- rigid_block_rocking_sweep

## Engineering interpretation

These are bounded CPU experiments against the current prototype/reference model. Geometry-only and chunking studies do not establish structural capacity. The reference solver now supports grid-aligned vertical multi-contact load sharing, eccentric compression-only bearing, rigid footing full/partial/no contact, a provisional settlement proxy, four arch centreline families, single-joint friction, multi-course stack equilibrium, a biaxial combined-load contact primitive, and two-block lateral load transfer. Detailed voussoir-face compatibility, block rotation, hinge formation, vault contact, rocking, pier bending, lateral loading, deformable soil, and material ageing remain unimplemented.

## Next implementation gates

1. Add two/three-block rocking and rotation thresholds from the contact edge.
2. Validate rigid-body rocking and hinge mechanisms against independent analytical free-body cases.
3. Connect validated joint resultants to the live arch placement and collapse runtime.
4. Extend the footing model to site-parameterized deformable soil, settlement over time, and water interaction.
5. Profile settlement updates and test MatrixFlow acceleration against CPU reference results.

> CPU research output only. It is not structural certification and must not be used to approve real buildings.
