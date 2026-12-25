# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:07:00.821459+00:00
- Git revision: adefa13e09e3f9f36955bcaf69e15959721240ee

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.575 | 100 |
| 500 | 2.795 | 500 |
| 1000 | 5.793 | 1000 |
| 2500 | 14.260 | 2500 |
| 5000 | 28.672 | 5000 |
| 10000 | 59.618 | 10000 |
