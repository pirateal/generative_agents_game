# Masonry bond contact topology

- Worker: masonry_contact_topology
- Generated: 2026-12-25T08:19:09.680155+00:00
- Git revision: 8827af6ba9ac8444516a14b0f296f85f17851a14

Two-course rectangular footprint overlap study; geometry only.

## Findings

Running bond creates more multi-block interface relationships in this idealised layout. This worker does not calculate arch thrust, mortar behaviour, friction, bending, or wall capacity.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.
- stack_bond: 13 contact pairs; 0 upper blocks have multiple lower contacts
- running_bond: 24 contact pairs; 12 upper blocks have multiple lower contacts
