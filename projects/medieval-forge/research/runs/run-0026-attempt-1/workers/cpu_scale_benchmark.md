# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:54:45.733676+00:00
- Git revision: b2d3cc7b7c4b6675e376d2b3128b940d49ab7a46

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.329 | 100 |
| 500 | 2.614 | 500 |
| 1000 | 5.414 | 1000 |
| 2500 | 13.798 | 2500 |
| 5000 | 32.040 | 5000 |
| 10000 | 74.690 | 10000 |
