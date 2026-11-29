// Triangle -- one facet in model space (millimetres, Z up).
// The camera quaternion is never applied to these coordinates.

class Triangle {
  PVector a, b, c;

  Triangle(PVector a, PVector b, PVector c) {
    this.a = a.copy();
    this.b = b.copy();
    this.c = c.copy();
  }

  // Unnormalised normal: its length is twice the triangle area.
  PVector rawNormal() {
    PVector ab = PVector.sub(b, a);
    PVector ac = PVector.sub(c, a);
    return ab.cross(ac);
  }

  PVector normal() {
    PVector n = rawNormal();
    if (n.magSq() < 1e-20f) {
      return new PVector(0, 0, 1);
    }
    return n.normalize();
  }

  boolean isDegenerate() {
    return rawNormal().magSq() < 1e-12f;
  }

  boolean isFinite() {
    return finite(a) && finite(b) && finite(c);
  }

  boolean finite(PVector v) {
    return !Float.isNaN(v.x) && !Float.isInfinite(v.x)
        && !Float.isNaN(v.y) && !Float.isInfinite(v.y)
        && !Float.isNaN(v.z) && !Float.isInfinite(v.z);
  }

  float[] vertices() {
    return new float[] {
      a.x, a.y, a.z,
      b.x, b.y, b.z,
      c.x, c.y, c.z
    };
  }
}
