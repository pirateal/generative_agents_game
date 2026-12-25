# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:09:44.360554+00:00
- Git revision: 0b3973a299f653f74cc8d376472802311be38949

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.990 | 100 |
| 500 | 1.990 | 500 |
| 1000 | 4.360 | 1000 |
| 2500 | 14.565 | 2500 |
| 5000 | 23.573 | 5000 |
| 10000 | 46.397 | 10000 |
