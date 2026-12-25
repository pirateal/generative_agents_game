# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:32:00.476061+00:00
- Git revision: 8ca17201d0e96b766d5682adec378e642f888da0

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.373 | 100 |
| 500 | 2.926 | 500 |
| 1000 | 5.885 | 1000 |
| 2500 | 15.103 | 2500 |
| 5000 | 30.845 | 5000 |
| 10000 | 70.900 | 10000 |
