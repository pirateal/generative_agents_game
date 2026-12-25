# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:28:37.460404+00:00
- Git revision: affa62d0c48237c5d8a787e405740c8510d66959

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.531 | 100 |
| 500 | 2.779 | 500 |
| 1000 | 5.935 | 1000 |
| 2500 | 14.589 | 2500 |
| 5000 | 30.396 | 5000 |
| 10000 | 64.394 | 10000 |
