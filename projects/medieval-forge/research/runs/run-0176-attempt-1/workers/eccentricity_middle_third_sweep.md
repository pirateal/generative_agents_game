# Eccentric bearing and middle-third sweep

- Worker: eccentricity_middle_third_sweep
- Generated: 2026-12-25T07:47:45.613321+00:00
- Git revision: 0ece3ae6c52d829930232ba3be0ec229f361481d

Three-metre rectangular base, vertical point loads, compression-only linear pressure.

## Findings

Checks the middle-third/kern boundary and the pressure plane for eccentric vertical loading. This remains a static simplified model; it does not model horizontal loads, bending deformation, cracking, or soil-structure interaction.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 7
- All classifications match middle-third rule: True
| Target eccentricity (m) | Actual (m) | Minimum pressure (Pa) | Middle-third OK |
|---:|---:|---:|:---:|
| -0.75 | -0.750 | -6537.767 | False |
| -0.55 | -0.550 | -726.419 | False |
| -0.45 | -0.450 | 594.342 | True |
| 0.00 | 0.000 | 3268.883 | True |
| 0.45 | 0.450 | 594.342 | True |
| 0.55 | 0.550 | -726.419 | False |
| 0.75 | 0.750 | -6537.767 | False |
