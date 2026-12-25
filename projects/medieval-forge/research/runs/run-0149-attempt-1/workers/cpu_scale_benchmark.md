# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:38:18.606233+00:00
- Git revision: dd33cb2014f6e553e6cac6edd735d399a2e679b2

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.738 | 100 |
| 500 | 3.243 | 500 |
| 1000 | 6.707 | 1000 |
| 2500 | 16.812 | 2500 |
| 5000 | 34.122 | 5000 |
| 10000 | 69.138 | 10000 |
