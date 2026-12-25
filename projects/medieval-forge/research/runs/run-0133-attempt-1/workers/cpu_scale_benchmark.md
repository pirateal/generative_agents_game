# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:33:03.954407+00:00
- Git revision: 2890802f5d497c8aa1618d0a6a556d83d8de6f22

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.562 | 100 |
| 500 | 3.049 | 500 |
| 1000 | 5.990 | 1000 |
| 2500 | 15.351 | 2500 |
| 5000 | 37.349 | 5000 |
| 10000 | 74.190 | 10000 |
