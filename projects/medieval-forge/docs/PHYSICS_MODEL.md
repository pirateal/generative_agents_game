# Structural Physics Model

## Why the game needs two physics layers

A conventional real-time rigid-body engine is good at object motion, collisions, contact response, projectiles, and falling debris. It is not, by itself, a complete model of masonry architecture.

Medieval Forge separates:

1. **Rigid-body physics:** player movement, collision, moving machinery, projectiles, and debris.
2. **Structural analysis:** how a constructed assembly carries weight, whether support paths exist, and when a component should fail.

A stable wall should not require hundreds of continuously simulated rigid bodies. It is represented as construction data and static collision geometry. When a block or connected portion becomes unstable, the game removes it from the structural assembly and transfers it to the rigid-body simulation.

## Current vertical-load model

The prototype uses one-metre grid cells. A block has:

- mass in kilograms;
- compressive strength in pascals;
- effective bearing area in square metres;
- a joint-efficiency factor between zero and one;
- an integer grid position.

For a block (i), the weight is:

[
W_i = m_i g
]

The first version transfers the block's load and the loads accumulated above it to one block directly beneath it. The applied load at a foundation block is therefore the sum of the weights in its vertical column.

The effective compressive capacity is:

[
C_i = f_{c,i} A_i eta_i
]

where (f_c) is compressive strength, (A) is bearing area, and (eta) is a simplified joint/workmanship factor.

A block is stable in this first model when it has a valid support path to the ground and:

[
L_i le C_i
]

If a support fails, blocks above it lose their valid support path. Failed blocks are handed to Jolt as rigid-body debris.

## Explicit limitations

This is a **vertical column demonstrator**, not a finite-element solver and not a certified structural analysis. It does not yet model:

- load spreading through multiple contacts;
- wall bending, lateral thrust, or shear;
- eccentricity and loss of contact;
- frictional sliding or overturning;
- arch compression lines, voussoirs, or vault thrust;
- tensile cracking in mortar;
- foundations, soil bearing, settlement, or scour;
- time-dependent creep, freeze-thaw, and weathering.

The current rules should be treated as gameplay approximations. We will add mechanics only with small reference cases and tests.

## Planned structural milestones

### 1. Contact and load distribution

Replace the one-column rule with a contact graph. Each block can rest on several neighbouring blocks. Loads are distributed according to contact area and centre-of-mass location. The solver must conserve total vertical force.

### 2. Eccentricity and rocking

Track the resultant force on each bearing interface. If the resultant leaves the supported contact region, the block loses part of its bearing area, rocks, slides, or tips. For rectangular joints, the middle-third rule is a useful first reference case for full compression contact.

### 3. Friction and mortar

Use normal force and a friction coefficient for sliding checks. Mortar and workmanship affect cohesion and tensile resistance separately from stone compressive strength. Avoid one generic "strength" value for all failure modes.

### 4. Arches and vaults

Represent wedge-shaped voussoirs and contact normals. Test whether a compressive thrust path remains inside the masonry ring. Track abutment thrust and buttress reaction. A visually closed arch should not automatically be structurally sound.

### 5. Timber and scaffolding

Use beam/truss elements for timber members, with axial, bending, and buckling checks. Scaffolding is temporary structure with its own support and load limits.

### 6. Damage and collapse

Translate a failed region into connected debris clusters where practical. Keep the structural solver deterministic and let Jolt handle the resulting rigid-body motion.

## Validation requirements

- Unit tests run on CPU-only CI.
- Reference cases for load conservation and support loss.
- Sensitivity tests for material strength, bearing area, and joint quality.
- Deterministic results for identical input assemblies.
- Performance tests with hundreds, then thousands, of construction pieces.
