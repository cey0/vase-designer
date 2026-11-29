# Architecture

## 1. Layers

```
                 ┌─────────────────────────────┐
   GUI           │ GuiController (ControlP5)   │  sliders + buttons, polled
                 └──────────────┬──────────────┘
                                │ writes fields, bumpRevision()
                 ┌──────────────▼──────────────┐
   Model         │ ShapeParameters             │  one source of truth
                 └──────────────┬──────────────┘
                                │ read
                 ┌──────────────▼──────────────┐
   Math          │ ShapeGenerator              │  getR, radiusAt, outline2D
                 └──────────────┬──────────────┘
                                │ sampled
                 ┌──────────────▼──────────────┐
   Mesh          │ ModelBuilder → TriangleSoup │  13,824 Triangles
                 └──────────────┬──────────────┘
                       ┌────────┴─────────┐
                       │                  │
             ┌─────────▼──────┐  ┌────────▼─────────┐
             │ preview strips │  │ StlExporter      │  validate → .tmp → .stl
             └────────────────┘  └──────────────────┘

   View: VaseDesigner.pde draws the mesh through a Quaternion camera,
         plus a plan-view PGraphics and the status line.
```

Dependencies point one way only: the mesh never knows about the camera, and the
exporter never knows about the GUI or the view.

## 2. One parameter object, one revision counter

`ShapeParameters` holds the ten shape values, `revision` and `lastError`.
Nothing else owns shape state.

Every frame `GuiController.poll()` compares the seven sliders with the values it
applied last time. A difference is written into `ShapeParameters`, then
`bumpRevision()` runs once. `draw()` sees the change and:

1. sets the status line to `Rebuilding`,
2. schedules a rebuild for the next frame,
3. rebuilds `ModelBuilder` and the plan-view image,
4. sets the status line to `Mesh ready`.

Rebuilding is therefore explicit and countable, not implicit in a repaint.

## 3. Two consumers of the same mesh

**Preview** — `drawModel()` walks the vertex arrays the builder already
computed. Each meridian is one `TRIANGLE_STRIP`: up the outside, across the rim,
down the inside. Normals are analytic (radial direction plus profile slope), so
shading is smooth and costs no normal averaging. The two flat discs are
`TRIANGLE_FAN`s with a constant normal.

**Export** — `StlExporter.export()` takes `TriangleSoup` and validates it before
touching the disk: non-empty, finite, no degenerate facet, every undirected edge
used exactly twice, positive signed volume. The file is written to
`vase-….stl.tmp` and renamed, so a failure never leaves a half-written STL.

The preview and the export read the same `ModelBuilder` arrays, so what you see
is what is written — but the preview can never change the exported numbers,
because it only transforms the view matrix.

## 4. Camera

`Quaternion` stores an orientation only. `mousePressed` ignores presses inside
the panel; `mouseDragged` composes `q_yaw ⊗ q_pitch ⊗ q`; `resetView` restores
the identity. `drawModelScene()` applies the matrix to the view stack and
scales by `zoomFactor · 3.2 px/mm`, then rotates model +Z onto screen up with
`rotateX(HALF_PI)`.

No mesh coordinate is modified anywhere in the input path.

## 5. Frame order

1. `pollGui()` — sliders → parameters, buttons → one-shot requests
2. rebuild if scheduled
3. `camera(); background();` then the model through the view matrix
4. chrome: top bar and status bar (`drawChrome()`)
5. dock: `gui.draw()` paints the column, the header strip, the section rules and
   titles, then `cp5.draw()`, then the label and number text
6. plan thumbnail into its docked panel, then the bar text (`drawOverlay()`)
6. self-test / screenshot hooks when the matching environment variable is set

## 6. Failure handling

| Failure | Reaction |
| --- | --- |
| mesh invalid | export refused, reason in `lastError` and the status line |
| folder cannot be created | export refused with the path in the message |
| file move fails | `.tmp` deleted, original untouched |
| GUI value out of range | sliders clamp; `ShapeParameters.validate()` reports the model limits |

## 7. Deliberate non-goals

- No external STL library, no OpenGL mesh library.
- No asynchronous rebuild: 13,824 triangles rebuild well below a frame.
- No camera state inside the model, no shape state inside the exporter.
