// GuiController -- the docked properties panel on the right, editor style:
// a header strip, section groups, thin tracks, right aligned numbers, and a
// docked Plan panel. ControlP5 only draws the track and the button fill; every
// label and number is drawn here with the sketch font, because ControlP5's own
// labels fall back to its letter-spaced bitmap font and no setFont call
// replaces it.
//
// Control names start with "ui" so they can never clash with PApplet fields
// such as height, width or frameRate.
//
// The panel is polled once per frame: a changed slider bumps the revision and
// requests a rebuild, and a button press is turned into a one-shot request.

import controlP5.*;

class GuiController {
  ControlP5 cp5;
  PApplet app;
  ShapeParameters params;
  PFont labelFont;

  final int dockWidth = 300;
  final int chromeTop = 34;     // height of the top bar
  final int chromeBottom = 26;  // height of the status bar
  final int pad = 18;
  final int rowPitch = 52;
  final int planSize = 160;

  int panelX;
  int planX, planY;
  int planHeaderY = 480;
  int planHeaderH = 28;

  Slider sBaseRadius, sWaveCount, sWaveDepth, sHeight, sTopRadius, sTwist, sWall;
  Button bResetParams, bExportStl, bResetView;

  Slider[] sliders;
  String[] captions = {"Radius (mm)", "Wave count", "Wave depth", "Height (mm)",
                       "Top radius (mm)", "Twist (deg)", "Wall (mm)"};
  int[] decimals = {1, 0, 2, 0, 0, 0, 1};
  String[] sections = {"SHAPE", "RIM"};
  int[] sectionY = {92, 314};

  boolean exportRequested = false;
  boolean resetParamsRequested = false;
  boolean resetViewRequested = false;

  float lastBaseRadius, lastWaveCount, lastWaveDepth, lastHeight, lastTopRadius, lastTwist, lastWall;
  boolean lastExportPressed = false, lastResetParamsPressed = false, lastResetViewPressed = false;

  GuiController(PApplet app, ControlP5 cp5, ShapeParameters params, PFont labelFont) {
    this.app = app;
    this.cp5 = cp5;
    this.params = params;
    this.labelFont = labelFont;
    this.panelX = app.width - dockWidth;
    this.planX = panelX + (dockWidth - planSize) / 2;
    this.planY = planHeaderY + planHeaderH + 10;
    buildControls();
    syncFromParams();
  }

  void buildControls() {
    cp5.setAutoDraw(false);

    int x = panelX + pad;
    int w = dockWidth - 2 * pad;
    int y = 116;

    sBaseRadius = addSlider("uiBaseRadius", 25, 90, params.baseRadiusMm, x, y, w);
    sWaveCount  = addSlider("uiWaveCount", 0, 24, params.ribCount, x, y + rowPitch, w);
    sWaveDepth  = addSlider("uiWaveDepth", 0, 0.35f, params.ribDepth, x, y + 2 * rowPitch, w);
    sHeight     = addSlider("uiHeight", 100, 220, params.heightMm, x, y + 3 * rowPitch, w);
    sTopRadius  = addSlider("uiTopRadius", 15, 80, params.topRadiusMm, x, 342, w);
    sTwist      = addSlider("uiTwist", -180, 180, params.twistDegrees, x, 394, w);
    sWall       = addSlider("uiWall", 1.2f, 6, params.wallThicknessMm, x, 446, w);

    sliders = new Slider[] {sBaseRadius, sWaveCount, sWaveDepth, sHeight, sTopRadius, sTwist, sWall};

    // Footer: the primary action reads as a filled accent button, the two
    // resets stay flat so they do not compete with it.
    int footerY = app.height - chromeBottom - 20 - 28 - 44;
    int ghostY = app.height - chromeBottom - 20 - 28;

    bExportStl = cp5.addButton("uiExportStl", 1, x, footerY, w, 34);
    bExportStl.setColorBackground(app.color(20, 115, 230));
    bExportStl.setColorForeground(app.color(38, 133, 246));
    bExportStl.setColorActive(app.color(70, 155, 250));

    int ghostW = (w - 8) / 2;
    bResetParams = cp5.addButton("uiResetParams", 1, x, ghostY, ghostW, 28);
    bResetParams.setColorBackground(app.color(60, 60, 60));
    bResetParams.setColorForeground(app.color(72, 72, 72));
    bResetParams.setColorActive(app.color(88, 88, 88));

    bResetView = cp5.addButton("uiResetView", 1, x + ghostW + 8, ghostY, ghostW, 28);
    bResetView.setColorBackground(app.color(60, 60, 60));
    bResetView.setColorForeground(app.color(72, 72, 72));
    bResetView.setColorActive(app.color(88, 88, 88));

    bExportStl.getCaptionLabel().setVisible(false);
    bResetParams.getCaptionLabel().setVisible(false);
    bResetView.getCaptionLabel().setVisible(false);
  }

  Slider addSlider(String name, float minValue, float maxValue, float startValue,
                   int x, int y, int w) {
    Slider slider = cp5.addSlider(name, minValue, maxValue, startValue, x, y, w, 6);
    // Without a caption ControlP5 falls back to the control name and draws it
    // at the end of the track, so both labels have to be switched off.
    slider.getCaptionLabel().setVisible(false);
    slider.getValueLabel().setVisible(false);
    slider.setColorBackground(app.color(62, 62, 62));
    slider.setColorForeground(app.color(196, 196, 196));
    slider.setColorActive(app.color(240, 240, 240));
    slider.setValue(startValue);
    return slider;
  }

  void syncFromParams() {
    sBaseRadius.setValue(params.baseRadiusMm);
    sWaveCount.setValue(params.ribCount);
    sWaveDepth.setValue(params.ribDepth);
    sHeight.setValue(params.heightMm);
    sTopRadius.setValue(params.topRadiusMm);
    sTwist.setValue(params.twistDegrees);
    sWall.setValue(params.wallThicknessMm);
    captureLastValues();
  }

  void captureLastValues() {
    lastBaseRadius = sBaseRadius.getValue();
    lastWaveCount = sWaveCount.getValue();
    lastWaveDepth = sWaveDepth.getValue();
    lastHeight = sHeight.getValue();
    lastTopRadius = sTopRadius.getValue();
    lastTwist = sTwist.getValue();
    lastWall = sWall.getValue();
  }

  // Returns true when a parameter changed and the mesh must be rebuilt.
  boolean poll() {
    readButtons();

    boolean changed = false;
    float value;

    value = sBaseRadius.getValue();
    if (abs(value - lastBaseRadius) > 1e-4f) {
      params.baseRadiusMm = value;
      lastBaseRadius = value;
      changed = true;
    }
    value = round(sWaveCount.getValue());
    if (abs(value - lastWaveCount) > 1e-4f) {
      params.ribCount = (int) value;
      lastWaveCount = value;
      changed = true;
    }
    value = sWaveDepth.getValue();
    if (abs(value - lastWaveDepth) > 1e-4f) {
      params.ribDepth = value;
      lastWaveDepth = value;
      changed = true;
    }
    value = sHeight.getValue();
    if (abs(value - lastHeight) > 1e-4f) {
      params.heightMm = value;
      lastHeight = value;
      changed = true;
    }
    value = sTopRadius.getValue();
    if (abs(value - lastTopRadius) > 1e-4f) {
      params.topRadiusMm = value;
      lastTopRadius = value;
      changed = true;
    }
    value = sTwist.getValue();
    if (abs(value - lastTwist) > 1e-4f) {
      params.twistDegrees = value;
      lastTwist = value;
      changed = true;
    }
    value = sWall.getValue();
    if (abs(value - lastWall) > 1e-4f) {
      params.wallThicknessMm = value;
      lastWall = value;
      changed = true;
    }

    if (changed) {
      params.bumpRevision();
    }
    return changed;
  }

  void readButtons() {
    boolean pressed = bExportStl.isPressed();
    if (pressed && !lastExportPressed) {
      exportRequested = true;
    }
    lastExportPressed = pressed;

    pressed = bResetParams.isPressed();
    if (pressed && !lastResetParamsPressed) {
      resetParamsRequested = true;
    }
    lastResetParamsPressed = pressed;

    pressed = bResetView.isPressed();
    if (pressed && !lastResetViewPressed) {
      resetViewRequested = true;
    }
    lastResetViewPressed = pressed;
  }

  boolean isOverPanel(float mx, float my) {
    return mx >= panelX;
  }

  void draw() {
    app.hint(DISABLE_DEPTH_TEST);
    drawDock();
    cp5.draw();
    drawLabels();
    app.hint(ENABLE_DEPTH_TEST);
  }

  // Panel column: flat fill, one header strip, hairline rules between groups.
  void drawDock() {
    app.camera();
    app.noStroke();
    app.fill(43, 43, 43);
    app.rect(panelX, chromeTop, dockWidth, app.height - chromeBottom - chromeTop);

    app.fill(50, 50, 50);
    app.rect(panelX, chromeTop, dockWidth, 30);

    app.stroke(30, 30, 30);
    app.line(panelX + 0.5f, chromeTop, panelX + 0.5f, app.height - chromeBottom);
    app.line(panelX, chromeTop + 30.5f, app.width, chromeTop + 30.5f);

    app.noStroke();
    app.textFont(labelFont);
    app.textAlign(app.LEFT, app.BASELINE);
    app.fill(214, 216, 220);
    app.text("Properties", panelX + pad, chromeTop + 20);

    for (int i = 0; i < sections.length; i++) {
      app.stroke(34, 34, 34);
      app.line(panelX, sectionY[i] - 12, app.width, sectionY[i] - 12);
      app.noStroke();
      app.fill(138, 140, 146);
      app.text(sections[i], panelX + pad, sectionY[i]);
    }

    app.noStroke();
    app.fill(50, 50, 50);
    app.rect(panelX, planHeaderY, dockWidth, planHeaderH);
    app.stroke(30, 30, 30);
    app.line(panelX, planHeaderY + 0.5f, app.width, planHeaderY + 0.5f);
    app.line(panelX, planHeaderY + planHeaderH + 0.5f, app.width, planHeaderY + planHeaderH + 0.5f);
    app.noStroke();
    app.fill(214, 216, 220);
    app.text("Plan", panelX + pad, planHeaderY + 18);
  }

  // Caption on the left, number on the right, on the row above each track.
  void drawLabels() {
    app.camera();
    app.textFont(labelFont);

    for (int i = 0; i < sliders.length; i++) {
      Slider s = sliders[i];
      float[] pos = s.getPosition();
      float baseline = pos[1] - 6;

      app.textAlign(app.LEFT, app.BASELINE);
      app.fill(168, 170, 176);
      app.text(captions[i], pos[0], baseline);

      app.textAlign(app.RIGHT, app.BASELINE);
      app.fill(226, 228, 232);
      app.text(app.nf(s.getValue(), 1, decimals[i]), pos[0] + s.getWidth(), baseline);
    }

    drawButtonLabel(bExportStl, "Export STL", app.color(255, 255, 255));
    drawButtonLabel(bResetParams, "Reset params", app.color(206, 208, 212));
    drawButtonLabel(bResetView, "Reset view", app.color(206, 208, 212));

    app.textAlign(app.LEFT, app.BASELINE);
  }

  void drawButtonLabel(Button button, String text, int col) {
    float[] pos = button.getPosition();
    app.textAlign(app.CENTER, app.CENTER);
    app.fill(col);
    app.text(text, pos[0] + button.getWidth() * 0.5f, pos[1] + button.getHeight() * 0.5f - 1);
  }
}
