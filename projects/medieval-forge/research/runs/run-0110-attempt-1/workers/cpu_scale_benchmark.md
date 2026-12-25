# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:26:39.295657+00:00
- Git revision: 6812514cc5c95d8f035b7a78f152676bd1525bbb

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.231 | 100 |
| 500 | 3.294 | 500 |
| 1000 | 6.686 | 1000 |
| 2500 | 17.243 | 2500 |
| 5000 | 34.345 | 5000 |
| 10000 | 69.830 | 10000 |
