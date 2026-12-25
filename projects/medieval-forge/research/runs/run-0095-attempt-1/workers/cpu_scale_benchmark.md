# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:16:02.844099+00:00
- Git revision: e03c48c6b0038b4cc66a57306f5ad4714fe5b2bf

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.583 | 100 |
| 500 | 3.258 | 500 |
| 1000 | 7.003 | 1000 |
| 2500 | 17.349 | 2500 |
| 5000 | 37.880 | 5000 |
| 10000 | 73.910 | 10000 |
