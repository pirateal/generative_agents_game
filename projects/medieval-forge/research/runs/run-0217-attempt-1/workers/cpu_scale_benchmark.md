# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:28:24.142008+00:00
- Git revision: 086904d4dcdcad567073af26ff01b4b3df25500f

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.144 | 100 |
| 500 | 2.184 | 500 |
| 1000 | 4.272 | 1000 |
| 2500 | 10.914 | 2500 |
| 5000 | 20.713 | 5000 |
| 10000 | 46.805 | 10000 |
