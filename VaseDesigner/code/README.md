# controlP5.jar (ControlP5 2.2.6)

This folder holds the local copy of the ControlP5 GUI library used by the sketch.
Processing automatically puts every `.jar` inside a sketch's `code/` folder on the
classpath, so the library does not have to be installed globally.

- Library: ControlP5
- Version: 2.2.6
- File used: `controlP5/library/controlP5.jar` from
  `https://github.com/sojamo/controlp5/releases/download/v2.2.6/controlP5-2.2.6.zip`
- Size on disk: 266,506 bytes
- License: LGPL (see the `license/` folder inside the original release zip)

## Replacing the jar

1. Download `controlP5-2.2.6.zip` from the URL above.
2. Extract it.
3. Copy `controlP5/library/controlP5.jar` into this `code/` folder, keeping the name.
4. Rebuild: see the build command in the top-level `README.md`.

Only `controlP5.jar` is needed. `controlP5/library/` also contains native
libraries and javadoc jars in some releases; they are not required here.

## Known constraints

- ControlP5 2.2.6 is built for Java 8 and runs on the Java 17 runtime bundled
  with Processing 4.5.7. It has to be present as a jar file: the sketch is
  compiled with `controlP5` on the classpath, nothing else.
- The sketch does not rely on ControlP5 callback registration. Every controller
  is polled once per frame in `GuiController.poll()`, which keeps the GUI
  independent of ControlP5 internals.
