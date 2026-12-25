# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:19:03.846281+00:00
- Git revision: 8827af6ba9ac8444516a14b0f296f85f17851a14

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.409 | 100 |
| 500 | 2.916 | 500 |
| 1000 | 5.744 | 1000 |
| 2500 | 14.437 | 2500 |
| 5000 | 30.137 | 5000 |
| 10000 | 66.321 | 10000 |
