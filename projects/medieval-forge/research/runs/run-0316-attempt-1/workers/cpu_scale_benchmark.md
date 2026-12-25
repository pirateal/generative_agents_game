# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T11:21:04.997545+00:00
- Git revision: 2e85d71e2c18cc6059832a684490d012a2549854

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.524 | 100 |
| 500 | 2.643 | 500 |
| 1000 | 5.451 | 1000 |
| 2500 | 13.719 | 2500 |
| 5000 | 27.937 | 5000 |
| 10000 | 56.893 | 10000 |
