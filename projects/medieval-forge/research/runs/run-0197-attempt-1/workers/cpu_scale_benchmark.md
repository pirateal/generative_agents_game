# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:15:04.242240+00:00
- Git revision: 5760a792eeac58a98a8cc0c603ad59c9c0424530

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.597 | 100 |
| 500 | 3.165 | 500 |
| 1000 | 6.680 | 1000 |
| 2500 | 15.766 | 2500 |
| 5000 | 32.739 | 5000 |
| 10000 | 55.518 | 10000 |
