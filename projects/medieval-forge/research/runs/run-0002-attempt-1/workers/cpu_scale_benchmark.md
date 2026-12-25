# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:39:29.261735+00:00
- Git revision: ec143b075318b191ce137a4d7f35c63e660f363a

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.068 | 100 |
| 500 | 0.305 | 500 |
| 1000 | 0.613 | 1000 |
| 2500 | 1.547 | 2500 |
| 5000 | 2.988 | 5000 |
| 10000 | 6.582 | 10000 |
