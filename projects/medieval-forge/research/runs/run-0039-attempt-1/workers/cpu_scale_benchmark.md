# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:57:41.743652+00:00
- Git revision: 9215bf8437c84e4774c0309e5e06180b913862dd

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.358 | 100 |
| 500 | 2.922 | 500 |
| 1000 | 6.027 | 1000 |
| 2500 | 15.377 | 2500 |
| 5000 | 32.289 | 5000 |
| 10000 | 69.198 | 10000 |
