# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:21:08.213504+00:00
- Git revision: 9570493d500e6930dea8201c6fb183e4988ab033

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 1.473 | 100 |
| 500 | 3.603 | 500 |
| 1000 | 7.779 | 1000 |
| 2500 | 20.118 | 2500 |
| 5000 | 30.172 | 5000 |
| 10000 | 77.399 | 10000 |
