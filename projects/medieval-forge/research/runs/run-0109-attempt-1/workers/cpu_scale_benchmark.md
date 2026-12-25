# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:23:52.411799+00:00
- Git revision: 16088469c43e0f1e51bb4b4e32bed6a8c5cf85b7

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.213 | 100 |
| 500 | 3.227 | 500 |
| 1000 | 6.630 | 1000 |
| 2500 | 16.905 | 2500 |
| 5000 | 34.617 | 5000 |
| 10000 | 69.715 | 10000 |
