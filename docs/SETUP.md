# Setup

Everything below was performed on this machine (Windows, Git Bash) and can be
repeated from scratch.

## 1. Processing 4.5.7

Check first:

```bash
"C:/Program Files/Processing/Processing.exe" --version
```

Expected: `processing-4.5.7-1435`.

If it is missing, download the portable Windows build (no installer needed):

```bash
curl -L -o processing-4.5.7.zip \
  https://github.com/processing/processing4/releases/download/processing-1435-4.5.7/processing-4.5.7-windows-x64-portable.zip
unzip -q processing-4.5.7.zip -d processing-portable
```

`C:\Program Files` requires administrator rights. Copy the extracted
`Processing` folder there from an elevated shell:

```powershell
robocopy "C:\path\to\processing-portable\Processing" "C:\Program Files\Processing" /E
```

Verify: `ls "C:/Program Files/Processing/Processing.exe"`.

The installation ships its own Java 17 runtime in `Processing/runtime`; a
separate JDK is not required and is not installed by this project.

## 2. Python 3 (validator only)

```bash
python --version
```

If that fails, install per-user (no admin rights needed):

```bash
curl -L -o python-installer.exe https://www.python.org/ftp/python/3.13.9/python-3.13.9-amd64.exe
./python-installer.exe /quiet InstallAllUsers=0 PrependPath=1 Include_test=0
```

Installed here as Python 3.13.9 in
`%LOCALAPPDATA%\Programs\Python\Python313`. The installer adds it to the user
`PATH`; an already-open terminal keeps the old environment, so open a new one or
call the interpreter by full path:

```bash
"$LOCALAPPDATA/Programs/Python/Python313/python.exe" --version
```

The validator uses the standard library only — no pip packages.

## 3. ControlP5 2.2.6 (local, not global)

```bash
curl -L -o controlp5.zip \
  https://github.com/sojamo/controlp5/releases/download/v2.2.6/controlP5-2.2.6.zip
unzip -q controlp5.zip -d cp5
cp cp5/controlP5/library/controlP5.jar VaseDesigner/code/controlP5.jar
```

Any jar inside `VaseDesigner/code/` is added to the sketch classpath by
Processing. Nothing is installed into the Processing `libraries` folder, so the
project is self-contained.

## 4. Build

```bash
"C:/Program Files/Processing/Processing.exe" cli \
  --sketch="C:/Users/nadra/Documents/GrafKom/VaseDesigner" \
  --output="C:/Users/nadra/Documents/GrafKom/.processing-build" \
  --build
```

Success looks like:

```
Finished.
```

and exit code 0 (check with `echo $?`). One `WARNING: package sun.awt.X11 not in
java.desktop` line is printed by the Processing launcher on Windows and is
harmless.

If the output folder already exists the CLI refuses to build. Either delete it
or add `--force`:

```bash
rm -rf .processing-build      # or: add --force
```

## 5. Run

```bash
"C:/Program Files/Processing/Processing.exe" cli \
  --sketch="C:/Users/nadra/Documents/GrafKom/VaseDesigner" \
  --output="C:/Users/nadra/Documents/GrafKom/.processing-build" \
  --force --run
```

The window is 1180 × 820, P3D renderer, ControlP5 panel on the right.
Alternatively open `VaseDesigner/VaseDesigner.pde` in the Processing editor and
press Run.

### Test hooks (environment variables)

| Variable | Effect |
| --- | --- |
| `VD_SELFTEST=1` | runs the automated checks, exports the sample STL, saves screenshots into `docs/images`, prints `SELF TEST PASS/FAIL`, exits |
| `VD_SHOT=<absolute .png>` | after ~20 frames the current view is saved to that path and the app exits |

Example:

```bash
VD_SELFTEST=1 "C:/Program Files/Processing/Processing.exe" cli \
  --sketch="C:/Users/nadra/Documents/GrafKom/VaseDesigner" \
  --output="C:/Users/nadra/Documents/GrafKom/.processing-build" --force --run
```

## 6. Validate an exported STL

```bash
python tools/validate_stl.py docs/samples/vase-default.stl
```

Expected tail: `RESULT: PASS`, exit code 0.

## 7. Problems met while building this project

| Message | Cause | Fix |
| --- | --- | --- |
| `The method fromAxisAngle cannot be declared static; static methods can only be declared in a static or top level type` | Processing compiles `.pde` tabs as inner classes, which reject static methods | made it an instance method and added `rotationAround()` in the sketch |
| `The function isFinite() does not exist` | `PVector.isFinite()` is not in Processing 4.5.7 | explicit `Float.isNaN` / `Float.isInfinite` check |
| `The method join(String[], String) … is not applicable for the arguments (ArrayList<String>, String)` | `PApplet.join` accepts arrays only | small `StringBuilder` loop |
| `Permission denied` when creating `C:\Program Files\Processing` | Program Files needs elevation | elevated `robocopy` |
| HUD text and plan view invisible | `resetMatrix()` removed P3D's default camera, so z = 0 geometry was clipped | call `camera()` before HUD passes |
| `python` not found right after installing | open terminal kept the old `PATH` | new shell, or full interpreter path |

## 8. Folder layout after setup

```
GrafKom/
├─ VaseDesigner/
│  ├─ VaseDesigner.pde  … 8 more .pde tabs
│  ├─ code/controlP5.jar
│  └─ exports/            (STL output, ignored by git)
├─ docs/                   documentation, images, sample STL, reports
├─ tools/validate_stl.py
├─ .processing-build/      build output (ignored by git)
└─ README.md
```
