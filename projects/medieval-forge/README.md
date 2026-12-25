# Medieval Forge

**A physically grounded medieval sandbox focused on building, inhabiting, and defending real structures.**

This is a new, isolated Godot project under `projects/medieval-forge/`. It does not replace or modify the existing Generative Agents code. The long-term goal is a 3D medieval world where construction, materials, structural mechanics, weather, machinery, and inhabitants interact.

## Current prototype

The first playable slice is deliberately small:

- First-person movement in a simple 3D test yard.
- Place individual sandstone blocks on a one-metre construction grid.
- Give each block physical mass and material strength.
- Run a deterministic structural pass after placement.
- Convert unsupported or overloaded blocks into rigid-body debris.
- Validate the initial vertical-load model with CPU-only Python tests in GitHub Actions.

This is a playable construction prototype, not a finished game. The structural solver distributes vertical loads across multiple grid-aligned supports and checks compression-only eccentric bearing. The arch subsystem builds a 20-voussoir parabolic arch and checks the thrust line plus simplified pier sliding and overturning. It does **not** yet simulate detailed wedge contact, mortar friction, lateral loads, pier bending, deformable foundations, or real-world engineering certification.

## Engine and physics

- **Godot 4.8 stable** is the initial project target.
- **Jolt** is the 3D rigid-body physics backend. Godot 4.8 makes Jolt the default for new 3D projects.
- Custom structural mechanics sit above the rigid-body engine. Stable masonry remains static; when the structural solver identifies a failure, the affected block is handed to rigid-body physics as debris.
- The engine physics handles contacts, collisions, falling debris, the player, and later projectiles. The structural solver handles load paths and failure decisions.

Official engine references:
- [Godot 4.8 release](https://godotengine.org/releases/4.8/)
- [Godot Jolt physics documentation](https://docs.godotengine.org/en/stable/tutorials/physics/using_jolt_physics.html)

## Run on Windows

1. Install [Godot 4.8 stable](https://godotengine.org/download/windows/).
2. Clone the prototype branch:

   ```bat
   git clone --single-branch --branch medieval-forge-prototype https://github.com/pirateal/generative_agents_game.git
   ```

3. Open `projects\\medieval-forge\\project.godot` in the Godot Project Manager.
4. A tested Windows/Linux build is also published under a successful `Medieval Forge validation` run's **Artifacts**.
5. Double-click `RUN_MEDIEVAL_FORGE.bat` to open the editor, then press F6/F5. Use `RUN_MEDIEVAL_FORGE.bat play` to launch the game directly.

If Godot is not on your PATH, set the `GODOT_EXE` environment variable to the full path of `Godot_v4.8-stable_win64.exe`.

Controls:
- **WASD**: move
- **Mouse**: look around
- **Space**: jump
- **1 / 2 / 3 / 4**: select a 1 m stone, 2 m lintel, 3 m long stone, or 2 m tall pier\n- **R**: rotate the selected block footprint by 90 degrees\n- **Left mouse**: place a block when the structural preview is green
- **Right mouse**: remove a placed block
- **F5 / F9**: save / load the settlement blueprint (including arches and pier settings)
- **Escape**: release the mouse; click the window to capture it again

## Repository layout

```
projects/medieval-forge/
  docs/                  design and physics notes
  scenes/                Godot scenes
  scripts/
    building/            block placement and masonry objects
    player/              first-person controller
    structural/          runtime structural solver
  tests/                 CPU-only reference-model tests
  tools/                 engine-independent structural model
  project.godot
```

## MatrixFlow research track

MatrixFlow may later act as a deterministic compute/controller layer for large construction grids and structural updates. The first implementation remains an ordinary CPU reference solver. See [MatrixFlow integration notes](docs/MATRIXFLOW_INTEGRATION.md) for the proposed data layout, chunking strategy, and accuracy rules. Jolt remains responsible for rigid-body motion and collision response.

## CPU research factory

The GitHub Actions research factory fans out eight independent CPU workers, saves JSON/Markdown outputs as Actions artifacts, and commits an aggregate report back to this branch. It uses no Copilot. See [Research Factory documentation](docs/RESEARCH_FACTORY.md) and the latest report in research/LATEST.md after the first run completes.

## Development sequence

1. **Playable construction yard:** movement, block placement, structural checks, collapse.
2. **Better masonry mechanics:** contact areas, eccentricity, friction, mortar, multi-block load sharing.
3. **Architectural elements:** foundations, timber frames, lintels, arches, vaults, buttresses, scaffolding.
4. **Construction logistics:** quarries, carts, cranes, treadwheels, labour, material handling.
5. **World simulation:** terrain, water, weathering, seasons, fire, and erosion.
6. **Living settlement:** NPC routines, work roles, needs, memory, reputation, and local economy.
7. **Siege engineering:** projectiles, rams, siege towers, gates, wall damage, and repair.
8. **Multiplayer:** only after deterministic construction and structural simulation are reliable.

## Engineering principles

- Separate structural analysis from visual rendering and rigid-body simulation.
- Prefer deterministic, repeatable structural decisions.
- Keep expensive per-block rigid bodies out of stable walls.
- Use material data and explicit units; do not use arbitrary "strength points" where physical quantities are practical.
- Make every important physical rule testable without a GPU.
- Treat structural behaviour as a gameplay approximation until validated against reference cases.

## Current limitations

The initial solver assumes a block can transfer its vertical load to one directly aligned block beneath it. It does not distribute loads across adjacent blocks. This limitation is intentional and documented so the prototype can be tested before introducing more complex contact mechanics.
