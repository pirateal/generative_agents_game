# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:27:39.511939+00:00
- Git revision: 691249f33b28ac476a55ea6a3ac7ebf497cc13dd

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.269 | 100 |
| 500 | 2.155 | 500 |
| 1000 | 4.458 | 1000 |
| 2500 | 11.420 | 2500 |
| 5000 | 23.097 | 5000 |
| 10000 | 52.473 | 10000 |
