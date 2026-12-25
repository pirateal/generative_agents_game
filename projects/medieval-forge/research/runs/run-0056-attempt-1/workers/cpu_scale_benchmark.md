# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:03:31.555292+00:00
- Git revision: 6cc8da39f1ea1ef219914737c472f8b074fdc925

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.146 | 100 |
| 500 | 2.099 | 500 |
| 1000 | 4.131 | 1000 |
| 2500 | 10.785 | 2500 |
| 5000 | 23.816 | 5000 |
| 10000 | 63.999 | 10000 |
