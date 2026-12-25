# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T11:20:10.022518+00:00
- Git revision: c2e36e5a5a0a4b27e7a1e7d9c85e813e3a286077

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.542 | 100 |
| 500 | 2.590 | 500 |
| 1000 | 5.376 | 1000 |
| 2500 | 13.138 | 2500 |
| 5000 | 26.718 | 5000 |
| 10000 | 54.746 | 10000 |
