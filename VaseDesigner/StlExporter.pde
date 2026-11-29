// StlExporter -- validates the mesh and writes a binary STL file.
//
// Layout of a binary STL: 80 byte header, uint32 facet count (little endian),
// then 50 bytes per facet: 3 floats normal + 9 floats vertices + uint16 attribute.
// Coordinates are millimetres, Z up, origin at the centre of the base.

import java.io.BufferedOutputStream;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.StandardCopyOption;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

class StlExporter {
  PApplet app;
  ShapeParameters params;

  String lastError = "";
  String lastPath = "";
  long lastByteSize = 0;
  int lastFacetCount = 0;

  StlExporter(PApplet app, ShapeParameters params) {
    this.app = app;
    this.params = params;
  }

  File exportDirectory() {
    return new File(app.sketchPath("exports"));
  }

  // Validates first, writes to a .tmp file, then renames it into place.
  boolean export(TriangleSoup soup) {
    return export(soup, exportDirectory());
  }

  boolean export(TriangleSoup soup, File dir) {
    lastError = "";
    lastPath = "";
    lastByteSize = 0;
    lastFacetCount = 0;

    String problem = soup.validate();
    if (problem.length() > 0) {
      lastError = problem;
      return false;
    }
    if (!dir.exists() && !dir.mkdirs()) {
      lastError = "folder export tidak bisa dibuat: " + dir.getAbsolutePath();
      return false;
    }

    String fileName = "vase-" + timestamp() + ".stl";
    File tmp = new File(dir, fileName + ".tmp");
    File target = new File(dir, fileName);

    try {
      writeBinary(tmp, soup);
      if (target.exists() && !target.delete()) {
        throw new IOException("file lama tidak bisa dihapus: " + target.getName());
      }
      try {
        Files.move(tmp.toPath(), target.toPath(), StandardCopyOption.REPLACE_EXISTING);
      } catch (Exception moveFailure) {
        throw new IOException("gagal memindahkan file sementara: " + moveFailure.getMessage());
      }
    }
    catch (Exception failure) {
      lastError = (failure.getMessage() == null) ? failure.toString() : failure.getMessage();
      if (tmp.exists()) {
        tmp.delete();
      }
      return false;
    }

    lastPath = target.getAbsolutePath();
    lastByteSize = target.length();
    lastFacetCount = soup.size();
    return true;
  }

  private String timestamp() {
    return new SimpleDateFormat("yyyyMMdd-HHmmss-SSS", Locale.US).format(new Date());
  }

  private void writeBinary(File file, TriangleSoup soup) throws IOException {
    FileOutputStream fileStream = new FileOutputStream(file);
    BufferedOutputStream out = new BufferedOutputStream(fileStream, 1 << 16);
    try {
      byte[] header = new byte[80];
      byte[] tag = ("VaseDesigner binary STL " + timestamp() + " Z-up mm").getBytes("US-ASCII");
      System.arraycopy(tag, 0, header, 0, Math.min(tag.length, 79));
      out.write(header);

      writeUInt32LE(out, soup.size());

      byte[] facet = new byte[50];
      for (Triangle t : soup.triangles) {
        PVector n = t.normal();
        putFloat(facet, 0, n.x);
        putFloat(facet, 4, n.y);
        putFloat(facet, 8, n.z);
        putFloat(facet, 12, t.a.x);
        putFloat(facet, 16, t.a.y);
        putFloat(facet, 20, t.a.z);
        putFloat(facet, 24, t.b.x);
        putFloat(facet, 28, t.b.y);
        putFloat(facet, 32, t.b.z);
        putFloat(facet, 36, t.c.x);
        putFloat(facet, 40, t.c.y);
        putFloat(facet, 44, t.c.z);
        facet[48] = 0;
        facet[49] = 0;
        out.write(facet);
      }
      out.flush();
    }
    finally {
      out.close();
    }
  }

  private void putFloat(byte[] buffer, int offset, float value) {
    int bits = Float.floatToIntBits(value);
    buffer[offset] = (byte) (bits & 0xFF);
    buffer[offset + 1] = (byte) ((bits >>> 8) & 0xFF);
    buffer[offset + 2] = (byte) ((bits >>> 16) & 0xFF);
    buffer[offset + 3] = (byte) ((bits >>> 24) & 0xFF);
  }

  private void writeUInt32LE(BufferedOutputStream out, int value) throws IOException {
    out.write(value & 0xFF);
    out.write((value >>> 8) & 0xFF);
    out.write((value >>> 16) & 0xFF);
    out.write((value >>> 24) & 0xFF);
  }

  // Size the file must have for the given facet count.
  long expectedBytes(int facets) {
    return 84L + 50L * facets;
  }
}
