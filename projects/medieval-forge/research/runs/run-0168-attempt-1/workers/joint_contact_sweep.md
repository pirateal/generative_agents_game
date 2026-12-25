# Masonry joint contact and friction sweep

- Worker: joint_contact_sweep
- Generated: 2026-12-25T07:45:25.737834+00:00
- Git revision: 02cc3809510cb931d3dccbe3a5b0e53bca4e12e6

Single planar rectangular joint; compression-only normal contact, eccentric pressure envelope, Coulomb friction plus cohesion and a local compressive pressure limit.

## Findings

Maps the local joint's transition between full contact, partial compression and loss of contact, while varying Coulomb friction, cohesion, shear demand and compression strength. This is a local constitutive primitive; it is not a global arch or wall equilibrium solution and does not predict compatible block motion.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 2160
- Contact states: {'full_compression': 540, 'partial_compression': 810, 'no_static_contact': 270, 'open': 540}
- Sliding failures: 396
- Compression failures: 1620
- Stable cases: 424
| Normal (kN) | Shear / N | e / L | μ | Cohesion (kPa) | q max (kPa) | Contact | Sliding SF | Stable |
|---:|---:|---:|---:|---:|---:|:---|---:|:---:|
| 150.0 | 0.00 | 0.000 | 0.60 | 0.0 | 75.00 | full_compression | inf | True |
| 150.0 | 0.00 | 0.167 | 0.60 | 0.0 | 150.00 | full_compression | inf | True |
| 150.0 | 0.00 | 0.250 | 0.60 | 0.0 | 200.00 | partial_compression | inf | False |
| 150.0 | 0.00 | 0.400 | 0.60 | 0.0 | 500.00 | partial_compression | inf | False |
| 150.0 | 0.00 | 0.490 | 0.60 | 0.0 | 5000.00 | partial_compression | inf | False |
| 150.0 | 0.00 | 0.510 | 0.60 | 0.0 | -- | no_static_contact | inf | False |
| 150.0 | 0.10 | 0.000 | 0.60 | 0.0 | 75.00 | full_compression | 6.00 | True |
| 150.0 | 0.10 | 0.167 | 0.60 | 0.0 | 150.00 | full_compression | 6.00 | True |
| 150.0 | 0.10 | 0.250 | 0.60 | 0.0 | 200.00 | partial_compression | 6.00 | False |
| 150.0 | 0.10 | 0.400 | 0.60 | 0.0 | 500.00 | partial_compression | 6.00 | False |
| 150.0 | 0.10 | 0.490 | 0.60 | 0.0 | 5000.00 | partial_compression | 6.00 | False |
| 150.0 | 0.10 | 0.510 | 0.60 | 0.0 | -- | no_static_contact | 6.00 | False |
| 150.0 | 0.30 | 0.000 | 0.60 | 0.0 | 75.00 | full_compression | 2.00 | True |
| 150.0 | 0.30 | 0.167 | 0.60 | 0.0 | 150.00 | full_compression | 2.00 | True |
| 150.0 | 0.30 | 0.250 | 0.60 | 0.0 | 200.00 | partial_compression | 2.00 | False |
| 150.0 | 0.30 | 0.400 | 0.60 | 0.0 | 500.00 | partial_compression | 2.00 | False |
| 150.0 | 0.30 | 0.490 | 0.60 | 0.0 | 5000.00 | partial_compression | 2.00 | False |
| 150.0 | 0.30 | 0.510 | 0.60 | 0.0 | -- | no_static_contact | 2.00 | False |
| 150.0 | 0.60 | 0.000 | 0.60 | 0.0 | 75.00 | full_compression | 1.00 | True |
| 150.0 | 0.60 | 0.167 | 0.60 | 0.0 | 150.00 | full_compression | 1.00 | True |
| 150.0 | 0.60 | 0.250 | 0.60 | 0.0 | 200.00 | partial_compression | 1.00 | False |
| 150.0 | 0.60 | 0.400 | 0.60 | 0.0 | 500.00 | partial_compression | 1.00 | False |
| 150.0 | 0.60 | 0.490 | 0.60 | 0.0 | 5000.00 | partial_compression | 1.00 | False |
| 150.0 | 0.60 | 0.510 | 0.60 | 0.0 | -- | no_static_contact | 1.00 | False |
| 150.0 | 1.00 | 0.000 | 0.60 | 0.0 | 75.00 | full_compression | 0.60 | False |
| 150.0 | 1.00 | 0.167 | 0.60 | 0.0 | 150.00 | full_compression | 0.60 | False |
| 150.0 | 1.00 | 0.250 | 0.60 | 0.0 | 200.00 | partial_compression | 0.60 | False |
| 150.0 | 1.00 | 0.400 | 0.60 | 0.0 | 500.00 | partial_compression | 0.60 | False |
| 150.0 | 1.00 | 0.490 | 0.60 | 0.0 | 5000.00 | partial_compression | 0.60 | False |
| 150.0 | 1.00 | 0.510 | 0.60 | 0.0 | -- | no_static_contact | 0.60 | False |
