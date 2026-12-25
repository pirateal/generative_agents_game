# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:11:39.350360+00:00
- Git revision: 9c9da593ec27e701589d13fe595f115ea2c8d2db

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.205 | 100 |
| 500 | 2.594 | 500 |
| 1000 | 5.294 | 1000 |
| 2500 | 13.486 | 2500 |
| 5000 | 31.102 | 5000 |
| 10000 | 69.680 | 10000 |
