# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T10:59:17.529298+00:00
- Git revision: 23712d84210acd9d71d1d909eb66d43ee7fee974

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.478 | 100 |
| 500 | 2.230 | 500 |
| 1000 | 4.449 | 1000 |
| 2500 | 9.639 | 2500 |
| 5000 | 21.270 | 5000 |
| 10000 | 59.229 | 10000 |
