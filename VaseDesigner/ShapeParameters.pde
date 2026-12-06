// ShapeParameters -- the complete parameter set of the vase plus its validation rules.
//
// Every GUI change writes into one of these fields and calls bumpRevision(),
// so the rest of the program can rebuild the mesh exactly once per change.

final String[] BASE_SHAPES = {"Bulat", "Segitiga", "Kotak", "Heksagon"};
final int[] BASE_SIDES = {0, 3, 4, 6};

class ShapeParameters {
  int baseShape = 0;

  float baseRadiusMm = 55;
  float topRadiusMm = 38;
  float heightMm = 150;
  float wallThicknessMm = 2.5f;
  float bulge = 0.25f;
  int ribCount = 8;
  float ribDepth = 0.08f;
  float twistDegrees = 0;
  int radialSegments = 72;
  int heightSegments = 48;

  // Incremented on every change; the sketch rebuilds when it sees a new value.
  int revision = 0;

  // Reason of the last failed operation (export, validation).
  String lastError = "";

  void resetDefaults() {
    baseShape = 0;
    baseRadiusMm = 55;
    topRadiusMm = 38;
    heightMm = 150;
    wallThicknessMm = 2.5f;
    bulge = 0.25f;
    ribCount = 8;
    ribDepth = 0.08f;
    twistDegrees = 0;
    radialSegments = 72;
    heightSegments = 48;
    lastError = "";
    bumpRevision();
  }

  void copyFrom(ShapeParameters other) {
    baseShape = other.baseShape;
    baseRadiusMm = other.baseRadiusMm;
    topRadiusMm = other.topRadiusMm;
    heightMm = other.heightMm;
    wallThicknessMm = other.wallThicknessMm;
    bulge = other.bulge;
    ribCount = other.ribCount;
    ribDepth = other.ribDepth;
    twistDegrees = other.twistDegrees;
    radialSegments = other.radialSegments;
    heightSegments = other.heightSegments;
    bumpRevision();
  }

  void bumpRevision() {
    revision++;
  }

  // Hard limits of the model. The GUI sliders use narrower, "sensible" ranges,
  // but the model itself accepts (and documents) these wider limits.
  String validate() {
    ArrayList<String> problems = new ArrayList<String>();

    rangeCheck(problems, "baseShape", baseShape, 0, BASE_SHAPES.length - 1);
    rangeCheck(problems, "baseRadiusMm", baseRadiusMm, 0, 200);
    rangeCheck(problems, "topRadiusMm", topRadiusMm, 0, 200);
    rangeCheck(problems, "heightMm", heightMm, 0, 400);
    rangeCheck(problems, "wallThicknessMm", wallThicknessMm, 1, 10);
    rangeCheck(problems, "ribDepth", ribDepth, 0, 0.35f);
    rangeCheck(problems, "twistDegrees", twistDegrees, -360, 360);
    rangeCheck(problems, "radialSegments", radialSegments, 3, 512);
    rangeCheck(problems, "heightSegments", heightSegments, 8, 128);
    rangeCheck(problems, "ribCount", ribCount, 0, 32);
    rangeCheck(problems, "bulge", bulge, 0, 1);

    float minRadius = min(baseRadiusMm, topRadiusMm);
    if (minRadius <= wallThicknessMm + 1.0f) {
      problems.add("radius terkecil (" + nf(minRadius, 1, 2) + " mm) harus lebih besar dari wall + 1 mm");
    }
    if (heightMm <= wallThicknessMm + 2.0f) {
      problems.add("tinggi (" + nf(heightMm, 1, 2) + " mm) harus lebih besar dari wall + 2 mm");
    }
    StringBuilder text = new StringBuilder();
    for (int i = 0; i < problems.size(); i++) {
      if (i > 0) {
        text.append("; ");
      }
      text.append(problems.get(i));
    }
    return text.toString();
  }

  private void rangeCheck(ArrayList<String> problems, String label, float value, float lo, float hi) {
    if (!Float.isFinite(value) || value < lo || value > hi) {
      problems.add(label + " harus di antara " + nf(lo, 1, 2) + " dan " + nf(hi, 1, 2));
    }
  }
}
