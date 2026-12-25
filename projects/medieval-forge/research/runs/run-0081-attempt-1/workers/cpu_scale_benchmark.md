# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:10:40.008142+00:00
- Git revision: da90cd01678c4ad1b53d9052dad6039696389f24

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.788 | 100 |
| 500 | 1.849 | 500 |
| 1000 | 3.836 | 1000 |
| 2500 | 9.540 | 2500 |
| 5000 | 18.939 | 5000 |
| 10000 | 39.373 | 10000 |
