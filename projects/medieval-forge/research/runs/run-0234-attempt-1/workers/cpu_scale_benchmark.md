# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:44:15.690376+00:00
- Git revision: 95b66ee73f27b673ac9eea9edd05e38a23da6576

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.965 | 100 |
| 500 | 4.317 | 500 |
| 1000 | 9.036 | 1000 |
| 2500 | 14.806 | 2500 |
| 5000 | 34.442 | 5000 |
| 10000 | 68.584 | 10000 |
