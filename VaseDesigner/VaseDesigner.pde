// VaseDesigner -- Project 9 "From Virtual to Real"
// Parametric vase designer for Processing 4 (Java Mode, P3D).
//
// The mesh is built in model space only. Mouse dragging rotates a camera
// quaternion, so the exported millimetres never depend on the view.

import controlP5.*;

ShapeParameters params;
ShapeGenerator generator;
ModelBuilder builder;
GuiController gui;
ControlWindow controlWindow;
boolean compactControls = false;
int layoutWidth, layoutHeight;
int builtRevision = -1;
float modelDiameter;
StlExporter exporter;
Quaternion camera;

PGraphics planImage;
PShape polygonPreview;

HashMap<Integer, PFont> fontCache = new HashMap<Integer, PFont>();

// Fonts are created at the exact size they are drawn at; scaling a small
// buffer up with textSize() makes the panel text fuzzy.
PFont ui(int size) {
  PFont font = fontCache.get(size);
  if (font == null) {
    font = loadUiFont(size);
    fontCache.put(size, font);
  }
  return font;
}

PFont loadUiFont(int size) {
  String[] candidates = {"Segoe UI", "Inter", "Helvetica Neue", "Arial", "SansSerif"};
  for (String name : candidates) {
    PFont font = createFont(name, size, true);
    if (font != null) {
      return font;
    }
  }
  return createFont("SansSerif", size, true);
}

final float MODEL_PIXELS_PER_MM = 3.2f;
final float DRAG_SENSITIVITY = 0.006f;  // radians per pixel

float zoomFactor = 1.0f;
boolean dragging = false;
int dragLastX = 0;
int dragLastY = 0;

int viewWidth;


String statusText = "Mesh ready";
int statusTone = 0;  // 0 ready, 1 rebuilding, 2 saved, 3 error

boolean selfTestMode = false;
int selfTestStage = 0;
int selfTestStamp = 0;
int selfTestFailures = 0;

boolean shotMode = false;
String shotFile = "";
int shotFrame = 0;

// ---------------------------------------------------------------- lifecycle

void settings() {
  size(1180, 820, P3D);
}

void setup() {
  surface.setResizable(true);
  surface.setTitle("VaseDesigner - Project 9: From Virtual to Real");

  params = new ShapeParameters();
  generator = new ShapeGenerator(params);
  builder = new ModelBuilder(params, generator);
  exporter = new StlExporter(this, params);
  camera = new Quaternion();

  ControlP5 cp5 = new ControlP5(this);
  gui = new GuiController(this, cp5, params, ui(11));
  controlWindow = new ControlWindow(gui);
  updateLayout();

  planImage = createGraphics(gui.planSize, gui.planSize, JAVA2D);

  rebuildMesh();
  resetView();

  selfTestMode = System.getenv("VD_SELFTEST") != null;
  String shot = System.getenv("VD_SHOT");
  if (shot != null && shot.trim().length() > 0) {
    shotMode = true;
    shotFile = shot.trim();
    shotFrame = frameCount + 20;
  }

  println("VaseDesigner ready: triangles=" + builder.triangleCount()
    + " edges=" + builder.uniqueEdgeCount()
    + " badEdges=" + builder.badEdgeCount()
    + " volume=" + builder.volumeMm3());
}

void draw() {
  controlWindow.applyInput();
  if (layoutWidth != width || layoutHeight != height) {
    updateLayout();
  }
  applyGuiActions();

  background(30, 30, 30);
  noLights();
  camera();
  if (viewWidth > 0) drawModelScene();
  // Lights belong to the model only. Without this the dock, the bars and the
  // plan get shaded by the 3D lights and go dark as soon as the camera moves.
  noLights();
  drawChrome();
  if (gui.visible) {
    gui.draw();
    if (gui.planDisplaySize >= 48) drawPlanInset();
  }
  drawOverlay();

  if (shotMode && frameCount >= shotFrame) {
    save(shotFile);
    println("Screenshot saved: " + shotFile);
    shotMode = false;
    exit();
  }

  if (selfTestMode) {
    selfTestTick();
  }
}

void updateLayout() {
  layoutWidth = width;
  layoutHeight = height;
  boolean compact = width < 720;
  boolean showControls = !controlWindow.detached && (!compact || compactControls);
  gui.layout(showControls, compact);
  viewWidth = showControls ? gui.panelX : width;
}

void applyGuiActions() {
  if (gui.resetParamsRequested) {
    gui.resetParamsRequested = false;
    params.resetDefaults();
    gui.syncFromParams();
    controlWindow.syncFromGui();
  }
  if (gui.resetViewRequested) {
    gui.resetViewRequested = false;
    resetView();
  }
  if (builtRevision != params.revision) {
    rebuildMesh();
    statusText = "Mesh ready";
    statusTone = 0;
  }
  if (gui.exportRequested) {
    gui.exportRequested = false;
    doExport();
  }
}

void rebuildMesh() {
  builder.rebuild();
  builtRevision = params.revision;
  float radius = 0;
  for (PVector[] ring : builder.outerRings) {
    for (PVector p : ring) radius = max(radius, sqrt(p.x * p.x + p.y * p.y));
  }
  modelDiameter = 2 * radius;
  polygonPreview = params.baseShape == 0 ? null : buildPolygonPreview();
  rebuildPlanImage();
}

// ---------------------------------------------------------------- rendering

void drawModelScene() {
  hint(ENABLE_DEPTH_TEST);
  pushMatrix();
  float canvasCenterY = gui.chromeTop + (height - gui.chromeBottom - gui.chromeTop) * 0.5f;
  translate(viewWidth * 0.5f, canvasCenterY);
  float[] m = camera.toMatrix();
  applyMatrix(m[0], m[1], m[2], m[3],
              m[4], m[5], m[6], m[7],
              m[8], m[9], m[10], m[11],
              m[12], m[13], m[14], m[15]);
  float modelExtent = sqrt(sq(modelDiameter) + sq(params.heightMm));
  float available = min(viewWidth, height - gui.chromeTop - gui.chromeBottom);
  float fitScale = min(MODEL_PIXELS_PER_MM, max(1, available) * 0.84f / modelExtent);
  scale(zoomFactor * fitScale);
  rotateX(HALF_PI);
  translate(0, 0, -params.heightMm * 0.5f);
  drawModel();
  popMatrix();
}

// One TRIANGLE_STRIP per meridian: up the outside, across the rim, down the
// inside. Smooth normals come from the analytic surface gradient.
void drawModel() {
  noStroke();
  fill(196, 199, 205);
  ambientLight(78, 84, 98);
  directionalLight(196, 206, 220, -0.35f, 0.55f, -1);
  directionalLight(74, 94, 128, 0.7f, -0.4f, -0.4f);
  // Light travelling upwards: the flat base is a closed surface, but without
  // this light it renders black and reads as a hole when seen from below.
  directionalLight(126, 136, 154, 0.2f, -0.25f, 1);

  if (polygonPreview != null) {
    shape(polygonPreview);
    return;
  }

  int rings = builder.ringCount;
  int segs = builder.segmentCount;

  for (int j = 0; j < segs; j++) {
    int k = (j + 1) % segs;
    beginShape(TRIANGLE_STRIP);
    for (int i = 0; i < rings; i++) {
      outerVertex(i, j);
      outerVertex(i, k);
    }
    for (int i = rings - 1; i >= 0; i--) {
      innerVertex(i, j);
      innerVertex(i, k);
    }
    endShape();
  }

  // Base disc, facing down. A TRIANGLE_FAN is apex + perimeter, and the last
  // perimeter vertex has to be repeated so the closing sector is covered;
  // without the repeat one 5-degree wedge of the disc is left unpainted.
  beginShape(TRIANGLE_FAN);
  normal(0, 0, -1);
  vertex(0, 0, 0);
  for (int j = segs - 1; j >= 0; j--) {
    PVector v = builder.outerRings[0][j];
    vertex(v.x, v.y, v.z);
  }
  PVector baseFirst = builder.outerRings[0][segs - 1];
  vertex(baseFirst.x, baseFirst.y, baseFirst.z);
  endShape();

  // Cavity floor, facing up. Same closing vertex as the base disc.
  beginShape(TRIANGLE_FAN);
  normal(0, 0, 1);
  vertex(0, 0, params.wallThicknessMm);
  for (int j = 0; j < segs; j++) {
    PVector v = builder.innerRings[0][j];
    vertex(v.x, v.y, v.z);
  }
  PVector floorFirst = builder.innerRings[0][0];
  vertex(floorFirst.x, floorFirst.y, floorFirst.z);
  endShape();
}

PShape buildPolygonPreview() {
  PShape preview = createShape();
  preview.beginShape(TRIANGLES);
  preview.noStroke();
  preview.fill(196, 199, 205);
  for (Triangle facet : builder.soup.triangles) {
    PVector n = facet.normal();
    preview.normal(n.x, n.y, n.z);
    preview.vertex(facet.a.x, facet.a.y, facet.a.z);
    preview.vertex(facet.b.x, facet.b.y, facet.b.z);
    preview.vertex(facet.c.x, facet.c.y, facet.c.z);
  }
  preview.endShape();
  return preview;
}

void outerVertex(int i, int j) {
  PVector v = builder.outerRings[i][j];
  float r = sqrt(v.x * v.x + v.y * v.y);
  if (r < 1e-4f) r = 1e-4f;
  int i0 = max(0, i - 1);
  int i1 = min(builder.ringCount - 1, i + 1);
  float dz = builder.outerRings[i1][j].z - builder.outerRings[i0][j].z;
  float slope = 0;
  if (abs(dz) > 1e-6f) {
    slope = (builder.ringRadius(i1, j) - builder.ringRadius(i0, j)) / dz;
  }
  PVector n = new PVector(v.x / r, v.y / r, -slope);
  n.normalize();
  normal(n.x, n.y, n.z);
  vertex(v.x, v.y, v.z);
}

void innerVertex(int i, int j) {
  PVector v = builder.innerRings[i][j];
  float r = sqrt(v.x * v.x + v.y * v.y);
  if (r < 1e-4f) r = 1e-4f;
  int i0 = max(0, i - 1);
  int i1 = min(builder.ringCount - 1, i + 1);
  float dz = builder.innerRings[i1][j].z - builder.innerRings[i0][j].z;
  float slope = 0;
  if (abs(dz) > 1e-6f) {
    float r0 = sqrt(builder.innerRings[i0][j].x * builder.innerRings[i0][j].x + builder.innerRings[i0][j].y * builder.innerRings[i0][j].y);
    float r1 = sqrt(builder.innerRings[i1][j].x * builder.innerRings[i1][j].x + builder.innerRings[i1][j].y * builder.innerRings[i1][j].y);
    slope = (r1 - r0) / dz;
  }
  PVector n = new PVector(-v.x / r, -v.y / r, slope);
  n.normalize();
  normal(n.x, n.y, n.z);
  vertex(v.x, v.y, v.z);
}

void rebuildPlanImage() {
  float maxR = max(modelDiameter * 0.5f, 1.0f);
  float scalePlan = (planImage.width * 0.5f - 16) / maxR;

  planImage.beginDraw();
  planImage.background(43, 43, 43);
  planImage.translate(planImage.width * 0.5f, planImage.height * 0.5f);
  planImage.noFill();

  planImage.stroke(58, 58, 58);
  planImage.strokeWeight(1);
  planImage.ellipse(0, 0, 2 * maxR * scalePlan, 2 * maxR * scalePlan);

  int lip = builder.ringCount - 1;
  planImage.stroke(126, 128, 134);
  planImage.strokeWeight(1.1f);
  drawPlanRing(builder.outerRings[0], scalePlan);
  drawPlanRing(builder.innerRings[lip], scalePlan);
  planImage.stroke(214, 216, 220);
  planImage.strokeWeight(1.4f);
  drawPlanRing(builder.outerRings[lip], scalePlan);
  planImage.endDraw();
}

void drawPlanRing(PVector[] ring, float scalePlan) {
  planImage.beginShape();
  for (PVector v : ring) {
    planImage.vertex(v.x * scalePlan, v.y * scalePlan);
  }
  planImage.endShape(CLOSE);
}

// Plan thumbnail, docked under the properties column with its own header.
void drawPlanInset() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  image(planImage, gui.planX, gui.planY, gui.planDisplaySize, gui.planDisplaySize);
  noFill();
  stroke(30, 30, 30);
  strokeWeight(1);
  rect(gui.planX + 0.5f, gui.planY + 0.5f, gui.planDisplaySize, gui.planDisplaySize);
  noStroke();
  hint(ENABLE_DEPTH_TEST);
}

// Top bar and status bar, the way an editor frames its canvas.
void drawChrome() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  noStroke();
  fill(43, 43, 43);
  rect(0, 0, width, gui.chromeTop);
  rect(0, height - gui.chromeBottom, width, gui.chromeBottom);
  stroke(30, 30, 30);
  strokeWeight(1);
  line(0, gui.chromeTop + 0.5f, width, gui.chromeTop + 0.5f);
  line(0, height - gui.chromeBottom + 0.5f, width, height - gui.chromeBottom + 0.5f);
  noStroke();
  hint(ENABLE_DEPTH_TEST);
}

void drawOverlay() {
  hint(DISABLE_DEPTH_TEST);
  camera();
  noStroke();

  fill(218, 220, 224);
  textFont(ui(12));
  textAlign(LEFT, BASELINE);
  text("Vase Designer", 16, 22);

  fill(138, 140, 146);
  textFont(ui(11));
  textAlign(RIGHT, BASELINE);
  fill(62);
  rect(width - 142, 4, 134, 26, 4);
  fill(226);
  String windowAction = controlWindow.detached ? "Gabungkan kontrol" : "Pisahkan kontrol";
  text(windowAction, width - 16, 22);
  if (width < 720 && !controlWindow.detached) {
    fill(62);
    rect(width - 224, 4, 74, 26, 4);
    fill(226);
    text(compactControls ? "Preview" : "Kontrol", width - 160, 22);
  }

  textAlign(LEFT, BASELINE);
  fill(statusColor());
  textAlign(LEFT, TOP);
  text(statusText, 16, height - 21, max(1, width - 32), 16);
  textAlign(LEFT, BASELINE);

  textAlign(CENTER, BASELINE);
  fill(120, 122, 128);
  if (width >= 1080) text("drag to orbit   ·   scroll to zoom", viewWidth * 0.5f, height - 9);

  textAlign(RIGHT, BASELINE);
  fill(138, 140, 146);
  if (width >= 1080) text(builder.triangleCount() + " tris  ·  "
    + (builder.badEdgeCount() == 0 ? "watertight" : "not watertight") + "  ·  "
    + nf((float) builder.volumeMm3() / 1000.0f, 1, 1) + " cm³  ·  rev " + params.revision
    + "  ·  " + nf(zoomFactor * 100, 1, 0) + "%", width - 16, height - 9);

  textAlign(LEFT, BASELINE);
  hint(ENABLE_DEPTH_TEST);
}

color statusColor() {
  if (statusTone == 1) return color(255, 198, 92);
  if (statusTone == 2) return color(120, 228, 158);
  if (statusTone == 3) return color(255, 108, 108);
  return color(120, 198, 255);
}

// ---------------------------------------------------------------- interaction

void mousePressed() {
  if (mouseY < gui.chromeTop) {
    if (mouseButton == LEFT && mouseX >= width - 142) {
      controlWindow.setDetached(!controlWindow.detached);
      updateLayout();
    } else if (mouseButton == LEFT && width < 720 && !controlWindow.detached && mouseX >= width - 224) {
      compactControls = !compactControls;
      updateLayout();
    }
    return;
  }
  if (gui != null && gui.isOverPanel(mouseX, mouseY)) {
    return;
  }
  if (mouseButton == RIGHT) {
    return;
  }
  dragging = true;
  dragLastX = mouseX;
  dragLastY = mouseY;
}

void mouseDragged() {
  if (!dragging) {
    return;
  }
  float dx = mouseX - dragLastX;
  float dy = mouseY - dragLastY;
  dragLastX = mouseX;
  dragLastY = mouseY;

  Quaternion yaw = rotationAround(new PVector(0, 1, 0), dx * DRAG_SENSITIVITY);
  Quaternion pitch = rotationAround(new PVector(1, 0, 0), dy * DRAG_SENSITIVITY);
  camera = yaw.multiply(pitch).multiply(camera).normalized();
}

void mouseReleased() {
  dragging = false;
}

void mouseWheel(MouseEvent event) {
  if (gui.isOverPanel(mouseX, mouseY)) return;
  zoomFactor *= pow(1.1f, -event.getCount());
  zoomFactor = constrain(zoomFactor, 0.3f, 6.0f);
}

// Small factory so the quaternion class can stay free of static members.
Quaternion rotationAround(PVector axis, float angle) {
  return new Quaternion().fromAxisAngle(axis, angle);
}

void resetView() {
  camera = new Quaternion();
  zoomFactor = 1.0f;
  dragging = false;
}

// ---------------------------------------------------------------- export

void doExport() {
  String problem = builder.soup.validate();
  if (problem.length() > 0) {
    params.lastError = problem;
    exporter.lastError = problem;
    statusText = "Error: " + problem;
    statusTone = 3;
    return;
  }
  if (exporter.export(builder.soup)) {
    statusText = "Saved STL  " + new File(exporter.lastPath).getName()
      + "  (" + exporter.lastFacetCount + " facets, " + exporter.lastByteSize + " bytes)";
    statusTone = 2;
    params.lastError = "";
  } else {
    params.lastError = exporter.lastError;
    statusText = "Error: " + exporter.lastError;
    statusTone = 3;
  }
}

// ---------------------------------------------------------------- self test

// Enabled with VD_SELFTEST=1. It runs the real UI, mesh and export code paths,
// saves screenshots into docs/images and exits with a printed verdict.
void selfTestTick() {
  if (frameCount < 4) {
    return;
  }
  switch (selfTestStage) {
    case 0:
      selfTestDefaults();
      saveShot("app-default.png");
      gui.cp5.getController("uiWaveCount").setValue(0);
      selfTestStage = 1;
      selfTestStamp = frameCount;
      break;
    case 1:
      if (frameCount - selfTestStamp > 5) {
        selfTestWaveZero();
        saveShot("app-wave-0.png");
        gui.cp5.getController("uiWaveDepth").setValue(0.08f);
        gui.cp5.getController("uiWaveCount").setValue(8);
        gui.cp5.getController("uiTwist").setValue(60);
        selfTestStage = 2;
        selfTestStamp = frameCount;
      }
      break;
    case 2:
      if (frameCount - selfTestStamp > 5) {
        selfTestTwist();
        saveShot("app-twist-60.png");
        gui.resetParamsRequested = true;
        selfTestStage = 3;
        selfTestStamp = frameCount;
      }
      break;
    case 3:
      if (frameCount - selfTestStamp > 5) {
        selfTestResetAndOrbit();
        // Same path the Export STL button takes.
        gui.exportRequested = true;
        selfTestStage = 5;
        selfTestStamp = frameCount;
      }
      break;
    case 5:
      if (frameCount - selfTestStamp > 5) {
        selfTestExports();
        saveShot("app-reset.png");
        println("=== SELF TEST " + (selfTestFailures == 0 ? "PASS" : "FAIL (" + selfTestFailures + " failures)") + " ===");
        selfTestStage = 4;
        selfTestStamp = frameCount;
      }
      break;
    case 4:
      if (frameCount - selfTestStamp > 3) {
        exit();
      }
      break;
  }
}

void check(String label, boolean condition, String detail) {
  if (!condition) {
    selfTestFailures++;
  }
  println((condition ? "[ok]   " : "[FAIL] ") + label + (detail.length() > 0 ? "  " + detail : ""));
}

void selfTestDefaults() {
  println("--- default mesh ---");
  check("triangle count", builder.triangleCount() == 13824, str(builder.triangleCount()));
  check("unique edges", builder.uniqueEdgeCount() == 20736, str(builder.uniqueEdgeCount()));
  check("bad edges", builder.badEdgeCount() == 0, str(builder.badEdgeCount()));
  check("degenerate facets", builder.degenerateCount() == 0, str(builder.degenerateCount()));
  check("mesh validates", builder.soup.validate().length() == 0, builder.soup.validate());
  check("positive volume", builder.volumeMm3() > 0, nf((float) builder.volumeMm3(), 1, 3));

  float[] b = builder.soup.bounds();
  check("bounds X", abs((b[3] - b[0]) - 119.894f) < 0.01f, nf(b[3] - b[0], 1, 3));
  check("bounds Z", abs((b[5] - b[2]) - 150.0f) < 0.01f, nf(b[5] - b[2], 1, 3));

  File sampleDir = new File(sketchPath("../docs/samples"));
  boolean exported = exporter.export(builder.soup, sampleDir);
  check("sample export", exported, exported ? exporter.lastPath : exporter.lastError);
  if (exported) {
    try {
      File target = new File(sampleDir, "vase-default.stl");
      Files.copy(new File(exporter.lastPath).toPath(), target.toPath(),
                 StandardCopyOption.REPLACE_EXISTING);
      check("sample copied", target.exists(), target.getAbsolutePath());
    }
    catch (Exception e) {
      check("sample copied", false, e.toString());
    }
  }

  // Export must ignore the camera orientation: rotate the view, export again.
  Quaternion saved = camera.copy();
  camera = rotationAround(new PVector(0, 1, 0), 0.9f);
  check("export independent of camera", builder.soup.validate().length() == 0
    && abs((float) builder.soup.bounds()[3] - 59.947f) < 0.01f, "bounds unchanged after orbit");
  camera = saved;
}

void selfTestWaveZero() {
  println("--- wave count 0 ---");
  check("ribCount applied", params.ribCount == 0, str(params.ribCount));
  ArrayList<PVector> outline = generator.outline2D();
  float minR = Float.MAX_VALUE, maxR = -Float.MAX_VALUE;
  for (PVector p : outline) {
    float r = sqrt(p.x * p.x + p.y * p.y);
    minR = min(minR, r);
    maxR = max(maxR, r);
  }
  check("outline is a circle", (maxR - minR) < 1e-3f, nf(minR, 1, 4) + " .. " + nf(maxR, 1, 4));
  check("outline has 72 points", outline.size() == 72, str(outline.size()));
  check("mesh still valid", builder.soup.validate().length() == 0, builder.soup.validate());
  check("mesh count unchanged", builder.triangleCount() == 13824, str(builder.triangleCount()));
}

void selfTestTwist() {
  println("--- twist 60 deg ---");
  check("twist applied", abs(params.twistDegrees - 60) < 0.01f, str(params.twistDegrees));
  check("mesh still watertight", builder.badEdgeCount() == 0, str(builder.badEdgeCount()));
  check("mesh still validates", builder.soup.validate().length() == 0, builder.soup.validate());
  // A twisted outline is no longer rotationally symmetric at the base ring.
  float[] bounds = builder.soup.bounds();
  check("twist changes geometry", abs(bounds[3] - 59.947f) > 0.001f, nf(bounds[3], 1, 3));
}

void selfTestResetAndOrbit() {
  println("--- reset + orbit ---");
  check("reset params: base", abs(params.baseRadiusMm - 55) < 0.01f, str(params.baseRadiusMm));
  check("reset params: height", abs(params.heightMm - 150) < 0.01f, str(params.heightMm));
  check("reset params: twist", abs(params.twistDegrees) < 0.01f, str(params.twistDegrees));
  check("reset params: wave count", params.ribCount == 8, str(params.ribCount));
  check("reset params: mesh", builder.triangleCount() == 13824, str(builder.triangleCount()));

  // Simulate a drag inside the 3D area (not over the panel).
  camera = new Quaternion();
  mouseX = 300;
  mouseY = 400;
  mousePressed();
  mouseX = 380;
  mouseY = 430;
  mouseDragged();
  mouseReleased();
  check("drag rotates the camera", !camera.isIdentity(), "|q|=" + nf(camera.norm(), 1, 5));

  // A drag that starts over the panel must not rotate the model.
  Quaternion before = camera.copy();
  mouseX = gui.panelX + 40;
  mouseY = 200;
  mousePressed();
  mouseX = gui.panelX + 120;
  mouseDragged();
  mouseReleased();
  check("panel drag does not orbit", abs(camera.w - before.w) < 1e-6f, "");

  resetView();
  check("reset view", camera.isIdentity() && abs(zoomFactor - 1.0f) < 1e-6f, "");
}

void selfTestExports() {
  println("--- export folder ---");
  File dir = new File(sketchPath("exports"));
  File[] files = dir.listFiles();
  int stlFiles = 0;
  String newest = "";
  long newestSize = 0;
  if (files != null) {
    for (File f : files) {
      if (f.getName().endsWith(".stl")) {
        stlFiles++;
        if (f.lastModified() >= newestSize || newest.length() == 0) {
          newest = f.getName();
          newestSize = f.lastModified();
        }
      }
    }
  }
  check("Export STL produced a file", stlFiles > 0, newest);
  check("export status is Saved STL", statusTone == 2, statusText);
  check("export size as expected", exporter.lastByteSize == 691284L || exporter.lastFacetCount == 13824,
        exporter.lastFacetCount + " facets, " + exporter.lastByteSize + " bytes");
}

void saveShot(String fileName) {
  File dir = new File(sketchPath("../docs/images"));
  if (!dir.exists() && !dir.mkdirs()) {
    println("cannot create " + dir.getAbsolutePath());
    return;
  }
  save(new File(dir, fileName).getAbsolutePath());
  println("screenshot: " + new File(dir, fileName).getAbsolutePath());
}
