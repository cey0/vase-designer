# VaseDesigner — Project 9 “From Virtual to Real”

A parametric vase designer written in **Processing 4 (Java Mode, P3D)**.
The vase is described by polar mathematics, rendered as a hollow, watertight
mesh, and exported as a **binary STL** in millimetres that has been validated
by an independent Python checker.

Rumus dan variabel yang dipakai (dalam bahasa Indonesia sederhana) ada di
[`docs/MATH.md`](docs/MATH.md).

![VaseDesigner](docs/images/app-default.png)

---

## 1. What it does

- 72-point polar outline (5° spacing) modulated by an adjustable sine wave.
- Smooth, bulging profile from a base radius to a smaller top radius.
- Optional twist that rotates the profile with height.
- Hollow wall of adjustable thickness, closed at the base, closed at the rim:
  a single watertight solid (13,824 triangles at the default parameters).
- Live 3D preview with smooth vertex normals and a top-down plan view.
- Camera orbit with a quaternion (mouse drag) and zoom (scroll wheel); the
  camera never touches the mesh or the exported coordinates.
- Editor-style UI: a top bar, a docked **Properties** column (Shape and Rim
  groups, seven sliders, three buttons), a docked **Plan** panel and a status
  bar with the live mesh stats and zoom.
- Binary STL export to `VaseDesigner/exports/` after a full mesh validation.

## 2. Requirements

| Component | Version used | Where |
| --- | --- | --- |
| Processing | 4.5.7 (`processing-4.5.7-1435`) | `C:\Program Files\Processing\Processing.exe` |
| Java runtime | bundled with Processing 4.5.7 | `C:\Program Files\Processing\runtime` |
| ControlP5 | 2.2.6 | `VaseDesigner/code/controlP5.jar` |
| Python | 3.13.9 (validator only) | `%LOCALAPPDATA%\Programs\Python\Python313` |

Detailed installation steps are in [`docs/SETUP.md`](docs/SETUP.md).

## 3. Build and run

Build with the Processing CLI (must print `Finished.` and exit with code 0):

```powershell
& "C:\Program Files\Processing\Processing.exe" cli --sketch="C:\Users\nadra\Documents\GrafKom\VaseDesigner" --output="C:\Users\nadra\Documents\GrafKom\.processing-build" --build
```

If the output folder already exists, add `--force` (it is erased first).
To build and open the window:

```powershell
& "C:\Program Files\Processing\Processing.exe" cli --sketch="C:\Users\nadra\Documents\GrafKom\VaseDesigner" --output="C:\Users\nadra\Documents\GrafKom\.processing-build" --force --run
```

You can also open `VaseDesigner/VaseDesigner.pde` in the Processing editor and
press Run: the sketch runs in Java Mode with the P3D renderer.

## 4. Controls

### Vase profile and window layout

Choose **Bulat**, **Segitiga**, **Kotak**, or **Heksagon** under **Profil vas**.
The selected polygon runs from the base to the lip. The wave controls add ribs
above the flat base, and **Twist** rotates the profile along the height.
**Bulat** uses the original round wave profile.

Resize the sketch window to fit your screen. On narrow windows, use **Kontrol**
and **Preview** in the top bar to switch between the two views. **Pisahkan kontrol**
opens an independent Java Swing control window and gives the 3D preview the full
sketch width. Close the control window or click **Gabungkan kontrol** to dock it
again. Both layouts edit the same vase.

### Sliders

| Slider | Range | Default | Effect |
| --- | --- | --- | --- |
| Radius (mm) | 25 – 90 | 55 | base radius |
| Wave count | 0 – 24 (integer) | 8 | number of sine lobes around the vase; 0 = plain circle |
| Wave depth | 0 – 0.35 | 0.08 | relative amplitude of the lobes (0.08 = 8 %) |
| Height (mm) | 100 – 220 | 150 | total height |
| Top radius (mm) | 15 – 80 | 38 | radius at the lip |
| Twist (deg) | −180 – 180 | 0 | how far the profile rotates from base to lip |
| Wall (mm) | 1.2 – 6 | 2.5 | cavity offset from the outer surface |

### Buttons

| Button | Effect |
| --- | --- |
| Reset params | restores every parameter to its default and rebuilds |
| Export STL | validates the mesh, then writes `exports/vase-yyyyMMdd-HHmmss-SSS.stl` |
| Reset view | camera back to identity rotation, zoom 1.0 |

### Mouse

| Action | Effect |
| --- | --- |
| Drag inside the 3D area | orbit the camera (0.006 rad per pixel) |
| Drag starting over the panel | does nothing — the panel owns the mouse |
| Scroll wheel | zoom (clamped 0.3× – 6×) |

A parameter change rebuilds the mesh before the next preview or export.

## 5. Exporting

1. Press **Export STL**.
2. The mesh is validated first: not empty, all coordinates finite, no degenerate
   facet, every undirected edge used exactly twice, positive signed volume.
3. If validation fails nothing is written; the reason appears in the status line
   and in `ShapeParameters.lastError`.
4. If it passes, a binary STL is written to a `.tmp` file and then renamed to
   `VaseDesigner/exports/vase-yyyyMMdd-HHmmss-SSS.stl`.

Format: 80-byte header, little-endian `uint32` facet count, 50 bytes per facet
(3 floats normal, 9 floats vertices, 2 bytes attribute). Coordinates are
millimetres, Z up, origin at the centre of the base.

A ready-made default sample is committed at `docs/samples/vase-default.stl`.

## 6. Validating an STL

```powershell
python tools\validate_stl.py docs\samples\vase-default.stl
```

Result for `docs/samples/vase-default.stl` (this run):

```
facet count   : 13824
file size     : 691284 byte (harus 691284 byte)
bounds min    : [-59.947, -59.947, 0.0]
bounds max    : [59.947, 59.947, 150.0]
size (mm)     : 119.894 x 119.894 x 150.000
unique edges  : 20736
bad edges     : 0
degenerate    : 0
bad normals   : 0
signed volume : 135234.255 mm^3
RESULT: PASS
```

`--json` prints the same report as JSON. Exit code 0 = PASS, 1 = FAIL.

## 7. Tests that were actually run

- CLI build: `Finished.`, exit code 0.
- CLI run: the window opens with the P3D view and the ControlP5 panel; the
  screenshots in `docs/images/` come from that run (`save()` inside the sketch).
- In-app self test (`VD_SELFTEST=1`, real mesh/export/GUI code paths):
  13,824 triangles, 20,736 unique edges, 0 bad edges, 0 degenerate facets,
  bounds 119.894 × 119.894 × 150 mm, positive volume — all `[ok]`.
- Wave count 0: the plan view becomes a circle, radius exactly 55.0000 at all 72
  points, mesh stays valid with the same triangle count.
- Twist 60°: geometry changes, mesh stays watertight and smooth.
- Reset params and reset view return to the defaults.
- Orbit: simulated drag inside the 3D area rotates the camera quaternion;
  a drag that starts over the panel does not.
- Export: the sample file was produced and validated by the Python checker.
- Lights stay with the model: `noLights()` runs before the chrome, the dock and
  the plan, so the UI no longer darkens while the camera orbits. Pixel readback
  of this build: dock `(43, 43, 43)`, dock header `(50, 50, 50)`, canvas
  `(30, 30, 30)` — exactly the colours the code asks for.
- Preview fans are closed: both `TRIANGLE_FAN`s repeat their first perimeter
  vertex, otherwise the sector between the last and first rim vertex is never
  painted and the base shows a thin dark wedge when zoomed in. The export never
  had this gap — the triangle soup writes all 72 facets per disc.
- Closed base: the bottom cap is 72 facets in the `z = 0` plane with normal
  `(0, 0, -1)` (measured on `docs/samples/vase-default.stl`), plus 72 facets for
  the cavity floor at `z = 2.5 mm` and 144 for the lip at `z = 150 mm`. An extra
  upward light keeps the base lit, so it no longer looks like a hole when the
  model is viewed from below.

## 8. Known limitations / not verified

- **No slicer import was performed** and **no physical print was made**. The STL
  is geometrically valid, but printability (minimum wall, overhangs, fit) is not
  proven.
- GUI sliders and buttons were exercised by setting their values and requests
  from inside the app’s own code; a human click on every widget was not
  performed in this run (the panel was rendered and photographed).
- Picking/zooming was simulated in the self test; real mouse hardware input was
  not automated.
- Only Windows 10/11, Processing 4.5.7 and Java 17 were tested. Processing
  4.5.8 is not installed on this machine; the two problems reported from it (base
  reading as a hole, panel going dark while orbiting) were traced to lighting in
  `drawModel()` and are fixed, but the 4.5.8 build itself was not re-run here.
- The wall thickness is a horizontal offset, not a normal offset: the true wall
  is slightly thinner where the profile is steep.
- Very small radii together with a large wall are clamped to 0.3 mm interior
  radius to keep the mesh valid, so the interior may pinch in extreme settings.

## 9. Documentation

| File | Content |
| --- | --- |
| [`docs/SETUP.md`](docs/SETUP.md) | install and build from scratch |
| [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) | module layout and data flow |
| [`docs/MODULE_REFERENCE.md`](docs/MODULE_REFERENCE.md) | per-file API reference |
| [`docs/MATH.md`](docs/MATH.md) | rumus dan variabel, dengan lokasi file/fungsinya (bahasa Indonesia) |
| [`docs/MATHEMATICS.md`](docs/MATHEMATICS.md) | versi Inggris yang lebih rinci: rumus, twist, mesh dan angka 13.824 |
| [`docs/PRINTING.md`](docs/PRINTING.md) | slicer/print notes and open questions |
| [`docs/PRESENTATION.md`](docs/PRESENTATION.md) | demo script and talking points |
| [`docs/PHASE2_REPORT.md`](docs/PHASE2_REPORT.md) | results of the export/validation phase |
| [`docs/GIT_WORKFLOW.md`](docs/GIT_WORKFLOW.md) | branch and commit conventions |
| [`docs/reports/`](docs/reports) | five individual reports |
