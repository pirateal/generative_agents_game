# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:58:45.503969+00:00
- Git revision: a33e62befbe961839ccdaa2c15147d42f258bf95

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.062 | 100 |
| 500 | 2.207 | 500 |
| 1000 | 4.458 | 1000 |
| 2500 | 11.355 | 2500 |
| 5000 | 23.052 | 5000 |
| 10000 | 50.551 | 10000 |
