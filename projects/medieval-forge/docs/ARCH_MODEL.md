# Medieval Forge Arch Thrust-Line Models

## Scope

The current arch models are deterministic three-hinged equilibrium references with
parabolic, pointed, circular segmental and semicircular round centreline profiles.
They are intended to guide early gameplay and produce testable experiments.
It is not a finite-element model, a complete masonry contact solver, or real-world
structural certification.

## Geometry

- Horizontal span: \(L\)
- Crown rise: \(f\)
- Ring thickness: \(t\)
- Voussoirs: equal horizontal segments
- Arch centreline: parabolic, pointed power-curve, circular segmental or semicircular round

\[
y_a(x)=\frac{4f x(L-x)}{L^2}
\]

Each voussoir's self-weight is applied at its segment centre. Additional vertical
point loads may be applied at specified horizontal positions.

## Vertical reactions

For downward point loads \(P_i\) at horizontal positions \(x_i\), the vertical
abutment reactions are:

\[
R_A=\sum_i P_i\frac{L-x_i}{L},\qquad
R_B=\sum_i P_i-R_A
\]

The simply-supported beam moment used to construct the thrust line is:

\[
M_b(x)=R_A x-\sum_i P_i\max(0,x-x_i)
\]

The solver chooses horizontal thrust \(H\) so the thrust line passes through
a crown hinge at the selected profile's crown height \(f\):

\[
H=\frac{M_b(L/2)}{f}
\]

The compression thrust line is approximated as:

\[
y_t(x)=\frac{M_b(x)}{H}
\]

## Supported centreline profiles

Let \(u=x/L\). The game reference supports four shape families:

- Parabolic: \(y=4fu(1-u)\).
- Pointed: \(y=f[1-|2u-1|^{0.8}]\), an intentionally approximate power-curve cusp.
- Segmental: a circular arc with \(R=(L^2+4f^2)/(8f)\) and \(y=f-R+\sqrt{R^2-(x-L/2)^2}\).
- Round: the same circular-arc construction with fixed \(f=L/2\), producing a semicircle.

The profile sweep holds the span, rise ratio (except the fixed-rise round case),
ring thickness, and vertical load patterns within a bounded set. For run #142,
all 270 vertical-reaction checks balanced. Under this particular crown-hinge,
equal-horizontal-segment and vertical-load approximation, 41/81 parabolic,
29/81 segmental, and 0/81 pointed or 0/27 round cases met the ring-containment
test. These are model outcomes, not a ranking or a claim that one historical
arch form is inherently safe or unsafe. The pointed shape is not a surveyed
historical template, and the voussoir self-weight distribution is simplified.

## Ring containment

At each voussoir joint, compare the thrust line against the arch centreline:

\[
|y_t(x)-y_a(x)|\leq \frac{t}{2}
\]

If the thrust line leaves the ring at any sampled joint, the assembly is flagged
as outside the compression-only ring envelope. Changing ring thickness, rise/span,
or load distribution changes the result.

## Validation

The Python and GDScript versions test:
- uniform self-weight on a parabolic funicular shape;
- asymmetric point load and shifting vertical reactions;
- a heavy point load that pushes thrust outside a thin ring;
- a thicker ring containing the same thrust line;
- conservation of total vertical support reaction.

The CPU research factory sweeps arch geometry and support widths. A separate profile
worker compares parabolic, pointed, segmental and round forms under symmetric and
off-centre loading.

## Abutment approximation

For each pier, the prototype estimates normal force as the arch vertical reaction plus pier self-weight. It compares horizontal thrust with friction resistance and an overturning moment from the pier's base width. The builder records both sliding and overturning safety factors. This basic filter is used to prevent the current demo from placing very narrow piers beneath the default arch.

## Local masonry-joint contact primitive

The reference also provides a single planar joint check. Compression is positive;
a zero or tensile normal resultant opens the joint. Under positive normal force,
the same full/partial/no-contact pressure envelope is applied across the joint
face. Maximum pressure is compared with a local compressive-strength input.
Tangential shear is resisted by:

\[
V_{capacity}=\mu N+c A_{contact}
\]

where \(\mu\) is the friction coefficient and \(c\) is a provisional cohesion
parameter. The result classifies opening, sliding, partial contact, and local
compressive failure. This primitive is covered by paired Python/GDScript tests
and a parameter sweep. It is **not yet** a global masonry solver: the arch
model does not yet derive compatible normal/shear/moment resultants for every
voussoir interface, and block rotation, hinge formation and kinematic
compatibility remain future work.

## Multi-course lateral masonry column

The column solver accepts a bottom-to-top set of centred courses. Each course may
carry its own horizontal forces in both axes, a point-load height, applied couples,
and eccentric vertical load. For each interface, the solver accumulates only the
loads above that interface and applies their vertical lever arms. At the lower
footing it accumulates the same external forces over the full height from ground.
Every interface and the footing are checked with the biaxial combined-contact law.

This matters when a force is introduced at a middle course: the shear through the
upper joint is different from the shear through lower joints and the footing.
The Python and Godot models include a three-course test with loads on two different
levels. The research factory covers 1,944 two-, three- and four-course layouts
and checks 3,888 joint interfaces.

The model assumes centred courses and does not redistribute forces through
side-to-side contacts, rotate blocks, or solve dynamic collapse.

## Fixed-toe time-domain rocking prototype

A bounded dynamic prototype now integrates one rigid block about a selected fixed
toe using symplectic Euler. It includes the block's angular inertia about the toe,
gravity restoring moment, a constant outward horizontal force, an optional applied
couple, and viscous rotational damping. The critical angle is where the centre of
mass passes over the toe.

The integrator ends in one of three outcomes: it remains at rest, returns to the
ground, or crosses the overturning angle. First ground re-contact is treated as a
perfectly inelastic landing (zero restitution), and the angular velocity is reset
to zero. The pivot does not switch to the opposite toe; repeated rocking and
block-to-block impacts are not yet modelled.

Regression tests check the static force threshold, subcritical energy return,
supercritical overturning, damping, time-step convergence, and energy accounting.
The CPU factory sweeps 432 mass/geometry/load/initial-velocity/damping combinations
at a 1 ms step. The reported energy balance includes external work, damping loss
and the inelastic landing loss. This is still a single-block reference model, not
live gameplay collapse.

## Rigid-block rocking threshold

A single rectangular block can now be checked for quasi-static sliding and rocking
under a horizontal load applied at a selected height. The restoring moment about
each footprint axis is the block weight multiplied by half the corresponding
footprint dimension. A linear biaxial interaction sums the two overturning ratios:

\[
R = \frac{|M_x|}{W D/2} + \frac{|M_z|}{W B/2}
\]

The reference classifies \(R<1\) as no rocking, \(R=1\) as incipient rocking
at the footprint edge, and \(R>1\) as static overturning. Sliding is checked
separately against a Coulomb-plus-cohesion capacity. Python and Godot tests cover
safe loading, edge onset, biaxial overturning and sliding.

This is a quasi-static threshold, not a dynamic rocking simulation. It excludes
angular inertia, impact/restitution, cyclic rocking and time integration. The
research factory sweeps 5,832 block/load/material combinations.

## Two-block lateral load path

The reference now has a two-block static system. A horizontal point load is applied
to the upper block at a configurable height. The upper interface is checked using
the upper block's normal load and the point-load lever arm above that interface.
The lower footing is then checked with the combined vertical weights and the full
lever arm from the ground to the load application point. Both checks use the same
biaxial pressure plane and two-axis Coulomb/cohesion contact law.

This distinguishes upper-joint sliding from lower-footing overturning: an upper
interface may remain in full compression while the lower footing loses its
compression-only pressure condition. Paired Python/GDScript tests cover that case,
force transfer and invalid load application heights. The CPU worker sweeps 9,720
two-block configurations.

The solver remains static and centred. It does not calculate displacement,
rotation, dynamic rocking history, non-linear partial contact, or load redistribution
through a multi-block lateral contact network.

## Biaxial combined-load contact primitive

A separate cross-language primitive evaluates one rectangular interface under a
normal compressive resultant, shear in both horizontal directions, and overturning
moments about both horizontal axes. The sign convention is:

\[
e_x = M_z/N, \qquad e_z = -M_x/N
\]

The resulting linear pressure plane conserves normal force and both first moments
while all face pressures remain compressive. The shear demand is the vector magnitude
\(V=\sqrt{V_x^2+V_z^2}\), compared against the Coulomb-plus-cohesion envelope
\(V_{cap}=\mu N+cA\). Zero/tensile normal load is classified as **open**; a
negative minimum linear pressure is **partial_contact_required** and is rejected
as stable until a nonlinear compression-only patch solver is implemented.

The Python and Godot implementations have matching tests for biaxial pressure,
vector shear, cohesion, opening and partial-contact classification. The CPU factory
sweeps 10,368 combinations. This is still a local interface law, not a global
three-dimensional block-displacement solution.

## Multi-course planar stack solver

The Python and GDScript references now accept a bottom-to-top list of rectangular
masonry courses. At each interface they accumulate all vertical loads above the
joint, lateral shear, lateral-load lever-arm moments, applied couples and vertical
load eccentricity. They then pass the resulting normal/shear/moment tuple to the
single-joint compression/friction law. Different course widths and depths use the
centred overlap of adjacent faces.

The solver is a determinate one-dimensional stack free-body model. It is suitable
for two-, three- and four-course regression experiments, but it assumes centred
course geometry and does not redistribute force between side-by-side columns,
solve block rotation, or enforce displacement compatibility. A 1,350-case CPU
worker checks 2,700 interfaces under combinations of vertical load, eccentricity,
lateral shear, friction and cohesion.

## Foundation contact extension

The abutment reference now passes the vertical reaction plus pier self-weight and
the horizontal-thrust moment into a rectangular-footing bearing model. Within the
middle third it uses a linear pressure plane. Outside the middle third it estimates
a triangular compression-only contact patch; when the resultant reaches or passes
the footing edge, static contact is rejected. A simple settlement proxy divides
average pressure by a supplied subgrade modulus. Current default soil values are
provisional gameplay parameters only and do not represent site investigation.

## Explicit limitations

This initial model excludes:
- actual wedge-shaped voussoir face geometry and block rotation;
- frictional contact redistribution between side-by-side blocks;
- nonlinear compression contact and local crushing;
- bending deformation and tensile cracking;
- non-symmetric profile geometry beyond the four reference centreline families;
- deformable soil, groundwater, foundation rotation and time-dependent settlement;
- lateral loads, impact, and dynamic collapse.

The current game prototype can place a configurable arch made from wedge-shaped
voussoirs and two abutment piers. Toggle arch mode with **A** and click a clear ground
location. Use **= / -** to change span, **[ / ]** to change rise, and **, / .** to change
pier width. A gold line on the arch face displays the calculated compression thrust line.
The builder reports horizontal thrust and the simplified sliding/overturning factors.
The interactive **P** key cycles the four profiles. These remain centreline
approximations: the pointed profile uses a power curve, while segmental and round
profiles use circular arcs. Detailed wedge contact, buttress geometry and soil
interaction remain future work.
