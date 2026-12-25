# CPU structural reference scaling

- Worker: cpu_scale_benchmark
- Generated: 2026-12-25T08:22:27.445705+00:00
- Git revision: 4deb57689ca653bfcb49abd650a85cbf3e73a800

Python reference solver on independent ground-supported blocks.

## Findings

Provides a local baseline for data structures and bookkeeping. Wall-clock values vary with hosted runner load and are not a frame-rate claim.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

| Blocks | Elapsed ms | Stable |
|---:|---:|---:|
| 100 | 0.957 | 100 |
| 500 | 2.081 | 500 |
| 1000 | 4.408 | 1000 |
| 2500 | 10.600 | 2500 |
| 5000 | 22.301 | 5000 |
| 10000 | 47.783 | 10000 |
