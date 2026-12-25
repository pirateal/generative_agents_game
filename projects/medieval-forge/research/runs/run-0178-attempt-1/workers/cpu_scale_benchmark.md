# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:05:50.898570+00:00
- Git revision: 77b14abfcd906b1107d35b7f31a2637723bd3d98

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.575 | 100 |
| 500 | 3.079 | 500 |
| 1000 | 5.888 | 1000 |
| 2500 | 14.864 | 2500 |
| 5000 | 30.519 | 5000 |
| 10000 | 64.469 | 10000 |
