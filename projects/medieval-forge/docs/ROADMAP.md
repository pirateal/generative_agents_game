# Medieval Forge Roadmap

## Stage 0 — Construction yard
- [x] Create a separate Godot project folder and branch.
- [x] Procedural 3D world, daylight, and first-person controller.
- [x] Procedural grass-shaded field, distant hills, trees, and a walled castle with keep, towers, gatehouse and courtyard.
- [x] Raise target viewport to 1920×1080, enable 4× MSAA and 4096 directional shadows.
- [x] Add a throwable rigid-body test stone for visible gravity and collision feedback.
- [x] One-metre grid placement of sandstone blocks.
- [x] Deterministic vertical load/support solver.
- [x] Convert structurally failed blocks to physics debris.
- [x] CPU-only reference-model tests and GitHub Actions validation.
- [ ] Open the project in Godot 4.8 and confirm import/runtime behaviour.
- [x] Add a structural placement ghost preview and masonry size/rotation controls.
- [x] Add block removal and settlement blueprint save/load.
- [x] Add bounded undo/redo snapshots for block/arch placement, removal, and blueprint loading.
- [x] Add a repair queue and H-key rebuild for structurally failed blocks; persist in blueprint version 3.
- [x] Add staged ghost-block construction plans with all-at-once validation, commit, cancel, blueprint persistence and undo/redo.
- [ ] Add scheduled multi-step build orders and temporary works.

## Stage 1 — Masonry mechanics
- [x] Grid-aligned multi-contact load distribution with force-conservation tests.
- [x] Compression-only eccentric loading and rectangular middle-third/kern checks.
- [x] Biaxial combined-load interface check for two-axis shear, two overturning moments, friction and cohesion (Python/GDScript parity tests).
- [x] Static two-block lateral load transfer checks at upper interface and lower footing (Python/GDScript parity tests).
- [x] Multi-course lateral column resultants with loads applied at different levels and per-interface force checks (Python/GDScript tests).
- [x] Initial quasi-static rigid-block biaxial rocking and sliding threshold (Python/GDScript tests).
- [x] Initial fixed-toe time-domain rocking integration with angular inertia, damping, energy accounting and first inelastic landing (Python/GDScript tests).
- [x] Single-block pivot switching, geometry-based restitution and repeated impacts (Python/GDScript parity tests; 432-case CPU sweep).
- [x] Analytical frictionless two-block normal-impact impulse with momentum and energy tests (Python/GDScript parity checks; 432-case CPU sweep).
- [x] Bonded two- to four-course rigid-stack rocking reference with course mass moments, composite angular-momentum restitution and per-joint static contact checks (Python/GDScript parity checks; 108-case CPU sweep).
- [ ] Joint-resolved two-block rocking with dynamic separation, sliding, impact and contact re-establishment.
- [ ] Nonlinear contact redistribution, rotational impact and multi-block collision solving.
- [x] Initial single-joint compression-only contact, Coulomb friction, and cohesion reference primitive (Python/GDScript tests).
- [x] Centred two-, three-, and four-course planar stack resultants with joint compression/friction checks (Python/GDScript tests).
- [x] Shared-lintel load redistribution across unequal-width adjacent support columns, checked by the CPU reference sweep.
- [ ] Global side-by-side frictional contact, compatible motion, rocking, and hinge formation.
- [x] Initial selectable sandstone, limestone, granite, and brick profiles (provisional gameplay defaults).
- [ ] Sourced regional material database and timber properties.
- [x] Initial rigid rectangular footing bearing/contact model with eccentricity and provisional settlement proxy (Python/GDScript tests).
- [ ] Deformable soil, site-calibrated bearing capacity, and time-dependent settlement.
- [ ] Damage states: sound, cracked, loosened, failed.

## Stage 2 — Medieval architecture
- [x] Placeable 4×4 stone foundation pad with multi-column support and load-path tests.
- [ ] Variable-size strip footings, stepped foundations and footing-to-wall transitions.
- [ ] Load-bearing walls and buttresses.
- [ ] Lintels and timber floors.
- [x] Initial three-hinged parabolic arch thrust-line reference model and CPU/Godot tests.
- [x] Prototype parabolic arch placement with 20+ wedge voussoirs, abutment sliding/overturning checks, and visible thrust-line overlay.
- [x] Interactive span, rise and pier-width configuration.
- [x] Four selectable arch centreline profiles: parabolic, pointed, circular segmental, and semicircular round.
- [ ] Detailed wedge contact, adjustable buttresses and vault geometry.
- [ ] Vaults and roof structures.
- [ ] Towers and concentric fortifications.
- [ ] Scaffolding, hoists, treadwheels, and cranes.

## Stage 3 — World simulation
- [ ] Replace the flat terrain plane with a height-field terrain, biome patches and walkable navigation.
- [ ] Terrain and resource deposits.
- [ ] Quarrying, timber cutting, carts, and supply.
- [ ] Day/night, rain, wind, and seasonal changes.
- [ ] Water flow and terrain erosion.
- [ ] Fire spread and material damage.
- [ ] Construction labour and task assignment.

## Stage 4 — Living settlement
- [x] Spawn a local mason, forester/gatherer and courtyard watchman.
- [x] Connect mason work orders to the same structural validation and block-placement pipeline used by the player.
- [x] Add gather/deliver loops and a shared stone stockpile.
- [x] Add experience thresholds and role skill levels; building skill improves mason work speed.
- [x] Add an initial courtyard patrol loop for the watchman.
- [ ] Add needs, sleep, morale, memory persistence and daily schedules.
- [ ] Add threat detection, raider encounters, combat, alarms and coordinated defence.
- [ ] Replace fixed waypoint routes with collision-aware pathfinding and dynamic replanning.
- [ ] NPC needs and schedules.
- [ ] Craftspeople, builders, merchants, guards, and retainers.
- [ ] Build orders and worker navigation.
- [ ] Local economy, stockpiles, wages, and reputation.
- [ ] Long-term settlement memory and events.

## Stage 5 — Siege and multiplayer
- [ ] Trebuchets, rams, ladders, and siege towers.
- [ ] Projectile impact and local masonry damage.
- [ ] Gate, bridge, and portcullis mechanics.
- [ ] Deterministic authoritative structural simulation.
- [ ] Cooperative building and server-authoritative multiplayer.

## Acceptance principle

Do not add a large feature because it looks impressive. Add it when it has a small playable demonstration, a documented rule set, and repeatable tests for the most important behaviour.
