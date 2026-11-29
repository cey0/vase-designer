// TriangleSoup -- an unordered list of triangles plus the mesh checks used
// before an STL file is written.
//
// Edge tests key vertices by their exact float bits, so two vertices are only
// considered the same when they really are the same value (shared array slots).

class TriangleSoup {
  ArrayList<Triangle> triangles = new ArrayList<Triangle>();

  void add(PVector a, PVector b, PVector c) {
    triangles.add(new Triangle(a, b, c));
  }

  void clear() {
    triangles.clear();
  }

  int size() {
    return triangles.size();
  }

  // Bounding box of the whole soup: {minX, minY, minZ, maxX, maxY, maxZ}.
  float[] bounds() {
    float[] b = {Float.MAX_VALUE, Float.MAX_VALUE, Float.MAX_VALUE,
                 -Float.MAX_VALUE, -Float.MAX_VALUE, -Float.MAX_VALUE};
    for (Triangle t : triangles) {
      expand(b, t.a);
      expand(b, t.b);
      expand(b, t.c);
    }
    return b;
  }

  private void expand(float[] b, PVector v) {
    b[0] = min(b[0], v.x);
    b[1] = min(b[1], v.y);
    b[2] = min(b[2], v.z);
    b[3] = max(b[3], v.x);
    b[4] = max(b[4], v.y);
    b[5] = max(b[5], v.z);
  }

  // Counts how often each undirected edge is used.
  HashMap<String, Integer> edgeCounts() {
    HashMap<String, Integer> counts = new HashMap<String, Integer>();
    for (Triangle t : triangles) {
      countEdge(counts, t.a, t.b);
      countEdge(counts, t.b, t.c);
      countEdge(counts, t.c, t.a);
    }
    return counts;
  }

  private void countEdge(HashMap<String, Integer> counts, PVector p, PVector q) {
    String kp = vertexKey(p);
    String kq = vertexKey(q);
    String key = (kp.compareTo(kq) <= 0) ? kp + "|" + kq : kq + "|" + kp;
    Integer previous = counts.get(key);
    counts.put(key, previous == null ? 1 : previous + 1);
  }

  private String vertexKey(PVector v) {
    // "+ 0.0f" folds -0.0f into 0.0f so the same point always gets the same key.
    return Float.floatToIntBits(v.x + 0.0f) + ":" +
           Float.floatToIntBits(v.y + 0.0f) + ":" +
           Float.floatToIntBits(v.z + 0.0f);
  }

  int badEdgeCount() {
    int bad = 0;
    for (Integer count : edgeCounts().values()) {
      if (count.intValue() != 2) {
        bad++;
      }
    }
    return bad;
  }

  // Signed volume in mm^3 (divergence theorem). Positive means outward winding.
  double signedVolume() {
    double volume = 0;
    for (Triangle t : triangles) {
      volume += (
        (double) t.a.x * ((double) t.b.y * t.c.z - (double) t.b.z * t.c.y)
        - (double) t.a.y * ((double) t.b.x * t.c.z - (double) t.b.z * t.c.x)
        + (double) t.a.z * ((double) t.b.x * t.c.y - (double) t.b.y * t.c.x)
      ) / 6.0;
    }
    return volume;
  }

  int degenerateCount() {
    int bad = 0;
    for (Triangle t : triangles) {
      if (t.isDegenerate()) {
        bad++;
      }
    }
    return bad;
  }

  // Returns an empty string when the mesh may be exported, otherwise the reason.
  String validate() {
    if (triangles.isEmpty()) {
      return "mesh kosong";
    }
    for (Triangle t : triangles) {
      if (!t.isFinite()) {
        return "koordinat mesh tidak finite";
      }
    }
    int degenerate = degenerateCount();
    if (degenerate > 0) {
      return degenerate + " facet degenerate";
    }
    HashMap<String, Integer> counts = edgeCounts();
    int bad = 0;
    for (Integer count : counts.values()) {
      if (count.intValue() != 2) {
        bad++;
      }
    }
    if (bad > 0) {
      return "mesh tidak watertight: " + bad + " edge tidak dipakai tepat 2 segitiga";
    }
    double volume = signedVolume();
    if (!(volume > 0)) {
      return "volume tidak positif (" + nf((float) volume, 1, 3) + " mm^3), winding menghadap ke dalam";
    }
    return "";
  }
}
