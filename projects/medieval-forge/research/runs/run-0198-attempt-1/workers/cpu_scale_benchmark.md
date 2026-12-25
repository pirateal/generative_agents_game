# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:16:30.715798+00:00
- Git revision: 3fcc5db85afe2be57e5f9244d8ba45174cc2111c

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.739 | 100 |
| 500 | 3.158 | 500 |
| 1000 | 6.647 | 1000 |
| 2500 | 17.077 | 2500 |
| 5000 | 37.130 | 5000 |
| 10000 | 72.672 | 10000 |
