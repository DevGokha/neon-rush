# Neon Rush

A portrait arcade racer built with Godot Standard 4.4.1 and typed GDScript. Play in a WebGL 2 browser. Choose Play, dodge traffic and try to beat your best distance.

- Steer with A/D, the arrow keys or by holding the left or right half of the screen.
- Press Escape or tap pause. Press R after a crash to retry.
- Collect gold diamonds and dodge traffic. A cyan shield absorbs one collision within ten seconds. A second shield refreshes the timer.
- Open Garage or press G from the title screen. Tap a paint swatch or use the arrow keys, then press the action button or Enter. Escape returns to the menu.
- After a crash, retry or return to the menu. You can also pause and choose End Run to bank your coins.

## Scoring and garage

Each whole metre earns one point. Coins add 50 points each. Each pass adds 20 points, or 100 for a close pass within 65 pixels of the other car’s center. Each full minute adds 500 points. The shield removes the car it blocks without a pass bonus.

Coins also go into your wallet once per finished run. Arctic is free. Ultraviolet, Volt and Bubblegum cost 5, 12 and 20 coins. Once unlocked, a paint can be equipped again for free. Changing paint is cosmetic.

Best score, wallet, owned paints and active paint are saved in browser storage for the current site when available. Previous best scores are retained. Closing an unfinished run loses its unbanked coins. GitHub stores the source code. Player progress stays on the current browser.

## Continue from another computer

Sign in to GitHub with access to this private repository. Open **Code → Codespaces** and use an existing codespace or create one if your account has available quota. In a Linux x86-64 terminal run `./web.sh`. Keep forwarded port 3000 private and open it from the Ports panel. Save changes with Git commits and push them so other workspaces can fetch them.

The script needs Bash, curl, unzip, timeout and Python 3. It downloads the pinned Linux editor and matching export templates on first use (about 1.3 GB), imports assets, runs isolated headless race checks, exports Web and serves only the build directory. Stop with Ctrl+C and rerun after edits. Generated files stay out of Git.

For visual editing, import `project.godot` in Godot 4.4.1 and run Race.tscn. Race.gd manages gameplay and input. City.gd draws the skyline. Highway.gdshader draws the scrolling road and parallax city. Profile.gd handles saves and garage purchases. The game uses pre-rendered Blender cars and single-car waves. Audio, mobile packages and online score sync are outside this prototype.

## Credits

[Godot Engine and third-party licenses](https://godotengine.org/license/). Exo 2 by the Exo 2 Project Authors is distributed under the [SIL Open Font License](fonts/OFL.txt).

## Car artwork

Open [the coupe](art/coupe.blend) in Blender 4.3.2 to edit the model. The web build uses transparent PNGs in `cars/` and does not require Blender. The orthographic camera renders at 112 × 192, twice the displayed dimensions. Godot draws the shadow from the sprite silhouette and adds steering tilt and lights separately.

To regenerate the original model and all three paint variants from the project root, run `blender -b -t 2 -P art/coupe.py`. This overwrites the Blender scene and sprites. Save any manual edits separately first.
