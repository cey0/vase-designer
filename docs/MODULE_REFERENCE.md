# Module Reference

All files live in `VaseDesigner/`. Each `.pde` tab becomes a class of the same
name inside the sketch, so they can call Processing helpers (`min`, `nf`, …)
directly.

---

## `VaseDesigner.pde` — sketch entry point

| Member | Purpose |
| --- | --- |
| `settings()` | `size(1180, 820, P3D)` |
| `setup()` | creates parameters, generator, builder, exporter, camera, panel, fonts; rebuilds once; reads `VD_SELFTEST` / `VD_SHOT` |
| `draw()` | apply control actions, rebuild if needed, render model, overlay, panel |
| `applyGuiActions()` | applies reset requests, rebuilds after parameter changes, then handles export |
| `rebuildMesh()` | `builder.rebuild()` + refresh plan image |
| `drawModelScene()` | view matrix: translate, quaternion, zoom, Z-up rotation |
| `drawModel()` | 72 strips + 2 fans |
| `outerVertex/innerVertex` | emit one preview vertex with its analytic normal |
| `rebuildPlanImage()` | draws outer outline + rim outline into the inset |
| `drawPlanInset()` | plan thumbnail, docked under the Properties column |
| `drawChrome()` | top bar and status bar of the editor frame |
| `drawOverlay()` | bar text: title, project line, status, stats, zoom, hint |
| `mousePressed/mouseDragged/mouseReleased` | quaternion orbit; ignored inside the panel |
| `mouseWheel` | zoom, 0.3× – 6× |
| `rotationAround()` | helper factory for `Quaternion.fromAxisAngle` |
| `resetView()` | identity quaternion, zoom 1.0 |
| `doExport()` | validation gate + status message |
| `selfTestTick()` and `selfTest*` | automated verification, `VD_SELFTEST=1` |
| `saveShot()` | writes a PNG into `docs/images` |

---

## `ShapeParameters.pde`

| Member | Purpose |
| --- | --- |
| fields | `baseRadiusMm`, `topRadiusMm`, `heightMm`, `wallThicknessMm`, `bulge`, `ribCount`, `ribDepth`, `twistDegrees`, `radialSegments`, `heightSegments` |
| `revision` | incremented by `bumpRevision()` on every change |
| `lastError` | last export/validation problem, shown to the user |
| `resetDefaults()` | restores all defaults and bumps the revision |
| `copyFrom(other)` | copies a parameter set |
| `validate()` | returns `""` or a `; `-separated list of problems |

Validation limits: radius 0–200 mm, height 0–400 mm, wall 1–10 mm,
rib count 0–32, rib depth 0–0.35, twist −360–360°, radial 3–512,
height segments 8–128, plus `min(radius) > wall + 1` and `height > wall + 2`.

---

## `ShapeGenerator.pde`

| Member | Purpose |
| --- | --- |
| `waveFactor(angle)` | `ribDepth · sin(ribCount · angle)` or 0 |
| `getR(angle)` | clamped outline radius |
| `radiusAt(theta, t)` | outer radius at height fraction `t`, including twist and belly |
| `radiusAtHeight(theta, zMm)` | convenience wrapper using `z / height` |
| `outline2D()` | 72 points (`radialSegments`) in the z = 0 plane |
| `angleStep()` | `2π / segments` |
| `maxOutlineRadius()` | largest outline radius, for fitting the plan inset |

---

## `ModelBuilder.pde`

| Member | Purpose |
| --- | --- |
| `outerRings`, `innerRings` | `[ring][segment]` vertex arrays shared with the preview |
| `outerCenter`, `innerCenter` | fan centres of the two discs |
| `ringCount`, `segmentCount` | actual grid used for this build |
| `rebuild()` | clears the soup and rebuilds vertices + triangles |
| `buildVertices()` | outer ring at `z = height·t`, inner ring at `z = wall + (height−wall)·t` |
| `buildTriangles()` | walls, base disc, cavity floor, rim |
| `triangleCount()` | `soup.size()` |
| `uniqueEdgeCount()`, `badEdgeCount()`, `degenerateCount()` | mesh diagnostics |
| `volumeMm3()` | signed volume |
| `ringRadius(i, j)` | radius of an outer vertex, used for preview normals |

---

## `Triangle.pde`

One facet with copied vertices. `rawNormal()` (length = 2 × area),
`normal()` (unit, `(0,0,1)` fallback), `isDegenerate()`, `isFinite()`,
`vertices()` (12 floats in STL order).

## `TriangleSoup.pde`

`add()`, `clear()`, `size()`, `bounds()` (6 floats), `edgeCounts()`
(hash of undirected edges keyed by exact float bits), `badEdgeCount()`,
`degenerateCount()`, `signedVolume()`, `validate()`.

`validate()` returns an empty string when the mesh may be exported, otherwise
one of: `mesh kosong`, `koordinat mesh tidak finite`, `N facet degenerate`,
`mesh tidak watertight: …`, `volume tidak positif (…)`.

---

## `Quaternion.pde`

`Quaternion()` (identity), `Quaternion(w,x,y,z)`, `fromAxisAngle(axis, angle)`,
`copy()`, `multiply(q)` (Hamilton product), `normalized()`, `norm()`,
`toMatrix()` (row-major 4×4 for `applyMatrix`), `isIdentity()`.

It has no static members, because Processing compiles sketch classes as inner
classes and rejects static methods there.

---

## `GuiController.pde`

| Member | Purpose |
| --- | --- |
| `settings` | shared slider ranges, labels, precision, and parameter bindings |
| `bResetParams`, `bExportStl`, `bResetView` | the three buttons |
| ControlP5 listeners | apply slider changes and set one-shot action flags from button clicks |
| `syncFromParams()` | pushes parameters back into the sliders (used after reset) |
| `isOverPanel(x, y)` | lets the sketch ignore drags that start over the panel |
| `draw()` | dock fill and rules, `cp5.draw()`, then the label and number text |
| `drawDock()` | column fill, header strip, section rules and titles, Plan header |
| `drawLabels()` | slider captions with right-aligned numbers, button captions |
| `panelX`, `dockWidth` | dock geometry (300 px wide) |
| `chromeTop`, `chromeBottom` | top bar and status bar heights (34 px, 26 px) |
| `planX`, `planY`, `planSize` | docked Plan thumbnail geometry |

Control names are `uiBaseRadius`, `uiWaveCount`, `uiWaveDepth`, `uiHeight`,
`uiTopRadius`, `uiTwist`, `uiWall`, `uiResetParams`, `uiExportStl`,
`uiResetView` — the `ui` prefix cannot clash with PApplet fields.

---

## `StlExporter.pde`

| Member | Purpose |
| --- | --- |
| `export(soup)` / `export(soup, dir)` | validate, write `.tmp`, rename |
| `lastPath`, `lastError`, `lastByteSize`, `lastFacetCount` | result of the last export |
| `exportDirectory()` | `sketchPath("exports")` |
| `writeBinary()` | 80-byte header, `uint32` count, 50 bytes per facet, little endian |
| `expectedBytes(facets)` | `84 + 50 · facets` |

---

## `tools/validate_stl.py`

Standard-library checker. Reads the binary STL, then reports facet count, file
size vs expected size, bounds, extents, unique edges, bad edges, degenerate
facets, bad normals, non-finite coordinates and signed volume. Exit code 0 on
PASS, 1 on FAIL, 2 when the file cannot be parsed. `--json` for machine output.
