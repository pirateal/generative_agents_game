# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:13:59.774188+00:00
- Git revision: 045c6219d2456b6c95467bb624661c926da82c2b

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.399 | 100 |
| 500 | 3.235 | 500 |
| 1000 | 6.773 | 1000 |
| 2500 | 16.850 | 2500 |
| 5000 | 36.377 | 5000 |
| 10000 | 73.531 | 10000 |
