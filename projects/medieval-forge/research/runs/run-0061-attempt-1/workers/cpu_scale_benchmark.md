# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:05:23.257517+00:00
- Git revision: 9541e2d7f5c25ad3f8c115f079eb2023cc77e1d0

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.175 | 100 |
| 500 | 2.667 | 500 |
| 1000 | 5.422 | 1000 |
| 2500 | 13.582 | 2500 |
| 5000 | 36.395 | 5000 |
| 10000 | 61.533 | 10000 |
