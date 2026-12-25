# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:43:11.790207+00:00
- Git revision: 6e8e51bce39383d9ba9cf3c968ae759e768e1c13

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.489 | 100 |
| 500 | 2.021 | 500 |
| 1000 | 4.236 | 1000 |
| 2500 | 10.262 | 2500 |
| 5000 | 22.339 | 5000 |
| 10000 | 47.576 | 10000 |
