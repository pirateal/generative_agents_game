# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:16:48.986406+00:00
- Git revision: c73a28316b31fef970964d9e75d2c1d43546a0a8

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.815 | 100 |
| 500 | 2.792 | 500 |
| 1000 | 5.757 | 1000 |
| 2500 | 15.714 | 2500 |
| 5000 | 30.270 | 5000 |
| 10000 | 62.983 | 10000 |
