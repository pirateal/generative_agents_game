# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:08:28.063405+00:00
- Git revision: e8b49bb84b907c11700244d4ccd913f28a949c68

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.394 | 100 |
| 500 | 2.825 | 500 |
| 1000 | 6.330 | 1000 |
| 2500 | 16.165 | 2500 |
| 5000 | 30.696 | 5000 |
| 10000 | 67.191 | 10000 |
