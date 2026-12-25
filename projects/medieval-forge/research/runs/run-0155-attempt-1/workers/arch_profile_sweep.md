# Comparative arch profile sweep

- Worker: arch_profile_sweep
- Generated: 2026-12-25T07:39:34.260355+00:00
- Git revision: 15b366f55497c8895d4b3444e0d7926a185e63a9

Four centreline families under gravity self-weight and symmetric/off-centre vertical point loads. Supports are ideal pins; this worker does not model voussoir friction or soil.

## Findings

Compares thrust-line containment and horizontal reaction for parabolic, pointed power-curve, circular segmental and semicircular round centreline families. The pointed profile is an approximate geometric family, not a historic template; all results remain simplified equilibrium research.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 270
- Vertical force conserved: True
| Profile | Cases | Stable | Unstable | Mean thrust (N) |
|:---|---:|---:|---:|---:|
| parabolic | 81 | 41 | 40 | 66276.23 |
| pointed | 81 | 0 | 81 | 66276.23 |
| segmental | 81 | 29 | 52 | 66276.23 |
| round | 27 | 0 | 27 | 36706.84 |
