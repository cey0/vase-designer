# Mathematics

Everything here works in millimetres in model space: `x`/`y` are the
horizontal plane, `z` is up, the origin is the centre of the base.
No camera rotation is ever applied to these numbers.

## 1. Polar outline — 72 points, 5° apart

```
angleStep = 2π / 72 = 0.0872665 rad = 5°
theta_i   = i · angleStep,        i = 0 … 71
x_i = getR(theta_i) · cos(theta_i)
y_i = getR(theta_i) · sin(theta_i)
z_i = 0
```

`outline2D()` returns exactly 72 points at the default `radialSegments = 72`.
The same count is used by the mesh, so the plan view and the 3D model always
agree.

## 2. `getR(angle)` — the sinusoidal wave

```
wave = 0
if (ribCount > 0 && ribDepth > 0)
    wave = ribDepth · sin(ribCount · angle)

r(angle) = max(1.5, baseRadiusMm · (1 + wave))
```

- `ribDepth` is **relative**: 0.08 means ±8 % of the base radius.
- `ribCount` must be an integer so the outline closes cleanly at 360°:
  with 8 ribs and 72 points there are exactly 9 points per lobe.
- With `ribCount = 0` (or `ribDepth = 0`) the outline is a perfect circle of
  radius `baseRadiusMm`; the self test checks all 72 radii equal 55.0000 mm.
- The `max(1.5, …)` guard keeps the radius positive for extreme settings.

## 3. `radiusAt(theta, t)` — the vertical profile

`t = 0` at the base, `t = 1` at the lip; `z = heightMm · t`.

```
angle     = theta + radians(twistDegrees) · t
waveScale = getR(angle) / max(0.001, baseRadiusMm)
smooth    = t² · (3 − 2t)                 // smoothstep
profile   = lerp(baseRadiusMm, topRadiusMm, smooth)
belly     = 1 + bulge · 0.40 · sin(π · t)
radius    = max(1.5, profile · waveScale · belly)
```

Four independent ideas multiplied together:

1. **Profile** — smoothstep gives a soft S-curve from the base radius to the top
   radius. Its derivative is zero at both ends, so the wall meets the base and
   the rim without a crease.
2. **Wave** — `waveScale` reuses `getR`, so the ribs have the same relative
   depth at every height. A rib is vertical when `twistDegrees = 0`.
3. **Belly** — `sin(πt)` is 0 at both ends and 1 at mid-height, so the vase
   swells in the middle and the base and lip keep their nominal radii.
   `bulge = 0.25` gives at most `1 + 0.25·0.4 = 1.10`, i.e. +10 %.
4. **Clamp** — a floor of 1.5 mm keeps the mesh free of inverted triangles.

### Twist

`twistDegrees` rotates the *angular sampling* with height:

```
Δθ(z) = radians(twistDegrees) · z / heightMm
```

At `z = 0` the outline is unchanged; at the lip every point has rotated by
`twistDegrees`. The ribs therefore become helical. Because the rotation is
linear in `t`, a helical rib stays smooth (no kinks) and the mesh topology is
untouched — only vertex positions change, so the mesh remains watertight.

### Numbers at the defaults

base 55, top 38, height 150, wall 2.5, bulge 0.25, ribs 8 × 0.08, twist 0:

- base radius range: 50.60 … 59.40 mm
- lip radius range: 34.96 … 41.04 mm
- belly maximum factor: 1.10 at mid-height
- measured bounding box: **119.894 × 119.894 × 150.000 mm**

## 4. Hollow mesh

Two surfaces plus three joins:

| Part | z range | radius |
| --- | --- | --- |
| outer wall | 0 … height | `radiusAt(theta, t)` |
| inner wall | wall … height | `radiusAt(theta, z/height) − wall` |
| outer base disc | z = 0 | fan from the axis to the outer bottom ring |
| cavity floor | z = wall | fan from the axis to the inner bottom ring |
| rim annulus | z = height | quad strip between the two top rings |

The inner surface is displaced **horizontally**: `r_inner = r_outer − wall`.
That makes the wall exactly `wall` thick in the radial direction; measured
perpendicular to a steep wall it is slightly thinner (see
`docs/PRINTING.md`).

The inner rings are distributed over `z ∈ [wall, height]`, the same count as the
outer rings (48). The rim ring is shared by both surfaces at `z = height`, so
the two walls are stitched there.

### Triangle count

With `S = radialSegments = 72` and `R = heightSegments = 48`:

| Part | Formula | Triangles |
| --- | --- | --- |
| outer wall | (R−1) · S · 2 | 47 · 72 · 2 = 6 768 |
| inner wall | (R−1) · S · 2 | 47 · 72 · 2 = 6 768 |
| outer base disc | S | 72 |
| cavity floor | S | 72 |
| rim annulus | S · 2 | 144 |
| **total** | `4 · R · S` | **13 824** |

Each quad is split into two triangles, both walls are quads, the rim is a quad
strip, and the two discs are triangle fans around one centre vertex each.

Euler check: `V = 2·R·S + 2 = 6 914`, `E = 20 736`, `F = 13 824`,
`V − E + F = 2` — a closed genus-0 surface, i.e. a solid with one cavity open at
the top, exactly as intended.

### Winding

- Outer wall: `(i,j) → (i,j+1) → (i+1,j+1)` — counter-clockwise seen from
  outside, normal points away from the axis.
- Inner wall: reversed order, normal points into the cavity.
- Base disc: `(centre, outer[j+1], outer[j])` — normal −Z.
- Cavity floor: `(centre, inner[j], inner[j+1])` — normal +Z.
- Rim: `(outer[j], outer[j+1], inner[j+1])` — normal +Z.

The signed volume (`Σ a · (b × c) / 6`) is positive, which the exporter uses as
its "winding faces outwards" check.

## 5. Smooth preview normals

For the outer wall the normal is built from the radial direction and the local
slope of the profile:

```
u = (x, y) / |(x, y)|
slope = (r(i+1) − r(i−1)) / (z(i+1) − z(i−1))
n = normalize(u.x, u.y, −slope)
```

The inner wall uses `(−u.x, −u.y, +slope)`. This is a cheap analytic normal:
it follows the bulge and the ribs smoothly without averaging 13,824 face
normals every frame.

## 6. Camera quaternion (never touches the model)

```
q_drag = q_yaw ⊗ q_pitch
q      = normalize(q_drag ⊗ q)
R      = rotation matrix of q
```

`q_yaw` is 0.006 rad per horizontal pixel about the screen Y axis, `q_pitch`
0.006 rad per vertical pixel about the screen X axis. Applied with
`applyMatrix(R)` on the view stack only. The STL writer reads
`TriangleSoup.triangles`, which contains millimetre model coordinates and is
completely unaware of the camera.
