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
