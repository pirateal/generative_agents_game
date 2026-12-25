# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:29:30.106382+00:00
- Git revision: d9543a71d8dcd0dcfa51ae709c63358940793bd5

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.277 | 100 |
| 500 | 3.125 | 500 |
| 1000 | 6.670 | 1000 |
| 2500 | 16.308 | 2500 |
| 5000 | 33.422 | 5000 |
| 10000 | 72.772 | 10000 |
