# Medieval Forge

**A physically grounded medieval sandbox focused on building, inhabiting, and defending real structures.**

This is a new, isolated Godot project under `projects/medieval-forge/`. It does not replace or modify the existing Generative Agents code. The long-term goal is a 3D medieval world where construction, materials, structural mechanics, weather, machinery, and inhabitants interact.

## Current prototype

The playable slice now opens in a larger procedural medieval landscape. It includes a walled castle with a gatehouse, corner towers, keep, courtyard buildings, trees, distant hills, procedural grass shading, daylight, atmospheric distance fog, and a first-person construction yard.

- First-person movement and a 1920×1080 target viewport with 4× MSAA and higher-resolution directional shadows.
- Place individual masonry blocks on a one-metre construction grid.
- Run a deterministic structural check after placement.
- Convert unsupported masonry into rigid-body debris when the structural solver detects loss of support.
- Press **F** to throw a heavy rigid-body test stone and observe gravity and collision response.
- Three autonomous settlers demonstrate local AI tasks: a mason builds structurally checked blocks, a forester gathers and delivers stone, and a watchman patrols the courtyard.
- Settlers earn role experience and level up; building experience reduces the mason's work interval.
- Validate the procedural castle/world, settlement agents, structural mechanics and game launch in GitHub Actions.

This is a playable construction prototype, not a finished game. The structural solver distributes vertical loads across multiple grid-aligned supports and checks compression-only eccentric bearing. The arch subsystem builds 20+ voussoirs in four selectable centreline families (parabolic, pointed, circular segmental, semicircular round), displays the calculated thrust line, and checks simplified abutment sliding, overturning, and rigid-footing bearing contact. The footing reference distinguishes full compression, partial compression, and loss of contact, and includes a provisional settlement proxy. A separate planar-joint primitive tests compression-only pressure, Coulomb friction, and cohesion. A second biaxial combined-load contact primitive checks two-axis shear and overturning moments, while explicitly refusing unresolved partial-contact cases. A multi-course planar stack reference accumulates vertical, lateral and moment resultants through two to four courses and tests each interface. A two-block lateral reference tracks shear and overturning from the upper interface to the lower footing. A quasi-static rigid-block threshold model detects sliding and biaxial rocking onset. A fixed-toe dynamic prototype integrates a rocking episode with angular inertia, gravity, damping and first inelastic landing; an alternating-pivot prototype switches toes with geometry-based restitution and repeated impacts. A frictionless 2D two-block impact reference resolves normal impulses, conserves momentum and measures restitution-based energy loss. A bonded two-to-four-course rocking reference uses each course's mass moment, a composite angular-momentum impact map and separate per-joint static compression/friction checks. The courses are locked into one rigid body during motion; joint separation, sliding and re-impact are not yet dynamically resolved. These analytical references are not yet the live Jolt collision or masonry-collapse pipeline. A multi-course lateral solver follows level-specific shear and overturning through each joint and the footing. These reference solvers are not yet connected to live wall/arch collapse or Jolt collision response. The settlement AI is an initial deterministic state/task system with XP-based skill progression, not a trained neural policy or LLM. Guards currently patrol; threat detection and combat are future work. It does **not** yet simulate detailed wedge-face contact, mortar friction, block rotation, hinge formation, pier bending, deformable soil, or real-world engineering certification.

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
- **1 / 2 / 3 / 4 / 5**: select a 1 m stone, 2 m lintel, 3 m long stone, 2 m tall pier, or 4×4 foundation pad
- **R**: rotate the selected block footprint by 90 degrees
- **T**: cycle sandstone, limestone, granite, and brick
- **A**: toggle arch construction mode
- **P**: cycle parabolic, pointed, segmental, and semicircular round arch profiles
- **= / -**: increase / decrease arch span (6–18 m)
- **[ / ]**: decrease / increase arch rise (except fixed-rise semicircular round)
- **, / .**: narrow / widen the abutment piers
- **Left mouse**: place a block, or an arch while arch mode is active
- **Right mouse**: remove a placed block or arch; removing support can trigger structural collapse
- **F**: throw a heavy rigid-body test stone
- **Settlement AI HUD**: watch Mason, Forester and Watchman task/skill status
- **B**: enter construction staging; left-click to add blue ghost blocks to the plan
- **C**: validate and commit the entire staged layout as one action
- **X**: cancel the staged construction plan
- **H**: repair the most recently failed block after its support is restored
- **Z / Y**: undo / redo the last construction or removal action (50-step history)
- **F5 / F9**: save / load the settlement blueprint (version 4 includes the repair queue and staged plan; versions 1–3 remain supported)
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
    settlement/          autonomous settler roles and local task AI
    world_builder.gd     procedural terrain, castle and landscape
  tests/                 CPU-only reference-model tests
  tools/                 engine-independent structural model
  project.godot
```

## MatrixFlow research track

MatrixFlow may later act as a deterministic compute/controller layer for large construction grids and structural updates. The first implementation remains an ordinary CPU reference solver. See [MatrixFlow integration notes](docs/MATRIXFLOW_INTEGRATION.md) for the proposed data layout, chunking strategy, and accuracy rules. Jolt remains responsible for rigid-body motion and collision response.

## CPU research factory

The GitHub Actions research factory contains twenty-one specialist CPU experiments, with at most five concurrent hosted CPU jobs. It saves JSON/Markdown evidence and commits aggregate reports back to this branch. It uses no Copilot or external AI coding agent: each worker runs checked-in deterministic research code. The current aggregate report is linked from [research/LATEST.md](research/LATEST.md). See [Research Factory documentation](docs/RESEARCH_FACTORY.md).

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

The current reference solver supports grid-aligned multi-support vertical load sharing and a compression-only bearing plane for eccentric vertical loading. The arch thrust-line solver uses a three-hinged crown equilibrium approximation, not a full multi-joint contact analysis. The local planar-joint primitive checks compression, friction and cohesion for one interface but does not derive compatible forces for all voussoirs. The footing model is a rigid rectangular-footing approximation with full/partial/no-contact states and provisional soil inputs. The alternating-pivot model is still a single-block 2D reference experiment, not the live masonry collapse solver. Block-to-block impact, three-dimensional rocking, global wall rotation, hinge formation, deformable soil, and settlement over time remain future work.
