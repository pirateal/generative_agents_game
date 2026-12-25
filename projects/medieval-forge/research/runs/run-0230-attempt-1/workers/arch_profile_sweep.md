# Comparative arch profile sweep

- Worker: arch_profile_sweep
- Generated: 2026-12-25T08:34:15.814834+00:00
- Git revision: a4fdb836f50d63f95e7c4dda4af06b26f1e5bd96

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
