# Living World — Engine and Simulation Architecture

**Status:** Godot 4.8 selected as the presentation and game-runtime engine. This document defines the target architecture; it does not claim that the full living-world simulation is already implemented.

## 1. Product definition

This project is an observer-first, persistent medieval civilisation simulation. The main experience is watching a world change because its inhabitants discover, attempt, learn, cooperate, build, damage, repair and pass knowledge to later inhabitants.

The player is primarily an observer:
- free camera, zoom and time controls;
- follow one inhabitant through its life;
- inspect a place, object, structure or remembered event;
- review how a settlement and its techniques developed;
- observe construction, failures, conflict, weather and seasons.

The observer must not secretly solve problems for the inhabitants. Direct player embodiment may be a later optional mode, but it must use the same physical rules as everyone else.

## 2. Design invariants

1. **Persistent world:** terrain edits, structures, tools, records, material changes and historical events survive saves and simulation restarts. Death removes an inhabitant's body; it does not erase their work.
2. **No pre-authored civilisation:** the target starting world has no ready-made castle, assigned occupations, scripted village, quest chain, currency economy, king or required religion. Institutions and specialisation may emerge from repeated behaviour and shared practice.
3. **No fixed jobs:** inhabitants are not permanently labelled builder, farmer, guard or gatherer. They choose actions from their own condition, limited observations, capabilities, memories and the available physical opportunities.
4. **The world is authoritative:** material availability, collision, time, load, support, damage and resource transfer are resolved by the simulation. An agent may propose an action; the world may reject it.
5. **Limited knowledge:** an inhabitant cannot read hidden simulator state, another inhabitant's private memory, or unseen map data. Its decisions use an explicit observation interface.
6. **Knowledge has a physical footprint:** useful techniques must be expressible in the world as an artifact or repeatable demonstration—such as a marked plan, written note, tool, jig, template, measured layout or surviving example structure.
7. **Learning must transfer:** a successor must demonstrate a learned technique under a held-out condition or at a different site. Merely copying a parent's status or receiving an XP reward does not count as learning.
8. **One bounded deliberation bottleneck:** expensive slow reasoning is scheduled and budgeted. Reflexes, movement and immediate safety actions continue without waiting for it.
9. **Observer, not director:** camera movement, time controls and inspection must not change agent intentions or construction outcomes.

## 3. Engine decision

### Selected: Godot 4.8

Keep Godot 4.8 for the 3D renderer, animation, audio, camera, user interface, input, scene composition, export pipeline and initial integration. It is already configured in this repository, uses the Jolt physics backend, and the existing validation workflow imports, tests and exports it.

Do not switch to Unreal or a voxel-game engine just for theoretical scale. Reconsider the engine only after measured prototypes show that Godot cannot meet a defined rendering, streaming, tooling or performance target.

### Voxel terrain: evaluate before adopting

Evaluate Godot Voxel Tools against a small in-repository prototype before making it a required dependency. The evaluation must verify the exact Godot 4.8 compatibility, Linux headless import, mesh generation, editing, save/load, chunk streaming and level-of-detail path used by this project.

If the plugin cannot meet those gates, retain the same terrain interface and implement a small chunk system ourselves. Avoid binding the simulation to a particular terrain plugin API.

### Hybrid physical world

Use different representations for different physical jobs:

- **Voxel/chunk terrain:** soil, rock, slopes, excavation, tunnels and natural deposits.
- **Discrete construction components:** individual stones, timber, roof members, doors and tools, each with material, mass, dimensions and contact/support information.
- **Structural solver:** deterministic support and load-path checks for stable buildings, arches and walls.
- **Rigid-body physics:** Jolt for local collisions, carried objects, falling debris and dynamic events where full rigid-body simulation is useful.

Do not create a rigid body for every terrain voxel. Do not rely on unconstrained rigid-body stacks as the sole authority for whether a large building is structurally sound. The structural solver accepts or rejects construction; the physics engine handles appropriate dynamic interactions.

## 4. Runtime boundaries

Keep the simulation independent from Godot scene nodes wherever practical. A character's persistent identity, needs, memories, knowledge, inventory, relationships and decisions should be data records. A rendered CharacterBody3D is a presentation/embodiment of that state, not the owner of the civilisation's history.

Recommended boundaries:

| Subsystem | Responsibility | Authority |
|---|---|---|
| World state | Terrain, materials, weather, time, resources and persistence | Authoritative |
| Terrain | Voxel chunks, edits, mesh generation and streaming | World-state service |
| Construction | Components, contacts, supports, load paths and failure | Structural solver |
| Agent state | Body condition, memory, skills, relationships and lineage | Agent simulation |
| Perception | Bounded observations available to one inhabitant | Visibility/sensing rules |
| Cognition | Fast action, awareness, memory, social reasoning and slow goals | Agent policy under a fixed budget |
| Knowledge artifacts | Notes, plans, tools, examples and provenance | Persistent world objects |
| Observer | Camera, follow mode, timeline, inspection and time controls | Read-only by default |
| Renderer | Meshes, animation, lighting, audio and effects | No simulation authority |

A suitable data flow is:

```text
World state -> Perception -> Agent state/cognition -> Proposed action
     ^                                             |
     |                                             v
     +------ deterministic action validation <-----+
     |
     +------ persistent world change and event record

World state -> renderer -> observer camera / inspection
```

The observer renderer reads simulation snapshots. It must not become the place where agent logic, material accounting or structural truth is stored.

## 5. Agent cognition bands

Implement the bands as cooperating functions over one explicit agent state, not as five independent agents that can contradict one another.

- **Fast action control:** movement, balance, immediate obstacle response and urgent interruption.
- **Action awareness:** what the body is doing, what is immediately nearby and whether an action succeeded.
- **Memory:** only experiences, observations, conversations and artifacts the inhabitant actually encountered.
- **Social awareness:** relationships, reputation and shared knowledge derived from witnessed interaction and communication.
- **Slow goal generation:** occasional, budgeted consideration of priorities and possible plans.
- **Speech:** emitted only when the inhabitant is actually communicating with another inhabitant.

Slow reasoning must not run every frame. It proposes goals or plans; fast control executes safe, locally valid steps. An optional local language model may assist with slow deliberation, but no external model call is required for every movement or simulation tick. All proposed actions pass through deterministic world rules.

## 6. Terrain and world scale

Use a chunked terrain interface with explicit edit operations. Chunk dimensions, cell resolution, streaming radius and level-of-detail distances are experimental parameters, not permanent design constants.

The first terrain experiment should prove:
- material cells can be read, edited, excavated and restored;
- neighbouring chunks agree at their shared boundaries;
- exposed surfaces are meshed without internal faces;
- changing one region does not rebuild the entire world;
- save/load reproduces the same edited terrain;
- distant chunks can use cheaper mesh detail without changing simulation truth.

Keep physical material data separate from render meshes. The mesh is a derived view; the stored terrain data is authoritative.

## 7. First vertical slice

Build a small valley rather than another pre-built castle scene.

1. A bounded, streamed terrain area with exposed soil, rock and a few naturally occurring material deposits.
2. A small initial population with varied starting memories, capabilities and needs, but no assigned professions or fixed route loops.
3. Local perception and simple action selection. Inhabitants can move, inspect nearby objects, collect and carry material, and try actions against the same world API.
4. A small set of discrete masonry and timber components governed by the structural solver.
5. Construction emerges from actions and available materials. The first successful structure is not placed by a world-generation script.
6. Save/reload preserves terrain edits, objects, inhabitants and event history.
7. A free observer camera can watch the simulation without directing it.

The first slice is deliberately small. Its purpose is to prove the boundaries between terrain, physical construction, autonomous action and persistence before scaling population or map size.

## 8. Learning and cultural transfer acceptance arc

The longer-term proof is not a population counter or a decorative castle. It is this observable sequence:

1. An inhabitant discovers or develops a repeatable construction technique.
2. It leaves a physical record, tool, template or demonstration that another inhabitant can encounter.
3. A later inhabitant obtains that information through legitimate perception or social interaction.
4. The later inhabitant attempts the technique at a different site or under a changed condition.
5. The attempt succeeds or fails for measurable physical reasons.
6. The resulting structure remains in the persistent world and changes what a later stranger can do.

A successor model/checkpoint may be trained from a lineage's permitted experience, but it must be evaluated on held-out conditions. A model update alone is not proof; changed behaviour and a reproducible test are required.

## 9. CPU-first engineering and validation

The authoritative simulation must run headlessly on ordinary CPU runners. Rendering and GPU acceleration are optional for simulation correctness.

Add tests at the same boundaries as the architecture:
- terrain edit, neighbour-boundary, mesh-surface and save/load tests;
- deterministic structural support and collapse cases;
- tests proving agents receive only their permitted observations;
- action rejection tests for unavailable materials, invalid reach or unsupported construction;
- persistent-world reload and death-with-surviving-work tests;
- held-out knowledge-transfer scenarios;
- fixed-seed replay and performance measurements as agent/chunk counts increase.

Keep the existing GitHub Actions CPU workflow as the regression gate. Introduce a C++/GDExtension simulation component only when profiling demonstrates a specific bottleneck; do not add native-code complexity ahead of a measured need. MatrixFlow can be evaluated as an alternative bounded controller behind the same observation/action interface, and must be compared against a deterministic baseline.

## 10. Relationship to the current prototype

The existing castle, player construction controls and three role-labelled settlers are a useful playable engineering fixture. They validate scene loading, character animation, material accounting, structural placement and the existing physics tests.

They are **not** the target civilisation design. Do not mistake the current mason/gatherer/guard task loops, fixed waypoints, XP levels or prebuilt castle for autonomous learning or emergent society. Keep those tests as regression coverage while introducing a separate valley-world bootstrap and gradually replacing the prototype assumptions.

## 11. Decision gates

Do not scale up until each gate is measured:

- **Engine gate:** Godot 4.8 can load, render and export the valley scene on the target platforms.
- **Terrain gate:** edited chunk data is correct, persistent and efficient enough at the chosen prototype resolution.
- **Physics gate:** construction validation is deterministic and agrees with named reference cases; dynamic debris remains stable enough for presentation.
- **Agent gate:** inhabitants act only from permitted observations and can complete a non-scripted sequence of local actions.
- **Persistence gate:** a saved world reloads without losing physical work or agent history.
- **Transfer gate:** a successor uses an encountered knowledge artifact to pass an unfamiliar test.

The project should grow by passing these gates, not by adding large numbers of unverified features.
