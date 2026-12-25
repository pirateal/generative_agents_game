# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:55:48.578663+00:00
- Git revision: 1c048d68d5a07faa690fcba18a256a771f2fe89d

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.262 | 100 |
| 500 | 2.876 | 500 |
| 1000 | 5.514 | 1000 |
| 2500 | 13.632 | 2500 |
| 5000 | 32.484 | 5000 |
| 10000 | 63.887 | 10000 |
