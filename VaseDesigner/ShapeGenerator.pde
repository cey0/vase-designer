// ShapeGenerator -- the analytic description of the vase surface.
//
// Nothing in this class knows about the camera, the GUI or the mesh: it only
// maps (angle, height fraction) to a radius in millimetres.

class ShapeGenerator {
  ShapeParameters params;

  ShapeGenerator(ShapeParameters params) {
    this.params = params;
  }

  // Sinusoidal rib modulation of the radius. ribDepth is relative (0.08 = 8 %).
  float waveFactor(float angle) {
    if (params.ribCount > 0 && params.ribDepth > 0) {
      return params.ribDepth * sin(params.ribCount * angle);
    }
    return 0;
  }

  // Radius of the polar outline at the given angle (metres -> millimetres, no scaling).
  float getR(float angle) {
    if (params.baseShape != 0) {
      return params.baseRadiusMm * polygonScale(angle);
    }
    float wave = waveFactor(angle);
    return max(1.5f, params.baseRadiusMm * (1 + wave));
  }

  // Ray intersection with a regular polygon whose first corner is at angle zero.
  float polygonScale(float angle) {
    float sector = TWO_PI / BASE_SIDES[params.baseShape];
    float halfSector = sector * 0.5f;
    float fromEdgeNormal = angle - floor(angle / sector) * sector - halfSector;
    return cos(halfSector) / cos(fromEdgeNormal);
  }

  // Radius of the outer surface at angle theta and height fraction t (0 = base, 1 = lip).
  float radiusAt(float theta, float t) {
    float angle = theta + twistAt(t);
    float smooth = t * t * (3 - 2 * t);
    float waveScale;
    if (params.baseShape == 0) {
      waveScale = getR(angle) / max(0.001f, params.baseRadiusMm);
    } else {
      // Keep the corners from base to lip. Fade in the ribs above the flat base.
      waveScale = polygonScale(angle) * (1 + smooth * waveFactor(angle));
    }
    float profile = lerp(params.baseRadiusMm, params.topRadiusMm, smooth);
    float belly = 1 + params.bulge * 0.40f * sin(PI * t);
    return max(1.5f, profile * waveScale * belly);
  }

  float twistAt(float t) {
    return radians(params.twistDegrees) * t;
  }

  // Sample in the polygon's local frame so twisting never skips its corners.
  float sampleAngle(float angle, float t) {
    return params.baseShape == 0 ? angle : angle - twistAt(t);
  }

  // Outer radius evaluated at a height above the base, expressed in millimetres.
  float radiusAtHeight(float theta, float zMm) {
    float t = constrain(zMm / max(0.001f, params.heightMm), 0, 1);
    return radiusAt(theta, t);
  }

  // The polar outline: radialSegments points (72 by default), 5 degrees apart.
  ArrayList<PVector> outline2D() {
    return outline2D(params.radialSegments);
  }

  ArrayList<PVector> outline2D(int segments) {
    ArrayList<PVector> points = new ArrayList<PVector>();
    int count = max(3, segments);
    for (int i = 0; i < count; i++) {
      float theta = i * TWO_PI / count;
      float r = getR(theta);
      points.add(new PVector(r * cos(theta), r * sin(theta), 0));
    }
    return points;
  }

  // Angle step used by the outline, in radians (5 degrees at the default 72 points).
  float angleStep() {
    return TWO_PI / max(3, params.radialSegments);
  }

  // Largest outline radius, used to fit the top view into its inset.
  float maxOutlineRadius() {
    float best = 0;
    int count = max(3, params.radialSegments);
    for (int i = 0; i < count; i++) {
      best = max(best, getR(i * TWO_PI / count));
    }
    return best;
  }
}
