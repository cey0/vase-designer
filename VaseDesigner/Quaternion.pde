// Quaternion -- unit quaternion with the few operations the camera needs.
// It rotates the camera only; mesh building and STL export never touch it.

class Quaternion {
  float w, x, y, z;

  Quaternion() {
    w = 1;
    x = 0;
    y = 0;
    z = 0;
  }

  Quaternion(float w, float x, float y, float z) {
    this.w = w;
    this.x = x;
    this.y = y;
    this.z = z;
  }

 // Builds a new quaternion for a rotation of `angle` radians around `axis`.
  Quaternion fromAxisAngle(PVector axis, float angle) {
    PVector a = axis.copy();
    if (a.magSq() < 1e-20f) {
      return new Quaternion();
    }
    a.normalize();
    float half = angle * 0.5f;
    float s = sin(half);
    return new Quaternion(cos(half), a.x * s, a.y * s, a.z * s);
  }

  Quaternion copy() {
    return new Quaternion(w, x, y, z);
  }

  // Hamilton product: this * q.
  Quaternion multiply(Quaternion q) {
    return new Quaternion(
      w * q.w - x * q.x - y * q.y - z * q.z,
      w * q.x + x * q.w + y * q.z - z * q.y,
      w * q.y - x * q.z + y * q.w + z * q.x,
      w * q.z + x * q.y - y * q.x + z * q.w
    );
  }

  Quaternion normalized() {
    float n = sqrt(w * w + x * x + y * y + z * z);
    if (n < 1e-9f) {
      return new Quaternion();
    }
    return new Quaternion(w / n, x / n, y / n, z / n);
  }

  float norm() {
    return sqrt(w * w + x * x + y * y + z * z);
  }

  // Row-major 4x4 rotation matrix, ready for applyMatrix(...).
  float[] toMatrix() {
    Quaternion q = normalized();
    float xx = q.x * q.x, yy = q.y * q.y, zz = q.z * q.z;
    float xy = q.x * q.y, xz = q.x * q.z, yz = q.y * q.z;
    float wx = q.w * q.x, wy = q.w * q.y, wz = q.w * q.z;

    return new float[] {
      1 - 2 * (yy + zz), 2 * (xy - wz),     2 * (xz + wy),     0,
      2 * (xy + wz),     1 - 2 * (xx + zz), 2 * (yz - wx),     0,
      2 * (xz - wy),     2 * (yz + wx),     1 - 2 * (xx + yy), 0,
      0,                 0,                 0,                 1
    };
  }

  boolean isIdentity() {
    return abs(w - 1) < 1e-6f && abs(x) < 1e-6f && abs(y) < 1e-6f && abs(z) < 1e-6f;
  }
}
