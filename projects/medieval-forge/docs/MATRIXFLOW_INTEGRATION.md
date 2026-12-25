# MatrixFlow Integration Research

## Role separation

Medieval Forge should not try to replace a general-purpose 3D physics engine with a matrix library. The intended division is:

- **Godot + Jolt:** rendering, scene graph, player movement, collision response, moving machines, projectiles, and falling debris.
- **Medieval Forge structural model:** rules for support, compression, contact, fracture, and the transition from stable construction to dynamic debris.
- **MatrixFlow:** a possible controller and compute substrate for organising large, multi-dimensional world state and accelerating repeatable structural and settlement updates.

The structural solver remains the authority for whether masonry is stable. MatrixFlow must reproduce its reference results before it is allowed to change gameplay decisions.

## Candidate lattice state

Partition the world into construction chunks. Each chunk can hold aligned arrays for:

| Field | Meaning | Initial representation |
|---|---|---|
| Occupancy | Empty or occupied cell | Bit mask / integer |
| Element ID | Stable block identifier | Integer |
| Material ID | Sandstone, limestone, granite, timber, brick | Small integer |
| Mass | Block mass | FP32 |
| Bearing area | Effective contact area | FP32 |
| Compressive capacity | Material and joint capacity | FP32 |
| Contact mask | Neighbouring supported faces | Bit mask |
| Damage | Sound, cracked, loose, failed | Small integer |
| Moisture / temperature | Weather state | FP32 |

For a cell grid, the first contact candidates are the six axis-aligned neighbours. Later versions can add rotated faces, wedge-shaped voussoirs, and explicit contact polygons.

## Proposed computation pipeline

1. **World authoring:** construction tools write block IDs, material properties, and transforms into the chunk state.
2. **Dirty-region detection:** mark the edited block and its connected neighbours; avoid recalculating distant stable areas.
3. **Contact extraction:** build or update the local support/contact graph.
4. **Structural update:** propagate mass and force, evaluate contact conditions, and identify failed components.
5. **Boundary exchange:** reconcile contacts and loads across adjacent chunks.
6. **Failure handoff:** send only failed pieces or debris clusters to Jolt.
7. **Verification:** compare MatrixFlow outputs against the CPU reference solver on deterministic test assemblies.

## Precision policy

Do not quantise physical stress or load values to FP4 merely to increase apparent density. Numerical error can change a stable/unstable decision, which can cause a whole structure to collapse incorrectly.

Recommended order:

- Keep physical masses, forces, contact areas, and capacities in FP32 or FP64 as needed.
- Use compact integers and bitsets for IDs, material classes, occupancy, adjacency, and state flags.
- Evaluate FP4/FP8 only for fields where bounded quantisation error has been measured and cannot alter a physical decision.
- Require exact agreement for discrete support/failure outcomes on the validation suite, or define and document a conservative tolerance policy.

## CPU-first milestones

### MF-1: packed chunk state
Create a CPU implementation that converts placed blocks into aligned chunk arrays. Verify round-trip identity of every block and material property.

### MF-2: contact graph
Use MatrixFlow to generate local neighbour/contact relationships. Compare every edge against a simple Python reference.

### MF-3: vertical load propagation
Run the existing single-column model using the packed representation. Require exact equality of block IDs, load paths, and stable/failed flags.

### MF-4: multi-contact solver
Introduce load distribution across multiple bearing contacts. Compare force conservation and reactions against hand-computed reference cases.

### MF-5: large-world update scheduling
Benchmark dirty-chunk updates against whole-world recomputation. Report operation count, memory traffic, peak memory, and wall-clock performance.

### MF-6: optional CUDA path
Only after CPU correctness is stable, add an optional GPU kernel and compare its outputs against the CPU and MatrixFlow implementations.

## Required benchmark report

Every acceleration claim must include:

- number of blocks and contacts;
- number of changed blocks per update;
- peak memory and bytes moved;
- CPU baseline and MatrixFlow CPU time;
- optional CUDA time;
- exact correctness status;
- maximum numeric error;
- stable/failed classification mismatches (must be zero unless a deliberate conservative policy is approved).

The objective is not just a high operations-per-second figure. It is a reproducible structural update that scales to large castles and settlement-sized construction while preserving physical decisions.
