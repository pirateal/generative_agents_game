# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T07:06:11.166691+00:00
- Git revision: 7da7209d9f30d87d78a101add261d5fbc54d2932

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.239 | 100 |
| 500 | 3.242 | 500 |
| 1000 | 6.740 | 1000 |
| 2500 | 17.174 | 2500 |
| 5000 | 35.679 | 5000 |
| 10000 | 74.151 | 10000 |
