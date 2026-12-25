# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T10:51:41.493074+00:00
- Git revision: 2454566d236b9e11ec092a5e999f29b2d4254538

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.650 | 100 |
| 500 | 3.203 | 500 |
| 1000 | 6.515 | 1000 |
| 2500 | 16.247 | 2500 |
| 5000 | 33.117 | 5000 |
| 10000 | 77.665 | 10000 |
