# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:50:03.266389+00:00
- Git revision: ba9e6af84ee896a1ccfd993b0fec8cf9e9fabb8a

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.759 | 100 |
| 500 | 3.195 | 500 |
| 1000 | 6.610 | 1000 |
| 2500 | 16.118 | 2500 |
| 5000 | 42.663 | 5000 |
| 10000 | 69.660 | 10000 |
