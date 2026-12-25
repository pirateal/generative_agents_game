# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:54:47.815827+00:00
- Git revision: 4294d581b879afbe19801f5870b9c36edf68f197

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.508 | 100 |
| 500 | 2.026 | 500 |
| 1000 | 4.374 | 1000 |
| 2500 | 10.468 | 2500 |
| 5000 | 22.196 | 5000 |
| 10000 | 50.023 | 10000 |
