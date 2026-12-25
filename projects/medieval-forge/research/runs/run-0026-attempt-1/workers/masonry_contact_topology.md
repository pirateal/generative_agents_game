# Masonry bond contact topology

- Worker: masonry_contact_topology
- Generated: 2026-12-25T06:54:48.272194+00:00
- Git revision: b2d3cc7b7c4b6675e376d2b3128b940d49ab7a46

Two-course rectangular footprint overlap study; geometry only.

## Findings

Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.
- stack_bond: 13 contact pairs; 0 upper blocks have multiple lower contacts
- running_bond: 24 contact pairs; 12 upper blocks have multiple lower contacts
