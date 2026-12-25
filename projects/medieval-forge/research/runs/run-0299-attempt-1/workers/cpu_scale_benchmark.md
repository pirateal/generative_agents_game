# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T10:29:32.670045+00:00
- Git revision: 29bf609896639c0c63a930413c3cf8d428688201

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.405 | 100 |
| 500 | 1.881 | 500 |
| 1000 | 3.859 | 1000 |
| 2500 | 9.195 | 2500 |
| 5000 | 20.061 | 5000 |
| 10000 | 44.597 | 10000 |
