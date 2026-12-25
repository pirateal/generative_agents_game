# Biaxial combined-load masonry interface sweep

- Worker: combined_contact_sweep
- Generated: 2026-12-25T08:48:55.516778+00:00
- Git revision: 2fa9c58d746c0c85e75908e7cb852a303e8fcee1

Single rectangular interface under compression, two-axis shear, biaxial overturning moment, Coulomb friction, cohesion and a local compressive pressure limit. Partial-contact cases are flagged for a later nonlinear contact solver.

## Findings

The sweep exercises pressure-plane biaxial resultants and vector Coulomb capacity. Cases outside the compression kern are deliberately not treated as stable because the current linear full-contact model cannot determine the nonlinear partial-contact patch.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 10368
- Contact states: {'open': 2592, 'full_compression': 864, 'partial_contact_required': 6912}
- Sliding failures: 4482
- Bearing failures: 9504
- Stable cases: 582
- Maximum pressure: 690.00 kPa
- Maximum vector shear demand: 150.00 kN
