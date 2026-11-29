# Phase 2 Report — Export, Validation and Documentation

Phase 1 produced the parametric model and the live preview. Phase 2 is about
turning that model into a trustworthy file: binary STL export, independent
validation, automated checks and documentation.

## 1. Scope delivered

| Item | File | State |
| --- | --- | --- |
| Binary STL writer | `VaseDesigner/StlExporter.pde` | done |
| Mesh validation before writing | `VaseDesigner/TriangleSoup.pde` | done |
| Independent Python validator | `tools/validate_stl.py` | done |
| Reference export | `docs/samples/vase-default.stl` | done |
| Automated in-app checks | `VaseDesigner/VaseDesigner.pde` (`VD_SELFTEST`) | done |
| Screenshots of the running app | `docs/images/*.png` | done |
| Documentation set | `docs/*.md`, five reports | done |

## 2. Measured results (default parameters)

Parameters: base 55 mm, top 38 mm, height 150 mm, wall 2.5 mm, bulge 0.25,
8 ribs × 0.08, twist 0°, 72 × 48 grid.

| Metric | Target | Measured | Status |
| --- | --- | --- | --- |
| File size | 691,284 bytes | 691,284 bytes | match |
| Facets | 13,824 | 13,824 | match |
| Unique edges | 20,736 | 20,736 | match |
| Bad edges | 0 | 0 | match |
| Degenerate facets | 0 | 0 | match |
| Bad normals | 0 | 0 | match |
| Bounding box | 119.894 × 119.894 × 150.000 mm | 119.894 × 119.894 × 150.000 mm | match |
| Signed volume | 135,234.255 mm³ | 135,234.255 mm³ | match |
| Verdict | PASS | PASS | match |

The in-app check computed the same volume as 135,234.2546 mm³ before writing;
the validator rounds to three decimals, so both report 135,234.255 mm³.

## 3. What the exporter guarantees

1. **Nothing is written for a bad mesh.** `validate()` runs first and returns a
   human-readable reason: empty mesh, non-finite coordinate, degenerate facet,
   non-manifold edge, non-positive volume.
2. **No half-written files.** The data goes to `vase-….stl.tmp`; only after a
   successful flush is it moved to the final name. A failure deletes the
   temporary file.
3. **Binary, always.** 80-byte header, little-endian `uint32` count, 50 bytes per
   facet. No ASCII path exists in the code, so the format cannot drift.
4. **Model coordinates only.** The writer reads `TriangleSoup`, which never sees
   the camera. The self test rotates the camera and re-checks the bounds to
   prove the separation.

## 4. Verification runs performed

| Check | How | Result |
| --- | --- | --- |
| CLI build | `Processing.exe cli … --build` | `Finished.`, exit 0 |
| Window + panel | `--run`, screenshot via `save()` | P3D view and ControlP5 panel visible |
| Triangle/edge counts | `VD_SELFTEST` | `[ok]` for 13,824 / 20,736 / 0 |
| Wave count 0 | slider set to 0 through the GUI model | outline 55.0000 at all 72 points, mesh valid |
| Twist 60° | slider set to 60 | geometry changed, still watertight |
| Reset params | reset request through the GUI path | all defaults restored, mesh rebuilt |
| Orbit | simulated drag in the 3D area | camera quaternion changed, model untouched |
| Panel drag | press starting over the panel | camera unchanged |
| Reset view | reset view request | identity quaternion, zoom 1.0 |
| Export STL | export request through the GUI path | file created in `VaseDesigner/exports/` |
| STL validation | `python tools/validate_stl.py docs/samples/vase-default.stl` | PASS |

## 5. Problems found and fixed during phase 2

| Problem | Effect | Fix |
| --- | --- | --- |
| `resetMatrix()` for the HUD | title, status, plan view were clipped and invisible | call `camera()` to restore the default P3D camera |
| Static methods in sketch classes | build error | instance methods + `rotationAround()` helper |
| `PVector.isFinite()` missing | build error | explicit NaN/Inf test |
| `PApplet.join` with a list | build error | `StringBuilder` loop |
| Hint text overlapping the plan inset | unreadable bottom-left | plan inset moved to bottom-right, hint shortened |
| 3D lights leaked into the 2D layers | the ControlP5 panel, the HUD and the plan inset were shaded by the model lights and changed brightness whenever the camera orbited | `noLights()` after the model pass; after the editor-style redesign the same readback gives dock `(43, 43, 43)` and slider track `(62, 62, 62)`, unchanged while the camera orbits |
| Bottom cap was never lit | the closed base rendered black from below and looked like a hole | added an upward `directionalLight`; the base disc is unchanged geometry (72 facets, `z = 0`, normal `(0, 0, -1)`) |
| `TRIANGLE_FAN` not closed | one 5° wedge of the base disc and of the cavity floor was never painted, so the preview showed a thin dark split across the base (most visible when zoomed in). The STL was not affected — the soup writes all 72 facets per disc | repeat the first perimeter vertex at the end of both fans in `drawModel()`; verified by zoomed screenshots from below and above |

## 6. Known gaps

- **Slicer import not performed.** No Cura/PrusaSlicer/Bambu Studio session was
  run against the sample file.
- **Processing 4.5.8 not re-tested.** It is not installed here; builds and runs
  above are 4.5.7. The lighting fixes address the two 4.5.8 symptoms, but the
  fixed sketch was not executed on 4.5.8.
- **No physical print.** Printability is therefore unproven.
- ControlP5 widgets were driven through their values/requests from inside the
  app, not by a recorded human click session; the panel itself was rendered and
  photographed.
- Wall thickness is a horizontal offset; the perpendicular wall is slightly
  thinner on steep sections.
- Interior radii are clamped to a 0.3 mm floor to protect the mesh in extreme
  parameter combinations.

## 7. Next steps

1. Import `docs/samples/vase-default.stl` into a slicer, check manifold status
   and estimated print time.
2. Print one vase at 1.2 mm and one at 2.5 mm wall to compare rigidity.
3. Consider a normal-offset wall (true perpendicular thickness) if the print
   shows thin spots.
4. Optionally add a resolution slider (radial/height segments) now that the
   triangle count formula is documented.
