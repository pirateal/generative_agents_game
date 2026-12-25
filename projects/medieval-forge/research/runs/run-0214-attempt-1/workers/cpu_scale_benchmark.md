# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:24:54.321008+00:00
- Git revision: 9a4068a97aa63007a3f854ac291337f4c6fbcc4b

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.560 | 100 |
| 500 | 2.422 | 500 |
| 1000 | 4.996 | 1000 |
| 2500 | 12.363 | 2500 |
| 5000 | 26.450 | 5000 |
| 10000 | 56.152 | 10000 |
