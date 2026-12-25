# Arch thrust-line and abutment stability sweep

- Worker: arch_thrust_sweep
- Generated: 2026-12-25T07:27:30.725301+00:00
- Git revision: 691249f33b28ac476a55ea6a3ac7ebf497cc13dd

Three-hinged parabolic arch equilibrium with discrete voussoir self-weight, selected point loads, and simplified rectangular pier sliding/overturning checks.

## Findings

Explores arch thrust-line containment and how pier width affects sliding and overturning safety factors under a rigid rectangular-pier gameplay approximation. It does not model soil failure, eccentric pier bearing, joint opening, pier bending, lateral wind, or code safety factors.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 432
- Vertical reaction force conserved: True
- Stable arch + abutment cases: 96
- Thrust-line / combined failures: 336
- Abutments passing sliding + overturning: 247
- Abutments failing: 185
| Pier width (m) | Load case | Left sliding SF | Left overturning SF | Stable |
|---:|:---|---:|---:|:---:|
| 1.0 | uniform_self_weight | 1.008 | 0.840 | False |
| 2.0 | uniform_self_weight | 1.296 | 2.160 | True |
| 3.0 | uniform_self_weight | 1.584 | 3.960 | True |
| 4.0 | uniform_self_weight | 1.872 | 6.240 | True |
| 1.0 | quarter_left | 1.022 | 0.852 | False |
| 2.0 | quarter_left | 1.253 | 2.088 | False |
| 3.0 | quarter_left | 1.483 | 3.708 | False |
| 4.0 | quarter_left | 1.714 | 5.712 | False |
| 1.0 | crown_load | 0.684 | 0.570 | False |
| 2.0 | crown_load | 0.828 | 1.380 | False |
| 3.0 | crown_load | 0.972 | 2.430 | False |
| 4.0 | crown_load | 1.116 | 3.720 | False |
| 1.0 | quarter_right | 0.878 | 0.732 | False |
| 2.0 | quarter_right | 1.109 | 1.848 | False |
| 3.0 | quarter_right | 1.339 | 3.348 | False |
| 4.0 | quarter_right | 1.570 | 5.232 | False |
