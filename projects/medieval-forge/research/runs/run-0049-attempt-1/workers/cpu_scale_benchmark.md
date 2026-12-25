# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:00:18.840166+00:00
- Git revision: 4763a0f874dccea4aa824a7d7831f91739b18aba

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.075 | 100 |
| 500 | 2.496 | 500 |
| 1000 | 5.118 | 1000 |
| 2500 | 14.172 | 2500 |
| 5000 | 26.410 | 5000 |
| 10000 | 55.353 | 10000 |
