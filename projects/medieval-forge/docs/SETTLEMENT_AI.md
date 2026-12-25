# Settlement AI — first playable milestone

## Design

The first settlers use a small, deterministic role/task controller. They do not require a cloud model or local LLM to act. That keeps movement, block placement, resource accounting and test outcomes reproducible on an ordinary CPU.

Each agent has:
- a role (mason, gatherer, guard);
- a current task/state;
- a small route or work target;
- role-specific experience and level;
- a visual status label above the character;
- procedural opposing arm/leg swing while walking, easing back to idle when stopped.

## Current agents

### Mason

The mason walks to a work area beyond the east curtain wall. It requests one stone from the shared stockpile, then asks the building controller to place a one-metre sandstone block. The placement goes through the normal structural solver. Unsupported or overlapping placements are rejected. Successful work grants building experience; reaching a new level shortens the work interval.

### Forester / gatherer

The gatherer follows waypoints through the castle gate to an exterior stone deposit, collects a small load, returns to the storehouse/stockpile and delivers it. Gathering experience increases as resources are collected. This is a starter logistics loop; the source deposit and stockpile are still simplified gameplay counters.

### Watchman

The watchman walks a waypoint loop inside the courtyard and gains defence/awareness experience for completed patrols. It does not yet detect or fight raiders.

## Skill progression

Skills start at level 1. Each 100 experience points adds a level. The current prototype uses experience to modify a task rate (mason build interval) and to display progression. This is intentionally explicit and testable; it is not yet a machine-learning model that discovers new strategies.

## Next steps

1. Replace fixed waypoint routes with navigation over a dynamic obstacle map, including collision-aware path recovery.
2. Add role-specific work animations and simple equipment props so building, gathering and guarding look distinct.
3. Give agents needs (food, rest, safety), memory and schedules.
4. Introduce raiders and threat detection so guards can raise alarms, intercept and fight.
5. Add a job board and multi-step work orders with resource requirements.
6. Persist agent traits, skill levels and settlement events in the blueprint/save system.
7. Experiment with a local planner or MatrixFlow policy for task selection. The planner may suggest actions, but the structural solver and resource ledger remain deterministic authorities that accept or reject each action.

The current agent code is a prototype task system, not a claim of human-level AI or neural learning.
