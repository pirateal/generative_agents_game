# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:20:07.557161+00:00
- Git revision: 2e0679b940b44ae827fda7a1b9ba37c066084356

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.315 | 100 |
| 500 | 2.760 | 500 |
| 1000 | 5.879 | 1000 |
| 2500 | 14.932 | 2500 |
| 5000 | 30.255 | 5000 |
| 10000 | 75.347 | 10000 |
