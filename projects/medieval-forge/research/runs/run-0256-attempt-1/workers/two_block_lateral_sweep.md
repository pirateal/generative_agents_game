# Two-block horizontal load transfer and overturning sweep

- Worker: two_block_lateral_sweep
- Generated: 2026-12-25T08:50:15.147411+00:00
- Git revision: ba9e6af84ee896a1ccfd993b0fec8cf9e9fabb8a

Centred stacked blocks with horizontal point loads on the upper block. The worker checks the upper masonry interface and lower footing independently, including friction, biaxial eccentricity and pressure-kern classification.

## Findings

Follows a horizontal force from the upper-block interface to the lower footing using the correct lever arm at each elevation. The model is static and centred; it does not compute block rotation, dynamic rocking, nonlinear partial-contact patches or side-by-side redistribution.

Full machine-readable results are in result.json.

> Research output only. Not structural certification or a claim of real-world safety.

- Cases: 9720
- All horizontal/vertical forces conserved: True
- Contact states: {'interface_full': 6072, 'interface_partial_required': 3648, 'interface_open': 0, 'footing_full': 4878, 'footing_partial_required': 4842, 'footing_open': 0}
- Interface sliding failures: 2412
- Footing sliding failures: 513
- Interface bearing failures: 3648
- Footing bearing failures: 4842
- Stable systems: 4686
- Unstable systems: 5034
