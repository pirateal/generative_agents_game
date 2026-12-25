# Masonry bond contact topology

- Worker: masonry_contact_topology
- Generated: 2026-12-25T08:30:42.248146+00:00
- Git revision: f6eaa895c774a6b23276dc85d68fa68d205f25fe

Two-course rectangular footprint overlap study; geometry only.

## Findings

Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.
- stack_bond: 13 contact pairs; 0 upper blocks have multiple lower contacts
- running_bond: 24 contact pairs; 12 upper blocks have multiple lower contacts
