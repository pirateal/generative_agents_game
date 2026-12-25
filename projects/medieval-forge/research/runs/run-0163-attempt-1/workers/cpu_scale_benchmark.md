# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:40:25.980835+00:00
- Git revision: d419852ce5d804ed9c974d47906e4c34099b3a0b

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.920 | 100 |
| 500 | 4.163 | 500 |
| 1000 | 8.623 | 1000 |
| 2500 | 14.916 | 2500 |
| 5000 | 29.474 | 5000 |
| 10000 | 54.054 | 10000 |
