# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T11:11:01.961769+00:00
- Git revision: 4757aee72df2ebc467044ac8173c6601bd711bf1

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.687 | 100 |
| 500 | 3.284 | 500 |
| 1000 | 6.745 | 1000 |
| 2500 | 16.708 | 2500 |
| 5000 | 36.629 | 5000 |
| 10000 | 74.824 | 10000 |
