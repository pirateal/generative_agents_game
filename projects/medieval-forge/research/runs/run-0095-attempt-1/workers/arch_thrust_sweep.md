# Arch thrust-line and abutment stability sweep

- Worker: arch_thrust_sweep
- Generated: 2026-12-25T07:16:06.395663+00:00
- Git revision: e03c48c6b0038b4cc66a57306f5ad4714fe5b2bf

Three-hinged parabolic arch equilibrium with discrete voussoir self-weight, selected point loads, and simplified rectangular pier sliding/overturning checks.

## Findings

Explores arch thrust-line containment and how pier width affects sliding and overturning safety factors under a rigid rectangular-pier gameplay approximation. It does not model soil failure, eccentric pier bearing, joint opening, pier bending, lateral wind, or code safety factors.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 432
- Vertical reaction force conserved: True
- Stable arch + abutment cases: 144
- Thrust-line / combined failures: 288
- Abutments passing sliding + overturning: 432
- Abutments failing: 0
| Pier width (m) | Load case | Left sliding SF | Left overturning SF | Stable |
|---:|:---|---:|---:|:---:|
| 1.0 | uniform_self_weight | 31.787 | 26.490 | True |
| 2.0 | uniform_self_weight | 62.855 | 104.758 | True |
| 3.0 | uniform_self_weight | 93.922 | 234.806 | True |
| 4.0 | uniform_self_weight | 124.990 | 416.633 | True |
| 1.0 | quarter_left | 21.552 | 17.960 | False |
| 2.0 | quarter_left | 42.263 | 70.439 | False |
| 3.0 | quarter_left | 62.975 | 157.437 | False |
| 4.0 | quarter_left | 83.687 | 278.955 | False |
| 1.0 | crown_load | 10.836 | 9.030 | False |
| 2.0 | crown_load | 21.192 | 35.319 | False |
| 3.0 | crown_load | 31.547 | 78.869 | False |
| 4.0 | crown_load | 41.903 | 139.678 | False |
| 1.0 | quarter_right | 21.312 | 17.760 | False |
| 2.0 | quarter_right | 42.023 | 70.039 | False |
| 3.0 | quarter_right | 62.735 | 156.837 | False |
| 4.0 | quarter_right | 83.447 | 278.155 | False |
