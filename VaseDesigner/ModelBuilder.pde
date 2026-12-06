// ModelBuilder -- turns the analytic surface into a closed, watertight triangle mesh.
//
// Topology (defaults: radialSegments = 72, heightSegments = 48):
//   48 outer rings x 72 vertices, 48 inner rings x 72 vertices, 2 centre vertices.
//   outer wall  47 * 72 * 2 = 6768 triangles
//   inner wall  47 * 72 * 2 = 6768 triangles
//   base disc            72 triangles (normal -Z)
//   cavity floor         72 triangles (normal +Z)
//   rim annulus  72 * 2 = 144 triangles
//   total                13824 triangles, 6914 vertices, 20736 unique edges

class ModelBuilder {
  ShapeParameters params;
  ShapeGenerator generator;

  TriangleSoup soup = new TriangleSoup();
  PVector[][] outerRings;
  PVector[][] innerRings;
  PVector outerCenter;
  PVector innerCenter;

  int ringCount = 0;
  int segmentCount = 0;

  ModelBuilder(ShapeParameters params, ShapeGenerator generator) {
    this.params = params;
    this.generator = generator;
  }

  void rebuild() {
    soup.clear();
    segmentCount = constrain(params.radialSegments, 3, 512);
    int sides = BASE_SIDES[params.baseShape];
    if (sides > 0) {
      segmentCount = min(512 / sides, (segmentCount + sides - 1) / sides) * sides;
    }
    ringCount = constrain(params.heightSegments, 2, 128);
    buildVertices();
    buildTriangles();
  }

  void buildVertices() {
    outerRings = new PVector[ringCount][segmentCount];
    innerRings = new PVector[ringCount][segmentCount];

    float height = params.heightMm;
    float wall = params.wallThicknessMm;

    for (int i = 0; i < ringCount; i++) {
      float t = (ringCount > 1) ? i / (float) (ringCount - 1) : 0;
      float z = height * t;
      // The cavity starts one wall thickness above the base and reaches the lip.
      float zInner = wall + (height - wall) * t;
      float tInner = zInner / max(0.001f, height);

      for (int j = 0; j < segmentCount; j++) {
        float theta = j * TWO_PI / segmentCount;

        float outerAngle = generator.sampleAngle(theta, t);
        float rOuter = generator.radiusAt(outerAngle, t);
        outerRings[i][j] = new PVector(rOuter * cos(outerAngle), rOuter * sin(outerAngle), z);

        // Inner radius = outer radius at the same height minus the wall thickness.
        float innerAngle = generator.sampleAngle(theta, tInner);
        float rOuterSameZ = generator.radiusAt(innerAngle, tInner);
        float rInner = max(0.3f, rOuterSameZ - wall);
        innerRings[i][j] = new PVector(rInner * cos(innerAngle), rInner * sin(innerAngle), zInner);
      }
    }

    outerCenter = new PVector(0, 0, 0);
    innerCenter = new PVector(0, 0, wall);
  }

  void buildTriangles() {
    int last = ringCount - 1;

    for (int i = 0; i < last; i++) {
      for (int j = 0; j < segmentCount; j++) {
        int k = (j + 1) % segmentCount;
        // Outer wall: CCW seen from outside.
        soup.add(outerRings[i][j], outerRings[i][k], outerRings[i + 1][k]);
        soup.add(outerRings[i][j], outerRings[i + 1][k], outerRings[i + 1][j]);
        // Inner wall: reversed, so the normals face the cavity.
        soup.add(innerRings[i][j], innerRings[i + 1][k], innerRings[i][k]);
        soup.add(innerRings[i][j], innerRings[i + 1][j], innerRings[i + 1][k]);
      }
    }

    for (int j = 0; j < segmentCount; j++) {
      int k = (j + 1) % segmentCount;
      // Base disc facing down.
      soup.add(outerCenter, outerRings[0][k], outerRings[0][j]);
      // Cavity floor facing up.
      soup.add(innerCenter, innerRings[0][j], innerRings[0][k]);
      // Rim annulus joining the outer and inner top rings.
      soup.add(outerRings[last][j], outerRings[last][k], innerRings[last][k]);
      soup.add(outerRings[last][j], innerRings[last][k], innerRings[last][j]);
    }
  }

  int triangleCount() {
    return soup.size();
  }

  String validationMessage() {
    return soup.validate();
  }

  int uniqueEdgeCount() {
    return soup.edgeCounts().size();
  }

  int badEdgeCount() {
    return soup.badEdgeCount();
  }

  int degenerateCount() {
    return soup.degenerateCount();
  }

  double volumeMm3() {
    return soup.signedVolume();
  }

  // Outer radius of a ring vertex, used for the smooth preview normals.
  float ringRadius(int i, int j) {
    PVector v = outerRings[i][j];
    return sqrt(v.x * v.x + v.y * v.y);
  }
}
