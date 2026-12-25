# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:13:44.561684+00:00
- Git revision: 2ac532e36a4104c3db242dac89b21af79d872e50

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.419 | 100 |
| 500 | 3.685 | 500 |
| 1000 | 7.136 | 1000 |
| 2500 | 18.927 | 2500 |
| 5000 | 35.396 | 5000 |
| 10000 | 68.113 | 10000 |
