# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:40:46.236351+00:00
- Git revision: 76769dde8fed76052730ad6c838ae2c7244c8882

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.123 | 100 |
| 500 | 0.511 | 500 |
| 1000 | 0.981 | 1000 |
| 2500 | 2.530 | 2500 |
| 5000 | 5.134 | 5000 |
| 10000 | 11.773 | 10000 |
