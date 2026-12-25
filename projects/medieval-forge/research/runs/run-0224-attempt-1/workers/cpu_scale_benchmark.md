# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:30:37.545660+00:00
- Git revision: f6eaa895c774a6b23276dc85d68fa68d205f25fe

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.181 | 100 |
| 500 | 2.700 | 500 |
| 1000 | 5.836 | 1000 |
| 2500 | 14.270 | 2500 |
| 5000 | 29.283 | 5000 |
| 10000 | 63.740 | 10000 |
