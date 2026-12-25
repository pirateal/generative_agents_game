# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:22:46.174085+00:00
- Git revision: 372399829074f828399bb32be3747cc5bbefc953

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.234 | 100 |
| 500 | 2.744 | 500 |
| 1000 | 5.702 | 1000 |
| 2500 | 14.212 | 2500 |
| 5000 | 30.508 | 5000 |
| 10000 | 61.770 | 10000 |
