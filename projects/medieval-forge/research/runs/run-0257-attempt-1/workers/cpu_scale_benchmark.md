# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:51:26.742460+00:00
- Git revision: 2d377d95e047057553d7aaff00a101d13fc2da8e

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.475 | 100 |
| 500 | 1.959 | 500 |
| 1000 | 4.013 | 1000 |
| 2500 | 9.828 | 2500 |
| 5000 | 20.841 | 5000 |
| 10000 | 63.089 | 10000 |
