# Medieval Forge Material Profiles

The prototype includes four selectable construction materials.

| Material | Gameplay density (kg/m³) | Gameplay compressive strength (Pa) |
|---|---:|---:|
| Sandstone | 2,200 | 30,000,000 |
| Limestone | 2,500 | 55,000,000 |
| Granite | 2,700 | 120,000,000 |
| Brick | 1,800 | 20,000,000 |

**These are provisional gameplay defaults, not measured properties for a particular
quarry, brick type, moisture condition, stone orientation, historical structure, or
mortar mix.** They are only intended to make the early prototype respond differently
to mass and nominal compressive strength. They must not be used for real-world
engineering or safety decisions.

The runtime calculates block mass as density multiplied by the block's grid volume.
The structural solver uses the material compressive-strength parameter, configured
bearing area, and a simplified joint-efficiency factor.

Planned material research:
- regional stone and brick variants;
- strength distributions rather than one fixed value;
- bedding planes, anisotropy, moisture, weathering and frost damage;
- mortar type, joint thickness, workmanship and curing;
- documented sources and reference test data for each profile.

Press **T** to cycle the selected material before placing a block. Settlement
blueprints preserve each block's material ID.
