# Masonry bond contact topology

- Worker: masonry_contact_topology
- Generated: 2026-12-25T07:46:12.940622+00:00
- Git revision: 7a150b4a0531da2d0d865e3c058c039413600e73

Two-course rectangular footprint overlap study; geometry only.

## Findings

Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.
- stack_bond: 13 contact pairs; 0 upper blocks have multiple lower contacts
- running_bond: 24 contact pairs; 12 upper blocks have multiple lower contacts
