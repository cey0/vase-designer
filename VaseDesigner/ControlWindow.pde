import java.awt.BorderLayout;
import java.awt.Dimension;
import java.awt.GridLayout;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.util.concurrent.ConcurrentLinkedQueue;
import javax.swing.*;

class ControlWindow {
  final GuiController panel;
  final ConcurrentLinkedQueue<Runnable> input = new ConcurrentLinkedQueue<Runnable>();
  final JSlider[] sliders;
  JFrame frame;
  JComboBox<String> shapes;
  JLabel status;
  boolean syncing;
  boolean detached;
  String displayedStatus = "";

  ControlWindow(GuiController panel) {
    this.panel = panel;
    sliders = new JSlider[panel.settings.length];
  }

  void applyInput() {
    Runnable action;
    while ((action = input.poll()) != null) action.run();
    if (detached && !displayedStatus.equals(statusText)) {
      displayedStatus = statusText;
      String message = statusText;
      SwingUtilities.invokeLater(() -> status.setText(message));
    }
  }

  void setDetached(boolean detach) {
    detached = detach;
    if (detach) {
      syncFromGui();
      SwingUtilities.invokeLater(() -> frame.setVisible(true));
    } else {
      SwingUtilities.invokeLater(() -> frame.setVisible(false));
    }
  }

  void syncFromGui() {
    if (!detached) return;
    int shape = panel.params.baseShape;
    float[] values = new float[panel.settings.length];
    for (int i = 0; i < values.length; i++) {
      values[i] = panel.settings[i].read.get();
    }
    SwingUtilities.invokeLater(() -> {
      if (frame == null) build(values);
      syncing = true;
      shapes.setSelectedIndex(shape);
      for (int i = 0; i < values.length; i++) {
        sliders[i].setValue(round(values[i] * panel.settings[i].precision()));
      }
      syncing = false;
    });
  }

  void build(float[] values) {
    frame = new JFrame("Vase Designer — Kontrol");
    frame.setDefaultCloseOperation(JFrame.DO_NOTHING_ON_CLOSE);
    frame.addWindowListener(new WindowAdapter() {
      public void windowClosing(WindowEvent event) {
        input.add(() -> {
          setDetached(false);
          updateLayout();
        });
      }
    });

    JPanel fields = new JPanel();
    fields.setLayout(new BoxLayout(fields, BoxLayout.Y_AXIS));
    fields.setBorder(BorderFactory.createEmptyBorder(14, 14, 14, 14));
    shapes = new JComboBox<String>(BASE_SHAPES);
    shapes.addActionListener(event -> {
      if (syncing) return;
      int shape = shapes.getSelectedIndex();
      input.add(() -> panel.selectShape(shape));
    });
    JLabel baseLabel = new JLabel("Profil vas");
    baseLabel.setLabelFor(shapes);
    JPanel baseRow = new JPanel(new BorderLayout(8, 0));
    baseRow.add(baseLabel, BorderLayout.WEST);
    baseRow.add(shapes, BorderLayout.CENTER);
    fields.add(baseRow);
    fields.add(Box.createVerticalStrut(12));

    for (int i = 0; i < sliders.length; i++) {
      GuiController.SliderSetting setting = panel.settings[i];
      int multiplier = setting.precision();
      JSlider slider = new JSlider(round(setting.minValue * multiplier), round(setting.maxValue * multiplier),
        round(values[i] * multiplier));
      sliders[i] = slider;
      JLabel label = new JLabel(setting.label + "   " + slider.getValue() / (float) multiplier);
      label.setLabelFor(slider);
      slider.addChangeListener(event -> {
        float value = slider.getValue() / (float) multiplier;
        label.setText(setting.label + "   " + value);
        if (!syncing) input.add(() -> setting.control.setValue(value));
      });
      JPanel row = new JPanel(new BorderLayout());
      row.add(label, BorderLayout.NORTH);
      row.add(slider, BorderLayout.CENTER);
      fields.add(row);
    }

    JPanel actions = new JPanel(new GridLayout(0, 2, 8, 8));
    addAction(actions, "Export STL", () -> panel.exportRequested = true);
    addAction(actions, "Reset params", () -> panel.resetParamsRequested = true);
    addAction(actions, "Reset view", () -> panel.resetViewRequested = true);
    addAction(actions, "Gabungkan kontrol", () -> {
      setDetached(false);
      updateLayout();
    });
    JPanel footer = new JPanel(new BorderLayout(0, 8));
    footer.setBorder(BorderFactory.createEmptyBorder(8, 14, 14, 14));
    status = new JLabel("Mesh ready");
    footer.add(actions, BorderLayout.NORTH);
    footer.add(status, BorderLayout.SOUTH);
    frame.add(new JScrollPane(fields), BorderLayout.CENTER);
    frame.add(footer, BorderLayout.SOUTH);
    frame.setMinimumSize(new Dimension(300, 270));
    frame.setSize(360, 590);
    frame.setLocationByPlatform(true);
  }

  void addAction(JPanel actions, String caption, Runnable action) {
    JButton button = new JButton(caption);
    button.addActionListener(event -> input.add(action));
    actions.add(button);
  }
}

