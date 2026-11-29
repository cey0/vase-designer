# Presentation Plan

Target: 10 minutes demo + 5 minutes questions.
Slides 1–8, one live demo, one honest limitations slide.

## Slide 1 — Title

“VaseDesigner — From Virtual to Real”. Processing 4, Java Mode, P3D.
One sentence: a parametric vase that turns sliders into a printable binary STL.

## Slide 2 — Problem and goal

- Hand-modelling a vase with a repeating wave is slow and imprecise.
- Goal: describe the vase with a few numbers, see it instantly, export a
  verified solid, not just a pretty picture.

## Slide 3 — Mathematics (one diagram, four formulas)

`getR(angle) = base · (1 + ribDepth · sin(ribCount · angle))`
`profile = smoothstep` between base and top radius
`belly = 1 + bulge·0.4·sin(πt)`
`radius = profile · waveScale · belly`, with `θ → θ + twist·t`

Punchline: the whole vase is four multiplied factors plus a clamp.

## Slide 4 — From surface to solid

Show the cross-section: outer wall, inner wall offset by `wall`, base disc,
cavity floor, rim annulus.
Numbers: 72 × 48 grid, 13,824 triangles, 20,736 edges, Euler check
`V − E + F = 2`.

## Slide 5 — Camera vs model

Quaternion orbit for the camera only. The exporter reads model-space
millimetres; rotating the view cannot change the file. Say it, then prove it in
the demo.

## Slide 6 — Validation

Two independent checks:

- in Java before writing: non-empty, finite, no degenerate facet, every edge
  used twice, positive volume;
- in Python after writing, from the file alone: 13,824 facets, 691,284 bytes,
  20,736 unique edges, 0 bad edges, volume 135,234.255 mm³, PASS.

## Slide 7 — Live demo

1. Start with defaults, point out the plan view (8 lobes).
2. Drag to orbit, scroll to zoom, press **Reset view**.
3. **Wave count → 0**: plan view becomes a circle, mesh becomes a smooth cone.
4. **Wave count → 14**, **Wave depth → 0.2**: shows the wave is parametric.
5. **Twist → 120**: ribs become helical, still smooth.
6. **Wall → 1.2**, then back to 2.5.
7. **Reset params**, then **Export STL** — status shows `Saved STL … 13824
   facets, 691284 bytes`.
8. Switch to the terminal and run the validator on the sample file: `PASS`.

## Slide 8 — Limits (say them out loud)

- No slicer import, no physical print yet.
- Widgets were driven from the app’s own test hook, not by a recorded human
  click session.
- Wall thickness is a horizontal offset.
- Tested only on Windows with Processing 4.5.7.

## Likely questions

| Question | Short answer |
| --- | --- |
| Why 72 points? | 5° steps, divisible by the rib counts we use, keeps 13,824 triangles light enough for real-time rebuild. |
| Why a closed solid instead of an open shell? | STL for printing should be manifold; an open surface cannot be sliced reliably. |
| Why quaternions instead of rotateX/rotateY? | No gimbal lock, and one matrix to apply; also it keeps the rotation out of the mesh data. |
| Why binary STL? | One third of the size of ASCII, exact float values, no parsing ambiguity. |
| How do you know it is watertight? | Every undirected edge appears exactly twice; checked in Java and again in Python from the file. |
| What is the volume for? | Sanity check of winding and scale: 135 cm³ is plausible for a 150 mm hollow vase. |
| What breaks first at extreme settings? | Very small top radius with a thick wall; interior radius is clamped to 0.3 mm. |

## Demo prep checklist

- `python tools\validate_stl.py docs\samples\vase-default.stl` printed once
  beforehand so the terminal is warm.
- App started with `--run` before the talk, window already at defaults.
- `docs/images/app-default.png` open as a fallback if the projector dislikes
  the live window.
