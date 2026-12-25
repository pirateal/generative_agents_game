# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:56:55.190524+00:00
- Git revision: d7100e3ebfcfb9b9250e75fd38ebd6015946e3f1

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.163 | 100 |
| 500 | 2.175 | 500 |
| 1000 | 4.511 | 1000 |
| 2500 | 11.211 | 2500 |
| 5000 | 22.717 | 5000 |
| 10000 | 49.372 | 10000 |
