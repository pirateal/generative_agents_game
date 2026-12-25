# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:37:09.434170+00:00
- Git revision: ad1cca8f2c169d73c9d852b5d526bb9d1065c816

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.555 | 100 |
| 500 | 2.202 | 500 |
| 1000 | 4.430 | 1000 |
| 2500 | 11.618 | 2500 |
| 5000 | 25.369 | 5000 |
| 10000 | 59.442 | 10000 |
