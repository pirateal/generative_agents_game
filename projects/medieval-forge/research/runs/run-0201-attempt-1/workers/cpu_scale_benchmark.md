# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:17:59.185406+00:00
- Git revision: 517dda7f787a1d8483f1ddf0e001a7cf987c99d1

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.244 | 100 |
| 500 | 3.178 | 500 |
| 1000 | 7.341 | 1000 |
| 2500 | 16.162 | 2500 |
| 5000 | 33.447 | 5000 |
| 10000 | 76.093 | 10000 |
