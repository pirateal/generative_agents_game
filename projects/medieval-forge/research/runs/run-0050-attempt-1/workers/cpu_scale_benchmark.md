# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:01:11.699997+00:00
- Git revision: 5b56342b7e514334b86231e37844426e29cef777

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.106 | 100 |
| 500 | 2.626 | 500 |
| 1000 | 5.545 | 1000 |
| 2500 | 14.365 | 2500 |
| 5000 | 30.325 | 5000 |
| 10000 | 58.867 | 10000 |
