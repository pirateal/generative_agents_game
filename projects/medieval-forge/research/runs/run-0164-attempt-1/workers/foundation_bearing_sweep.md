# Footing eccentric bearing and contact-state sweep

- Worker: foundation_bearing_sweep
- Generated: 2026-12-25T07:42:19.775818+00:00
- Git revision: 38946f1f8601c1ce825fee925c73b09e19723c2e

Rigid rectangular footing, compression-only linear pressure plane, triangular partial-contact fallback, provisional allowable soil pressures and a linear settlement proxy.

## Findings

Maps the transition from full compression to partial contact and loss of static contact as eccentricity increases. Soil pressure limits and subgrade modulus are explicit provisional game inputs, not geotechnical design values for a real site.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 630
- Full-compression cases: 180
- Partial-contact cases: 270
- No-static-contact cases: 180
- Bearing-capacity failures: 341
| Width (m) | Depth (m) | Load (kN) | e/B | Contact state | q max (kPa) | Stable |
|---:|---:|---:|---:|:---|---:|:---:|
| 3.0 | 1.0 | 150.0 | 0.000 | full_compression | 50.00 | True |
| 3.0 | 1.0 | 150.0 | 0.000 | full_compression | 50.00 | True |
| 3.0 | 1.0 | 150.0 | 0.000 | full_compression | 50.00 | True |
| 3.0 | 1.0 | 150.0 | 0.167 | full_compression | 100.00 | True |
| 3.0 | 1.0 | 150.0 | 0.167 | full_compression | 100.00 | True |
| 3.0 | 1.0 | 150.0 | 0.167 | full_compression | 100.00 | True |
| 3.0 | 1.0 | 150.0 | 0.250 | partial_compression | 133.33 | True |
| 3.0 | 1.0 | 150.0 | 0.250 | partial_compression | 133.33 | True |
| 3.0 | 1.0 | 150.0 | 0.250 | partial_compression | 133.33 | True |
| 3.0 | 1.0 | 150.0 | 0.400 | partial_compression | 333.33 | False |
| 3.0 | 1.0 | 150.0 | 0.400 | partial_compression | 333.33 | False |
| 3.0 | 1.0 | 150.0 | 0.400 | partial_compression | 333.33 | True |
| 3.0 | 1.0 | 150.0 | 0.490 | partial_compression | 3333.33 | False |
| 3.0 | 1.0 | 150.0 | 0.490 | partial_compression | 3333.33 | False |
| 3.0 | 1.0 | 150.0 | 0.490 | partial_compression | 3333.33 | False |
| 3.0 | 1.0 | 150.0 | 0.500 | no_static_contact | -- | False |
| 3.0 | 1.0 | 150.0 | 0.500 | no_static_contact | -- | False |
| 3.0 | 1.0 | 150.0 | 0.500 | no_static_contact | -- | False |
| 3.0 | 1.0 | 150.0 | 0.510 | no_static_contact | -- | False |
| 3.0 | 1.0 | 150.0 | 0.510 | no_static_contact | -- | False |
| 3.0 | 1.0 | 150.0 | 0.510 | no_static_contact | -- | False |
