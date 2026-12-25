# Medieval Forge CPU Research Factory

## Purpose

This factory delegates repeatable, bounded engineering experiments to parallel
GitHub Actions CPU runners. It does not use Copilot, does not require an external
AI model, and does not claim that a hosted CPU worker is an autonomous coding
agent. The workers execute version-controlled experiments, produce JSON and
Markdown evidence, and an aggregation job commits the results to this branch.

## How delegation works

The workflow fans out twenty-one independent workers, with at most five concurrent
GitHub-hosted CPU jobs (subject to GitHub repository and account concurrency limits):

| Worker | Responsibility | Output |
|---|---|---|
| load_path_scaling | Vertical load accumulation and force conservation | 40 load cases |
| material_sensitivity | Strength, bearing-area, and joint-factor sweeps | 150 parameter combinations |
| masonry_contact_topology | Stack-bond versus running-bond support topology | Contact graph counts |
| world_chunking | Dirty-cell fan-out and world chunk partitioning | Chunk statistics |
| cpu_scale_benchmark | Reference solver scaling | 100 to 10,000 blocks |
| multi_contact_load_sharing | Multi-support cap reaction sharing | 2 to 256 supports |
| eccentricity_middle_third_sweep | Off-centre bearing pressure and kern limits | 7 load offsets |
| arch_thrust_sweep | Parabolic arch thrust-line and abutment reactions | 432 cases |
| arch_profile_sweep | Parabolic, pointed, segmental and round profile comparison | 270 cases |
| foundation_bearing_sweep | Footing eccentricity and compression contact | 630 cases |
| joint_contact_sweep | Joint compression, opening, Coulomb friction and cohesion | 2,160 cases |
| masonry_stack_sweep | Two- to four-course stacks with eccentric and lateral loads | 1,350 stacks / 2,700 joints |
| adjacent_column_lintel_sweep | Unequal pier widths, shared lintels and eccentric top loads | 36 cases |
| combined_contact_sweep | Biaxial moment, vector shear, friction and cohesion | 10,368 cases |
| two_block_lateral_sweep | Horizontal load path through upper joint and lower footing | 9,720 cases |
| rigid_block_rocking_sweep | Rigid-body biaxial rocking and sliding threshold | 5,832 cases |
| rigid_block_dynamic_rocking_sweep | Fixed-toe dynamic rocking with damping and first landing | 432 trajectories |
| rigid_block_pivot_switching_sweep | Alternating-toe rocking with shape-based restitution and repeated impacts | 432 trajectories |
| block_impact_sweep | Two-block normal impulse, restitution and conservation benchmark | 432 cases |
| bonded_stack_rocking_sweep | Bonded 2-4 course rocking and per-joint equilibrium baseline | 108 cases |
| lateral_masonry_column_sweep | Two- to four-course columns with level-specific lateral loads | 1,944 columns / 3,888 joints |

Every worker stores result.json and result.md as a GitHub Actions artifact.
The aggregation job downloads these outputs, writes a versioned report under
research/runs/, updates research/LATEST.md, and pushes the saved evidence
back to medieval-forge-prototype. The current report pointer always lives at
[research/LATEST.md](../research/LATEST.md); it is updated by each successful
aggregation run.

## Triggers

- A push to medieval-forge-prototype that changes any Medieval Forge source,
  test, scene, configuration, or documentation file starts a new run.
- Generated reports under projects/medieval-forge/research/ are excluded, so
  the report commit does not retrigger the factory.
- A workflow_dispatch entry exists, but GitHub requires manually-dispatched
  workflows to be present on the default branch. It should not be treated as
  active until the workflow is included in a reviewed merge to the default branch.
- Scheduled workflows also run from the default branch. This branch currently
  uses push-triggered runs; no recurring schedule is active yet.

This keeps the development branch self-validating without silently changing
the repository's default branch.

## What is and is not autonomous

Five concurrent CPU slots execute the specialist catalogue in bounded batches. The CPU workers can execute code, search parameter spaces, run repeatable tests,
measure timings, and save results without a person operating a local computer.
They are not LLM coding agents and do not independently invent or safely merge
gameplay code. New worker logic must be added as reviewed source code. The factory
then runs it automatically on GitHub's hosted CPU runners.

This is intentionally the no-Copilot route. The GitHub Actions environment is
the compute farm; the repository is the persistent source and evidence store.

## Accuracy boundaries

- Load and material experiments test the current grid-aligned masonry reference model.
- Arch experiments use simplified three-hinged equilibrium models for four centreline families.
- Foundation research uses a rigid rectangular footing, a linear full-contact pressure plane, a triangular partial-contact approximation, and an explicit provisional Winkler settlement proxy.
- Joint research tests a single planar interface; the new stack worker accumulates free-body resultants through a centred vertical course stack. Neither is yet a non-linear side-contact solver or global arch mechanism solver.
- The adjacent-column worker tests static gravity load redistribution through unequal piers and a shared lintel; it does not test beam bending or lateral loads.
- The combined-contact worker exercises a single planar interface under biaxial pressure and two-axis shear. It deliberately flags partial-contact cases as unresolved.
- The two-block worker follows horizontal shear and overturning through the upper interface and lower footing; it is static and does not model rotation or rocking.
- The rigid-block worker tests quasi-static rocking onset and a linear biaxial interaction.
- The fixed-toe dynamic-rocking worker integrates one pivot episode with symplectic Euler and a perfectly inelastic first landing. The alternating-pivot worker switches toes using a rectangular-block geometry restitution map and tracks repeated impacts and energy loss. Both remain single-block 2D rocking references. The block-impact worker is a separate frictionless 2D normal-impulse benchmark; it does not model rotation, friction, deformable contact or a multi-body solver. The bonded-stack worker treats courses as one rigid body during motion and checks joints only under initial static resultants; it does not resolve course separation, sliding or dynamic impacts.
- The lateral-column worker checks the distinct shear carried by each interface when horizontal loads act at different course heights; it does not simulate rotations or dynamic collapse.
- The bond-pattern worker measures geometric contact candidates only.
- Chunking experiments use synthetic grid data.
- CPU timing varies with hosted runner contention.
- None of these results validate a real castle, a real material batch, a
  building code design, or site-specific soil capacity.
- MatrixFlow acceleration is not trusted until it matches the CPU reference
  classifications and force checks.

## Report locations

- research/LATEST.md: pointer to the latest saved run.
- research/runs/run-XXXX-attempt-Y/SUMMARY.md: combined research summary.
- research/runs/run-XXXX-attempt-Y/workers/*.json: machine-readable worker output.
- research/runs/run-XXXX-attempt-Y/workers/*.md: worker-level notes.
- GitHub Actions artifacts: original worker bundles, retained for 30 days.

## Larger project queue

After this foundation, delegate these work streams in order:

1. Deterministic block-to-block impact/contact and an analytical collision benchmark.
2. Two-block and multi-course rocking with force and moment conservation.
3. Interactive voussoir placement, arch thrust, vaults, buttresses, and abutment reactions.
2. Friction, lateral loading, sliding, overturning, and wall stability.
3. Deformable soil, foundations, settlement, and water interaction.
4. Timber beams, scaffolds, cranes, and temporary works.
5. Terrain, soil bearing, water, weather, erosion, and fire.
6. Construction logistics, quarrying, carts, stockpiles, and labour.
7. NPC schedules, needs, memory, jobs, economy, and reputation.
8. Siege engines, impact, gates, wall damage, and repair.
9. Large-world CPU performance and MatrixFlow compute experiments.
10. Multiplayer authority, deterministic replication, and save compatibility.

The next code-generation phase should be driven by these testable work packages,
not by asking one monolithic agent to build the entire game in a single pass.
