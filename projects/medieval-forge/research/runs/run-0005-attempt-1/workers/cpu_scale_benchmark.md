# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T06:44:46.056042+00:00
- Git revision: 657b8453e0227ceeff9eb6054c92c2685108fa30

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.982 | 100 |
| 500 | 1.202 | 500 |
| 1000 | 2.346 | 1000 |
| 2500 | 5.945 | 2500 |
| 5000 | 11.948 | 5000 |
| 10000 | 29.084 | 10000 |
