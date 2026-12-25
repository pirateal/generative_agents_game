# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:46:14.775071+00:00
- Git revision: 7a150b4a0531da2d0d865e3c058c039413600e73

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.492 | 100 |
| 500 | 2.134 | 500 |
| 1000 | 4.303 | 1000 |
| 2500 | 10.558 | 2500 |
| 5000 | 21.610 | 5000 |
| 10000 | 53.066 | 10000 |
