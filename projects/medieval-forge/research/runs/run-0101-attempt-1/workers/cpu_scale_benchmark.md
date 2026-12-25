# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:19:41.247255+00:00
- Git revision: 86c30ab313a52ee37057cf85283c41087ab9a773

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.278 | 100 |
| 500 | 3.313 | 500 |
| 1000 | 6.626 | 1000 |
| 2500 | 16.888 | 2500 |
| 5000 | 33.536 | 5000 |
| 10000 | 84.302 | 10000 |
