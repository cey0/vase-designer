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
// ControlP5 events update parameters or queue actions for the next frame.

import controlP5.*;
import java.util.function.Supplier;
import java.util.function.Consumer;

class GuiController {
  ControlP5 cp5;
  PApplet app;
  ShapeParameters params;
  PFont labelFont;

  final int dockWidth = 300;
  final int chromeTop = 34;     // height of the top bar
  final int chromeBottom = 26;  // height of the status bar
  final int pad = 18;
  final int rowPitch = 46;
  final int planSize = 160;

  int panelX;
  int panelWidth;
  int planDisplaySize;
  boolean visible = true;
  Button[] shapeButtons = new Button[BASE_SHAPES.length];
  int planX, planY;
  int planHeaderY = 480;
  int planHeaderH = 28;

  Button bResetParams, bExportStl, bResetView;
  final SliderSetting[] settings;

  boolean exportRequested = false;
  boolean resetParamsRequested = false;
  boolean resetViewRequested = false;

  class SliderSetting {
    final String id, label;
    final float minValue, maxValue;
    final int decimals;
    final boolean wholeNumber;
    final Supplier<Float> read;
    final Consumer<Float> write;
    Slider control;

    SliderSetting(String id, String label, float minValue, float maxValue,
                  int decimals, boolean wholeNumber, Supplier<Float> read, Consumer<Float> write) {
      this.id = id;
      this.label = label;
      this.minValue = minValue;
      this.maxValue = maxValue;
      this.decimals = decimals;
      this.wholeNumber = wholeNumber;
      this.read = read;
      this.write = write;
    }

    int precision() {
      return (int) pow(10, decimals);
    }

    void apply(float value) {
      if (wholeNumber) value = round(value);
      if (abs(value - read.get()) > 1e-4f) {
        write.accept(value);
        params.bumpRevision();
      }
    }
  }

  GuiController(PApplet app, ControlP5 cp5, ShapeParameters params, PFont labelFont) {
    this.app = app;
    this.cp5 = cp5;
    this.params = params;
    this.labelFont = labelFont;
    settings = new SliderSetting[] {
      new SliderSetting("uiBaseRadius", "Radius (mm)", 25, 90, 1, false,
        () -> params.baseRadiusMm, value -> params.baseRadiusMm = value),
      new SliderSetting("uiWaveCount", "Wave count", 0, 24, 0, true,
        () -> (float) params.ribCount, value -> params.ribCount = value.intValue()),
      new SliderSetting("uiWaveDepth", "Wave depth", 0, 0.35f, 2, false,
        () -> params.ribDepth, value -> params.ribDepth = value),
      new SliderSetting("uiHeight", "Height (mm)", 100, 220, 0, false,
        () -> params.heightMm, value -> params.heightMm = value),
      new SliderSetting("uiTopRadius", "Top radius (mm)", 15, 80, 0, false,
        () -> params.topRadiusMm, value -> params.topRadiusMm = value),
      new SliderSetting("uiTwist", "Twist (deg)", -180, 180, 0, false,
        () -> params.twistDegrees, value -> params.twistDegrees = value),
      new SliderSetting("uiWall", "Wall (mm)", 1.2f, 6, 1, false,
        () -> params.wallThicknessMm, value -> params.wallThicknessMm = value)
    };
    buildControls();
  }

  void buildControls() {
    cp5.setAutoDraw(false);

    for (SliderSetting setting : settings) {
      Slider slider = cp5.addSlider(setting.id)
        .setRange(setting.minValue, setting.maxValue)
        .setValue(setting.read.get());
      slider.getCaptionLabel().setVisible(false);
      slider.getValueLabel().setVisible(false);
      slider.setColorBackground(app.color(62, 62, 62));
      slider.setColorForeground(app.color(196, 196, 196));
      slider.setColorActive(app.color(240, 240, 240));
      slider.addListener(event -> setting.apply(event.getValue()));
      setting.control = slider;
    }

    for (int i = 0; i < shapeButtons.length; i++) {
      final int shape = i;
      shapeButtons[i] = addButton("uiBaseShape" + i, () -> selectShape(shape));
    }

    bExportStl = addButton("uiExportStl", () -> exportRequested = true);
    bExportStl.setColorBackground(app.color(20, 115, 230));
    bExportStl.setColorForeground(app.color(38, 133, 246));
    bExportStl.setColorActive(app.color(70, 155, 250));

    bResetParams = addResetButton("uiResetParams", () -> resetParamsRequested = true);
    bResetView = addResetButton("uiResetView", () -> resetViewRequested = true);
  }

  Button addButton(String id, Runnable action) {
    Button button = cp5.addButton(id);
    button.getCaptionLabel().setVisible(false);
    button.onClick(event -> action.run());
    return button;
  }

  Button addResetButton(String id, Runnable action) {
    Button button = addButton(id, action);
    button.setColorBackground(app.color(60, 60, 60));
    button.setColorForeground(app.color(72, 72, 72));
    button.setColorActive(app.color(88, 88, 88));
    return button;
  }

  void selectShape(int shape) {
    if (params.baseShape != shape) {
      params.baseShape = shape;
      params.bumpRevision();
    }
  }

  void layout(boolean show, boolean fullWidth) {
    panelWidth = fullWidth ? app.width : min(dockWidth, app.width);
    panelX = app.width - panelWidth;
    visible = show;
    if (!show) {
      cp5.hide();
      return;
    }
    cp5.show();
    int x = panelX + pad;
    int w = max(4, panelWidth - 2 * pad);
    int shapeWidth = max(1, (w - 3 * 4) / 4);
    for (int i = 0; i < shapeButtons.length; i++) {
      shapeButtons[i].setPosition(x + i * (shapeWidth + 4), 87).setSize(shapeWidth, 25);
    }
    int ghostY = max(0, app.height - chromeBottom - 38);
    int footerY = ghostY - 40;
    int pitch = constrain((footerY - 150) / settings.length, 16, rowPitch);
    for (int i = 0; i < settings.length; i++) {
      settings[i].control.setPosition(x, 140 + i * pitch).setSize(w, 6);
    }
    int ghostW = max(1, (w - 8) / 2);
    bExportStl.setPosition(x, footerY).setSize(w, 32);
    bResetParams.setPosition(x, ghostY).setSize(ghostW, 28);
    bResetView.setPosition(x + ghostW + 8, ghostY).setSize(ghostW, 28);

    planHeaderY = 155 + (settings.length - 1) * pitch;
    planY = planHeaderY + planHeaderH + 4;
    planDisplaySize = min(planSize, footerY - planY - 6);
    planX = panelX + (panelWidth - planDisplaySize) / 2;
  }

  void syncFromParams() {
    for (SliderSetting setting : settings) {
      setting.control.setValue(setting.read.get());
    }
  }

  boolean isOverPanel(float mx, float my) {
    return visible && mx >= panelX;
  }

  void draw() {
    app.hint(DISABLE_DEPTH_TEST);
    drawDock();
    for (int i = 0; i < shapeButtons.length; i++) {
      shapeButtons[i].setColorBackground(i == params.baseShape ? app.color(20, 115, 230) : app.color(60));
    }
    cp5.draw();
    drawLabels();
    app.hint(ENABLE_DEPTH_TEST);
  }

  // Panel column: flat fill, one header strip, hairline rules between groups.
  void drawDock() {
    app.camera();
    app.noStroke();
    app.fill(43, 43, 43);
    app.rect(panelX, chromeTop, panelWidth, app.height - chromeBottom - chromeTop);

    app.fill(50, 50, 50);
    app.rect(panelX, chromeTop, panelWidth, 30);

    app.stroke(30, 30, 30);
    app.line(panelX + 0.5f, chromeTop, panelX + 0.5f, app.height - chromeBottom);
    app.line(panelX, chromeTop + 30.5f, app.width, chromeTop + 30.5f);

    app.noStroke();
    app.textFont(labelFont);
    app.textAlign(app.LEFT, app.BASELINE);
    app.fill(214, 216, 220);
    app.text("Properties", panelX + pad, chromeTop + 20);

    app.text("Profil vas", panelX + pad, 80);
    if (planDisplaySize < 48) return;

    app.noStroke();
    app.fill(50, 50, 50);
    app.rect(panelX, planHeaderY, panelWidth, planHeaderH);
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

    for (SliderSetting setting : settings) {
      Slider s = setting.control;
      float[] pos = s.getPosition();
      float baseline = pos[1] - 6;

      app.textAlign(app.LEFT, app.BASELINE);
      app.fill(168, 170, 176);
      app.text(setting.label, pos[0], baseline);

      app.textAlign(app.RIGHT, app.BASELINE);
      app.fill(226, 228, 232);
      app.text(app.nf(setting.read.get(), 1, setting.decimals), pos[0] + s.getWidth(), baseline);
    }

    for (int i = 0; i < shapeButtons.length; i++) {
      drawButtonLabel(shapeButtons[i], BASE_SHAPES[i], app.color(255));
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
