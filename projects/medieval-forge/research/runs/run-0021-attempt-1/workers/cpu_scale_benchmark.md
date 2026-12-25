# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:48:57.353623+00:00
- Git revision: a54793492bc156e4a2fc382935d815fc80b69fae

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.004 | 100 |
| 500 | 1.159 | 500 |
| 1000 | 2.269 | 1000 |
| 2500 | 5.681 | 2500 |
| 5000 | 11.825 | 5000 |
| 10000 | 28.110 | 10000 |
