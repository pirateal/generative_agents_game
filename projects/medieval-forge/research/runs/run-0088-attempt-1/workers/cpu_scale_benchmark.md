# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:14:55.323116+00:00
- Git revision: 8831403b5a3bfa37ce2924a72ed49193d7c5fc34

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.995 | 100 |
| 500 | 2.578 | 500 |
| 1000 | 4.718 | 1000 |
| 2500 | 12.061 | 2500 |
| 5000 | 23.299 | 5000 |
| 10000 | 52.401 | 10000 |
