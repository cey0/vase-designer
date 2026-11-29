# Printing

> **Honest status: no slicer import and no physical print were performed for
> this rebuild.** Everything below is a plan plus the reasoning behind it, not a
> test result. Update this file with real numbers once a print exists.

## 1. What the exported file gives a slicer

- Binary STL, millimetres, Z up, origin at the centre of the base.
- One closed, watertight solid: 13,824 facets, every edge shared by exactly two
  facets, positive signed volume (verified by `tools/validate_stl.py`).
- Default size 119.894 × 119.894 × 150.000 mm — a 120 × 120 mm bed is enough,
  150 mm of Z is needed.
- Wall 2.5 mm by default; the slider allows 1.2 – 6 mm.
- The bottom is closed: 72 facets lie exactly in the `z = 0` plane with normal
  `(0, 0, -1)` (the flat base), and 72 more form the cavity floor at
  `z = 2.5 mm`. A slicer therefore sees a solid 2.5 mm plate under the cavity,
  not an open shell. Both counts were measured on `docs/samples/vase-default.stl`.

Because the mesh is one solid, “vase mode” (spiralise outer contour) must stay
**off**: it only works with a single open surface. Slicers will treat this as a
hollow shell and print both walls plus the closed base.

## 2. Suggested starting settings (untested)

| Setting | Suggestion | Why |
| --- | --- | --- |
| Layer height | 0.2 mm | 0.16–0.24 works; 0.2 balances time and surface |
| Perimeters | 3 | with a 2.5 mm wall and 0.45 mm line width, 3 walls ≈ 1.35 mm, leaving infill |
| Infill | 0 % (or 10 % gyroid) | the geometry is already hollow; infill only stiffens |
| Top/bottom layers | 4 | closes the rim annulus and the base smoothly |
| Supports | none | the outer surface is a single convex-ish shell; the bulge is gentle |
| Orientation | flat base on the bed, as exported | the base disc is the only large flat face |
| Brim | 4 mm if the base is small | 119 mm footprint usually does not need one |

Risk points to watch in the preview:

- **Rib valleys** at high `Wave depth` (0.25–0.35) create concave vertical
  grooves; with a 1.2 mm wall these are the thinnest material.
- **Twist > 90°** makes ribs helical; the overhang angle per layer rises with
  twist and height, which can need slower outer-wall speed.
- **Very small top radius** (15 mm) with a large base gives a steep flare; check
  the preview before printing a tall version.

## 3. Post-processing notes

- PLA at 0.2 mm: the 8-lobe pattern is visible in the highlights; sanding the
  outside removes it quickly.
- PETG: prefer 2.5 mm wall or more, print the outer wall at 30–40 mm/s.
- The vase holds water only if the wall is fully solid; with 3 perimeters and a
  2.5 mm wall there are still infill gaps. For a watertight vase, either raise
  the wall to 4–6 mm or slice with 100 % infill in the wall region.

## 4. Print checklist (to be filled in after a real print)

| Test | Parameters | Slicer | Result | Notes |
| --- | --- | --- | --- | --- |
| 1 | default | — | not run | |
| 2 | wall 1.2 mm | — | not run | |
| 3 | twist 120°, wave depth 0.2 | — | not run | |
| 4 | height 220 mm | — | not run | |

## 5. What to check first in the slicer

1. Model loads without a repair prompt.
2. Slicer reports “manifold / no errors”.
3. Layer view at the rim shows the annulus closing cleanly (no gap between the
   outer and inner wall).
4. Layer view at the base shows the solid disc, not a shell with a hole.
5. Estimated filament and time recorded here.
