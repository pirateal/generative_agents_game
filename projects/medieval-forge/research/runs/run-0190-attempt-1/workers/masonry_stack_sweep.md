# Multi-course masonry stack equilibrium sweep

- Worker: masonry_stack_sweep
- Generated: 2026-12-25T08:08:51.289344+00:00
- Git revision: e8b49bb84b907c11700244d4ccd913f28a949c68

Two-, three- and four-course centred planar stacks with vertical weight, eccentric top loads, lateral shear, Coulomb friction, cohesion and local compression limits.

## Findings

Each joint resultant is accumulated from all courses above its interface. The sweep checks exact free-body summation and local compression/friction conditions. It remains a centred planar stack, not a global wall, arch, vault or deformable multi-contact solution.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Stacks: 1350
- Individual joints checked: 2700
- Contact states: {'full_compression': 900, 'partial_compression': 1224, 'no_static_contact': 576, 'open': 0}
- Sliding failures: 240
- Compression failures: 828
- Stable stacks: 894
- All force/moment resultants conserved: True
- Maximum residuals: vertical 0.000e+00 N; lateral 0.000e+00 N; moment 0.000e+00 N·m
| Courses | Top vertical (kN) | Top lateral (kN) | e / B | μ | c (kPa) | Stable |
|---:|---:|---:|---:|---:|---:|:---:|
| 2 | 0.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 2 | 0.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 2 | 0.0 | 20.0 | 0.00 | 0.60 | 0.00 | False |
| 2 | 0.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 2 | 50.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 2 | 50.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 2 | 50.0 | 20.0 | 0.00 | 0.60 | 0.00 | True |
| 2 | 50.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 2 | 150.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 2 | 150.0 | 0.0 | 0.55 | 0.60 | 0.00 | False |
| 2 | 150.0 | 20.0 | 0.00 | 0.60 | 0.00 | True |
| 2 | 150.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 3 | 0.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 3 | 0.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 3 | 0.0 | 20.0 | 0.00 | 0.60 | 0.00 | False |
| 3 | 0.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 3 | 50.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 3 | 50.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 3 | 50.0 | 20.0 | 0.00 | 0.60 | 0.00 | True |
| 3 | 50.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 3 | 150.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 3 | 150.0 | 0.0 | 0.55 | 0.60 | 0.00 | False |
| 3 | 150.0 | 20.0 | 0.00 | 0.60 | 0.00 | True |
| 3 | 150.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 4 | 0.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 4 | 0.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 4 | 0.0 | 20.0 | 0.00 | 0.60 | 0.00 | False |
| 4 | 0.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 4 | 50.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 4 | 50.0 | 0.0 | 0.55 | 0.60 | 0.00 | True |
| 4 | 50.0 | 20.0 | 0.00 | 0.60 | 0.00 | False |
| 4 | 50.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
| 4 | 150.0 | 0.0 | 0.00 | 0.60 | 0.00 | True |
| 4 | 150.0 | 0.0 | 0.55 | 0.60 | 0.00 | False |
| 4 | 150.0 | 20.0 | 0.00 | 0.60 | 0.00 | True |
| 4 | 150.0 | 20.0 | 0.55 | 0.60 | 0.00 | False |
