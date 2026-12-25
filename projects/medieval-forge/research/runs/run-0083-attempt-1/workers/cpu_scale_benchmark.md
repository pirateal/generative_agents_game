# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:12:44.446296+00:00
- Git revision: e5a7aba6e11fbfb7d744e9ad7f413fa19748ed42

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.233 | 100 |
| 500 | 3.266 | 500 |
| 1000 | 6.735 | 1000 |
| 2500 | 17.272 | 2500 |
| 5000 | 33.918 | 5000 |
| 10000 | 73.569 | 10000 |
