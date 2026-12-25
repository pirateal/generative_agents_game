# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:12:45.989261+00:00
- Git revision: dba9734a6d2dc56a29e5f763e533914794f20412

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.252 | 100 |
| 500 | 3.211 | 500 |
| 1000 | 6.700 | 1000 |
| 2500 | 16.381 | 2500 |
| 5000 | 34.408 | 5000 |
| 10000 | 75.981 | 10000 |
