# Voxel terrain prototype — CPU reference

## Scope

This is the first isolated terrain-data experiment for the living-world architecture. It is deliberately not connected to the current castle scene yet.

Implementation:
- 16 x 16 x 16 chunks.
- One byte per cell; material 0 is air, 1–255 are solid material identifiers.
- World-to-chunk mapping uses mathematical floor, including negative world coordinates.
- Excavation writes air and releases a chunk when it becomes empty.
- Chunk mesh generation emits only exposed cube faces and queries neighbouring chunks, so a shared chunk boundary does not produce internal faces.
- Snapshot serialization uses coordinate-sorted chunk records and validates format, dimensions and byte values.
- JSON save/load is CPU/headless friendly.

## Reference meshing, not final optimisation

The initial mesher emits six vertices per exposed unit face. This intentionally simple implementation is the correctness reference. Greedy meshing, ambient occlusion, texture/material atlases, collision surface generation and asynchronous chunk jobs are later optimisations. Optimised mesh output must match the reference exposed-surface topology.

## CPU acceptance tests

The Godot smoke test checks:
1. Single-cell placement and excavation.
2. A filled 2 x 2 x 2 cube (24 exposed faces).
3. Excavating a corner without losing cavity faces.
4. Two adjacent chunks hiding their shared face on both sides.
5. Negative world-coordinate mapping.
6. Deterministic snapshot round-trip and malformed snapshot rejection.
7. JSON file save/load.

The Python structural-model tests remain separate. This terrain test uses Godot 4.8 headless on the existing GitHub CPU runner.

## Known limitations

- Chunk size is fixed for the first reference implementation.
- All non-zero material IDs currently render with the same plain surface; material appearance is not the goal of this test.
- Meshes are rebuilt synchronously.
- No fluid simulation, caves generator, collision mesh, lighting bake or LOD is included.
- This is voxel data and mesh validation, not yet an impressive rendered valley or an integrated gameplay feature.

## First visible integration milestone

The voxel reference is now connected to the Godot world through
`scripts/world/voxel_terrain_renderer.gd`:

- A deterministic rolling landscape is generated from the voxel data, with a
  level footprint around the castle and a raised outer valley/ridge region.
- Each occupied chunk becomes a separate `MeshInstance3D` and static
  trimesh-collision body.
- Excavation and placement update the authoritative voxel store, then rebuild
  the edited chunk and any directly adjacent chunk whose boundary faces may
  have changed.
- The renderer can discard and regenerate all chunk nodes from saved voxel
  data; scene meshes are never treated as persistent world state.
- A dedicated Godot headless smoke test checks chunk nodes, mesh surfaces,
  collision shapes, excavation and placement.

This is an initial visible integration, not the final terrain system. The
reference renderer currently uses a simple per-chunk surface material and
synchronous mesh rebuilds. Next work should add per-face material assignment
(grass, soil and exposed rock), player-facing digging controls, efficient
dirty-chunk scheduling, and terrain-aware navigation. The old plane remains
as a fallback beyond the generated demo region.


## Player terrain editing controls

The first player-facing edit loop uses the centre-screen camera ray and only
accepts hits on generated voxel chunk collision bodies (not castle masonry or
the fallback ground plane):

- **Q** excavates the voxel immediately behind the hit surface.
- **E** places a soil voxel immediately outside the hit face.
- Both operations update authoritative voxel data and rebuild the affected
  chunk boundary meshes and collision.
- Existing left/right mouse construction controls remain dedicated to masonry.

The interaction is deliberately narrow: no inventory, tool durability,
terrain persistence, or agent excavation tasks are implied yet. A CPU smoke
test exercises the same player-to-renderer edit adapter without mouse input.


## Terrain-connected quarry work

The settlement director now receives the live voxel terrain renderer. Its
existing gatherer calls the same gather_stone() interface, but when terrain
is available that work is backed by a deterministic 8 x 8 quarry:

- The gatherer clears surface grass and soil voxels as overburden.
- Only excavated rock voxels (material ID 3) become stone in the settlement
  stockpile.
- Quarry progress is retained between gathering trips, so the next trip
  resumes at the previous cell instead of rescanning or duplicating resources.
- The CPU smoke test builds a tiny three-layer quarry column and verifies that
  the worker removes the grass and soil before collecting the underlying rock.
- Headless tests that configure the director without a terrain renderer retain
  the original isolated stockpile behavior.

This is a deterministic work simulation, not yet autonomous path planning or
tool-based mining animation. The existing gatherer route still takes the agent
to the quarry before it performs the work.


## Visible quarry work cycle

Gatherers now visibly carry a pickaxe, swing it while in the collecting state,
and display a stone load while returning to the settlement. The cargo display
clears after delivery. The settlement CPU smoke test checks the tool, mining
state, loaded return state, and empty state after delivery. This is a visual
work-cycle representation tied to the existing deterministic voxel mining
and stockpile accounting; individual pickaxe impacts are not yet timed to
single voxel excavations.


## Individual stone delivery by the mason

The mason now follows a material-handling cycle instead of consuming a
stockpile unit at the instant of construction:

- Walks to a dedicated stone stockpile beside the work area.
- Waits briefly, then reserves exactly one available stone.
- Displays that stone while walking to the masonry worksite.
- Calls the existing structural placement API to create one real sandstone
  block; the existing stability solver still decides whether placement is safe.
- Clears the carried stone only after successful placement. If placement is
  rejected, the reserved stone is returned to the stockpile.

The settlement AI smoke test checks the mason's loaded and unloaded visual
states. The individual block remains a normal StoneBlock with collision and
structural evaluation; this is not a decorative wall-only effect.
