# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:09:50.550369+00:00
- Git revision: ded244bb6256d0c4854783c844ef3b74b3ba484a

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.071 | 100 |
| 500 | 2.683 | 500 |
| 1000 | 6.782 | 1000 |
| 2500 | 16.758 | 2500 |
| 5000 | 27.773 | 5000 |
| 10000 | 59.020 | 10000 |
