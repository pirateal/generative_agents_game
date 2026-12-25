# Masonry bond contact topology

- Worker: masonry_contact_topology
- Generated: 2026-12-25T07:21:38.653222+00:00
- Git revision: fd28181b1ed5643ac82cef31510a2960863c9006

Two-course rectangular footprint overlap study; geometry only.

## Findings

Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.
- stack_bond: 13 contact pairs; 0 upper blocks have multiple lower contacts
- running_bond: 24 contact pairs; 12 upper blocks have multiple lower contacts
