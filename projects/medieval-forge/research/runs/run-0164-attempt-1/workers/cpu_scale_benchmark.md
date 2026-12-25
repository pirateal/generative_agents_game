# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:41:52.445053+00:00
- Git revision: 38946f1f8601c1ce825fee925c73b09e19723c2e

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.454 | 100 |
| 500 | 1.851 | 500 |
| 1000 | 3.859 | 1000 |
| 2500 | 9.395 | 2500 |
| 5000 | 18.621 | 5000 |
| 10000 | 39.998 | 10000 |
