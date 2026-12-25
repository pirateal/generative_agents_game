# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:41:41.751630+00:00
- Git revision: eb58017ce2621e3294d1d88763692672e7154891

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.077 | 100 |
| 500 | 0.379 | 500 |
| 1000 | 0.720 | 1000 |
| 2500 | 1.868 | 2500 |
| 5000 | 3.662 | 5000 |
| 10000 | 7.916 | 10000 |
