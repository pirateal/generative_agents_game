# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:23:13.905531+00:00
- Git revision: 0fab4c38671e5f0e7f300c401c86bac7e1881958

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.380 | 100 |
| 500 | 2.590 | 500 |
| 1000 | 5.457 | 1000 |
| 2500 | 13.407 | 2500 |
| 5000 | 28.241 | 5000 |
| 10000 | 58.568 | 10000 |
