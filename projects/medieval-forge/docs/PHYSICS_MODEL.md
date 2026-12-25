# Structural Physics Model

## Why the game needs two physics layers

A rigid-body engine handles object motion, collisions, projectiles, and falling debris.
It is not, by itself, a complete model of masonry architecture.

Medieval Forge separates:
1. **Rigid-body physics:** player movement, collision, moving machinery, projectiles, and falling debris.
2. **Structural analysis:** support paths, load sharing, bearing capacity, and failure.
3. **World/building state:** stable blocks, materials, damage, and construction history.

Stable construction is represented as static geometry plus structural data. When the
structural model identifies a failure, failed pieces can be handed to Jolt as debris.

## Current grid-aligned multi-contact model

The CPU reference model and Godot solver use integer one-metre grid dimensions. A block
stores an integer grid origin, integer width/height/depth, mass, compressive strength,
bearing area, and a simplified joint-efficiency factor.

A support is a block whose top face is at the upper block's bottom elevation and occupies
one or more of the same horizontal grid cells. Each contact cell represents one square
metre of nominal contact area.

For each upper block, the solver counts how many footprint cells are supported by each
lower block. It splits the upper block's accumulated vertical load among supporting
blocks in proportion to their shared contact-cell count. The transferred load is
conserved:

\[
\sum_j R_j = L_{\mathrm{upper}}
\]

A block must have complete footprint coverage and all supports must themselves be stable.
Its simplified compression check is:

\[
C_i = f_{c,i} \min(A_{b,i}, A_{c,i}) \eta_i
\]

where \(f_c\) is compressive strength, \(A_b\) configured bearing area, \(A_c\) counted
contact area, and \(\eta\) a joint-efficiency factor.

The grid and contact areas are discretised. This is deterministic and testable, but it
assumes uniform vertical pressure over the available contact cells.

## Explicit limitations

This is a vertical gravity-load model, not a finite-element solver or certified
structural analysis. It does not yet model:
- eccentricity and whether the resultant remains inside a support polygon;
- lateral wind, siege, or earthquake loads;
- shear, bending, tensile cracking, or frictional sliding;
- overturning and progressive collapse dynamics;
- arch thrust lines, voussoir rotation, vaults, or domes;
- foundation settlement, soil bearing, scour, or groundwater;
- non-grid-aligned faces and irregular rubble masonry;
- time-dependent creep, freeze-thaw, mortar deterioration, or weathering.

Partial footprint coverage is marked unsupported and unstable. Load is still recorded at
available supports so reactions remain traceable, but this is a static bookkeeping rule,
not a simulation of the transient impact after a real collapse.

## Planned structural milestones

### 1. Multi-contact load sharing
The first grid-aligned form is implemented. Next refine reactions using centre of mass,
eccentricity, pressure distribution, and contact polygons instead of simple area ratios.

### 2. Eccentricity and rocking
Track the resultant force on each bearing interface. If it leaves the supported contact
region, reduce the effective bearing area and test rocking or tipping. For rectangular
compression-only joints, compare against middle-third reference cases.

### 3. Friction and mortar
Separate normal compression, friction coefficient, cohesion, and mortar tensile
resistance. Do not use one generic strength value for all failure modes.

### 4. Arches and vaults
Represent wedge-shaped voussoirs and contact normals. Test whether a compression thrust
path remains inside the masonry ring. Track abutment thrust and buttress reaction.

### 5. Timber and scaffolding
Use beam/truss elements for timber members, with axial, bending, and buckling checks.
Scaffolding is temporary structure with its own supports and load limits.

### 6. Damage and collapse
Translate a failed region into connected debris clusters where practical. Keep the
structural solver deterministic and let Jolt handle resulting rigid-body motion.

## Validation requirements

- CPU-only Python reference tests.
- Godot-side GDScript tests on identical multi-support cases.
- Force conservation and support-classification checks.
- Sensitivity tests for material strength, bearing area, and joint quality.
- Deterministic results for identical input assemblies.
- Performance tests with hundreds, then thousands of construction pieces.
