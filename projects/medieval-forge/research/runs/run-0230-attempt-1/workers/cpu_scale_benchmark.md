# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:34:16.525288+00:00
- Git revision: a4fdb836f50d63f95e7c4dda4af06b26f1e5bd96

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.521 | 100 |
| 500 | 2.472 | 500 |
| 1000 | 5.184 | 1000 |
| 2500 | 12.859 | 2500 |
| 5000 | 26.547 | 5000 |
| 10000 | 61.818 | 10000 |
