# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T11:17:46.046615+00:00
- Git revision: 56262b044267265865438d95fa4bd2dffe5ae046

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.563 | 100 |
| 500 | 2.668 | 500 |
| 1000 | 5.611 | 1000 |
| 2500 | 13.477 | 2500 |
| 5000 | 27.710 | 5000 |
| 10000 | 59.348 | 10000 |
