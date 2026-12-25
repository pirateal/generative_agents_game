# Structural Physics Model

## Simulation layers

Medieval Forge separates:
1. **Rigid-body physics:** movement, collisions, moving machinery, projectiles, and falling debris.
2. **Structural analysis:** support paths, vertical load sharing, compression capacity, and bearing stability.
3. **World/building state:** stable blocks, material properties, damage, and construction history.

Stable construction is stored as structural data and static collision geometry. Failed
pieces can later be handed to Jolt as rigid-body debris.

## Current grid-aligned multi-contact model

Blocks occupy integer-metre rectangular footprints. Each block has a grid origin,
integer width/height/depth, mass, compressive strength, configured bearing area, and
a simplified joint-efficiency factor.

A support is a lower block whose top face meets the upper block's bottom face and
covers the corresponding horizontal grid cell. Each contact cell represents one m².

For every block, the solver accumulates:
- its own gravity load acting at its centre of mass;
- vertical reactions from blocks above;
- the first moments of those incoming vertical reactions.

For a block with load \(W\), resultant position \((x_r,z_r)\), bearing-face centre
\((x_c,z_c)\), width \(b\), and depth \(d\), define eccentricities:

\[
e_x=x_r-x_c,\qquad e_z=z_r-z_c
\]

The compression-only linear pressure plane is:

\[
p(x,z)=\frac{W}{bd}
+\frac{12We_x}{bd\,b^2}(x-x_c)
+\frac{12We_z}{bd\,d^2}(z-z_c)
\]

The minimum and maximum edge pressures are computed over the rectangular bearing
face. If the minimum pressure is negative, tension would be required to maintain
full contact, so the block fails the middle-third/kern check.

This is the rectangular kern condition for a linear pressure assumption. The
solver integrates that pressure over each one-square-metre contact cell, including
the within-cell pressure-centroid shift, then transfers each reaction and its
first moments to the corresponding supporting block. This preserves vertical
force and both horizontal first moments to floating-point precision in the
grid-aligned model.

A block also needs complete footprint support, stable supporting blocks, and
sufficient simplified compressive capacity:

\[
C_i=f_{c,i}\min(A_{b,i},A_{c,i})\eta_i
\]

where \(A_b\) is configured bearing area, \(A_c\) is contact area, and \(\eta\)
is the joint-efficiency factor.

## Arch abutment checks

The prototype arch builder calculates vertical abutment reactions and horizontal thrust.
It then applies a simple rectangular-pier check using the pier's own weight plus the
vertical arch reaction as normal force. Sliding resistance is estimated as
\(\mu N\); overturning resistance is estimated as normal force times half the
pier width. A pier must pass both checks before the arch can be placed.

This is a basic gameplay filter only. It assumes a rigid rectangular pier, a centred
vertical reaction, a user-selected friction coefficient, and a fixed horizontal thrust
application height. It does not model soil, eccentric bearing under combined actions,
joint opening, pier bending, or code safety factors.

## Important limitations

This is a deterministic gameplay approximation, not an engineering design tool or
a general finite-element/contact solver. It currently excludes:
- horizontal wind, siege, and earthquake forces;
- frictional sliding and shear transfer;
- bending deformation, deflection, and tensile cracking;
- nonlinear contact redistribution after partial separation;
- arch thrust lines, voussoir rotation, vaults, and domes;
- deformable soil, foundation settlement, scour, and groundwater;
- irregular/non-grid-aligned masonry and variable mortar joints;
- time-dependent creep, freeze-thaw, and weathering.

The pressure plane assumes a rigid rectangular bearing face and compression-only
linear pressure distribution. It does not prove real masonry safety.

## Validation gates

- CPU reference tests for load, force, and first-moment conservation.
- Godot-side tests against the same reference cases.
- Eccentric load sweeps inside and outside the kern.
- Sensitivity tests for material strength, bearing area, and joint quality.
- Deterministic results for identical assemblies.
- Performance measurements with hundreds and thousands of blocks.
