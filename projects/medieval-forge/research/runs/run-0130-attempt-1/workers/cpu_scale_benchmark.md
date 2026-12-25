# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:31:04.933577+00:00
- Git revision: c8da2cc65556c858a3ee4e57804f0f79cba04de6

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.085 | 100 |
| 500 | 2.200 | 500 |
| 1000 | 4.389 | 1000 |
| 2500 | 11.081 | 2500 |
| 5000 | 22.811 | 5000 |
| 10000 | 49.856 | 10000 |
