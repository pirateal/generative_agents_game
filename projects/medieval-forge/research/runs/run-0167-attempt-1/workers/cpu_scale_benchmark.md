# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:43:12.060589+00:00
- Git revision: d84b57b947666fedc28f19749cb43f60156cf6be

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.644 | 100 |
| 500 | 2.819 | 500 |
| 1000 | 5.439 | 1000 |
| 2500 | 13.807 | 2500 |
| 5000 | 29.605 | 5000 |
| 10000 | 67.354 | 10000 |
