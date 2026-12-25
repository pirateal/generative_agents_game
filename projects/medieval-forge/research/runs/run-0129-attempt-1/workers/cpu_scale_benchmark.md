# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:29:56.133545+00:00
- Git revision: 36e52dc77a2567e6386a88d3216502d812187381

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.011 | 100 |
| 500 | 2.165 | 500 |
| 1000 | 4.517 | 1000 |
| 2500 | 11.583 | 2500 |
| 5000 | 23.915 | 5000 |
| 10000 | 50.199 | 10000 |
