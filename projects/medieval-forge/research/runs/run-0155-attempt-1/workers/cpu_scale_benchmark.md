# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:39:21.562231+00:00
- Git revision: 15b366f55497c8895d4b3444e0d7926a185e63a9

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.726 | 100 |
| 500 | 3.252 | 500 |
| 1000 | 6.745 | 1000 |
| 2500 | 16.862 | 2500 |
| 5000 | 34.074 | 5000 |
| 10000 | 72.452 | 10000 |
