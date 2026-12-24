# Neon Rush

A portrait arcade racer built with Godot Standard 4.4.1 and typed GDScript. Play in a WebGL 2 browser. Choose Play, dodge traffic and try to beat your best distance.

- Steer with A/D, the arrow keys or by holding the left or right half of the screen.
- Press Escape or tap pause. Press R after a crash to retry.
- Each metre earns one point. Browser storage keeps the best score on that browser and origin when available.

## Continue from another computer

Sign in to GitHub with access to this private repository. Open **Code → Codespaces** and use an existing codespace or create one if your account has available quota. In a Linux x86-64 terminal run `./web.sh`. Keep forwarded port 3000 private and open it from the Ports panel. Save changes with Git commits and push them so other workspaces can fetch them.

The script needs Bash, curl, unzip, timeout and Python 3. It downloads the pinned Linux editor and matching export templates on first use (about 1.3 GB), imports assets, runs isolated headless race checks, exports Web and serves only the build directory. Stop with Ctrl+C and rerun after edits. Generated files stay out of Git.

For visual editing, import `project.godot` in Godot 4.4.1 and run Race.tscn. Race.gd manages gameplay and input. City.gd draws the skyline. The first build uses procedural art and single-car waves. Blender models, audio, mobile packages and online score sync are outside this prototype.

## Credits

[Godot Engine and third-party licenses](https://godotengine.org/license/). Exo 2 by the Exo 2 Project Authors is distributed under the [SIL Open Font License](fonts/OFL.txt).
