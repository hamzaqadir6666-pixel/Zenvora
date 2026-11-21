# Sandbox engine test build

The development sandbox could access Godot's GitHub API and source archives, but not the redirected official binary/template download host. To run the project rather than merely inspect it, an engine build was started from the verified `4.7.2-stable` tag.

Source: https://github.com/godotengine/godot/tree/4.7.2-stable

Local ignored location: `../.tools/godot-4.7.2-stable` relative to the FINBOUND project directory.

Command used from the source root:

```sh
../venv/bin/scons platform=linuxbsd target=editor \
  dev_build=no debug_symbols=no optimize=none \
  x11=no wayland=no vulkan=no opengl3=no \
  alsa=no pulseaudio=no dbus=no speechd=no fontconfig=no udev=no \
  module_mono_enabled=no module_openxr_enabled=no module_betsy_enabled=no -j2
```

SCons was installed into an ignored Python virtual environment. The sandbox did not contain pkg-config, so a minimal local probe shim reported a version but no system packages; optional OS integrations were disabled, and the engine uses its bundled dependencies. This is a **test-only headless build**, not a production editor or Windows export template.

It can exercise scene construction, GDScript, physics, input actions, audio resource initialization, saves and progression. It cannot establish rendered visual quality, audible quality or Windows compatibility. Future production QA must use an unmodified official desktop build with normal display, graphics and audio drivers.

The engine source/intermediates are deliberately excluded from version control and the source-game delivery. A normal Godot 4.7.2 installation opens the project without these development tools.
