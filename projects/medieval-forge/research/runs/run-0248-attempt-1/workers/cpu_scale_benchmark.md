# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:48:53.978478+00:00
- Git revision: 2fa9c58d746c0c85e75908e7cb852a303e8fcee1

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.859 | 100 |
| 500 | 3.508 | 500 |
| 1000 | 7.246 | 1000 |
| 2500 | 16.813 | 2500 |
| 5000 | 29.648 | 5000 |
| 10000 | 75.354 | 10000 |
