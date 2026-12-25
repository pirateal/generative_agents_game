# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:44:50.810263+00:00
- Git revision: 02cc3809510cb931d3dccbe3a5b0e53bca4e12e6

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.499 | 100 |
| 500 | 2.022 | 500 |
| 1000 | 4.247 | 1000 |
| 2500 | 10.148 | 2500 |
| 5000 | 21.932 | 5000 |
| 10000 | 46.850 | 10000 |
