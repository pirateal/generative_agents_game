# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:34:10.855381+00:00
- Git revision: 7414d789d53481799eb89f83a816dc8abe17c3bf

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.666 | 100 |
| 500 | 2.807 | 500 |
| 1000 | 5.697 | 1000 |
| 2500 | 14.144 | 2500 |
| 5000 | 36.670 | 5000 |
| 10000 | 63.873 | 10000 |
