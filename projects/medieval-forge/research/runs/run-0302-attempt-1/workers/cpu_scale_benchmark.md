# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T10:54:05.278748+00:00
- Git revision: c31e47fd2f51ad6bbdf041490f44a393426dc361

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.079 | 100 |
| 500 | 5.039 | 500 |
| 1000 | 10.406 | 1000 |
| 2500 | 25.396 | 2500 |
| 5000 | 43.450 | 5000 |
| 10000 | 76.028 | 10000 |
