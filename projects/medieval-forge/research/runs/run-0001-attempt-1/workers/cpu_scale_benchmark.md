# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:38:38.900636+00:00
- Git revision: 9bec1a24296e1ec0423e9d282817d36155bba3d0

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.087 | 100 |
| 500 | 0.324 | 500 |
| 1000 | 0.722 | 1000 |
| 2500 | 1.874 | 2500 |
| 5000 | 3.185 | 5000 |
| 10000 | 6.996 | 10000 |
