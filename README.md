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

## Midnight Circuit

Tap Track (T) to cycle between Neon City, Canyon and Tidal Bay. Tap Mode (C) to switch races. Press Space or tap Nitro for a 2.5-second 50% boost. It recharges in eight seconds. M or Audio toggles both engine and music.

- Endless rewards surviving as far as possible.
- Chase lasts 35 seconds. Change lanes to break the patrol car’s line of pursuit. Boost to reduce heat. Full heat ends the run.
- Rival is a 600 m sprint. The purple AI ghost steers around traffic and slows for obstacles. You can pass through the ghost.

Open Missions (L) for levels and achievements. Runs award 1 XP per metre, plus 50 XP for each first achievement. Every 500 XP earns a level. The daily goal rotates between distance, coins and passes at midnight UTC and pays 200 XP once. The game uses the device clock and credits progress when you end a run.

## Play on a phone

Open [Neon Rush](https://neon-rush-midnight-circuit.pinkwombat32.chatgpt.site/) in Safari or Chrome. Anyone with the link can play without a ChatGPT account. On a new phone, choose **Sign in** or **Create account** before the game downloads. An existing driver session opens the game directly. Registration copies any earlier local guest save on that browser. Sign out by tapping your driver name.

Tap **Steering → Enable tilt** and allow motion access if asked. Hold the phone in a comfortable position. The first valid reading sets straight ahead. Test the live meter, adjust sensitivity and tap **Use tilt steering**. Small movements within two degrees are ignored. A larger tilt turns the car faster. You can pause and choose **Steering → Recenter** or **Switch to touch**. Motion readings stay on the phone. Sensitivity is remembered locally. Tilt is enabled per session.

Hold either side to steer manually, slide your finger across the screen to change direction, and tap Nitro to boost. Manual steering takes priority over motion. If readings stop, motion steering returns to neutral after half a second. Run `node web/test_steering.mjs` for sensor checks. Use portrait orientation. Tap Install Neon Rush on the sign-in or profile screen. If the browser does not offer an install prompt, use Share → Add to Home Screen in Safari or the Chrome menu → Add to Home screen → Install. This is an online web app. Launching from the home-screen icon requires internet access.

## Sign-in and sync

Desktop guests keep their progress in browser storage on this site when available. Sign In → Create account copies the current guest profile into a new cloud account. Choose a unique password of at least 12 characters and save it in your password manager. There is no password recovery. Sign in at the same game URL on your next device. Tap the driver name to sign out.

Finishing a race or choosing End Run saves progress. Garage purchases and paint changes also sync. Wait for Saving to clear before switching devices. Refresh an already-open second device to fetch updates. Simultaneous edits do not merge. If a newer save exists, reload to keep the newer server version. An unfinished run is not transferred.

The public game uses the [Sites deployment](web/hosting/README.md) with a separate database. Only the development preview runs web/server.py behind the cloud HTTPS gateway. Accounts, salted password hashes, session hashes and progress live in .private/profiles.sqlite outside the served folder and Git. Sessions last 30 days. A separate checkout has a separate database. Back up that database privately before replacing the environment. This is a private prototype with client-reported scores and a shared sign-in rate limit. Keep it behind private access. Run `python3 web/test_server.py` to test synchronization with temporary accounts.

## Continue from another computer

Sign in to GitHub with access to this private repository. Open **Code → Codespaces** and use an existing codespace or create one if your account has available quota. In a Linux x86-64 terminal run `./web.sh`. Keep forwarded port 3000 private and open it from the Ports panel. Save changes with Git commits and push them so other workspaces can fetch them.

The script needs Bash, curl, unzip, timeout and Python 3. It downloads the pinned Linux editor and matching export templates on first use (about 1.3 GB), imports assets, runs isolated headless race checks, exports Web and starts the account API alongside the exported game. Stop with Ctrl+C and rerun after edits. Generated files stay out of Git.

For visual editing, import `project.godot` in Godot 4.4.1 and run Race.tscn. Race.gd manages gameplay and input. City.gd draws the skyline. Highway.gdshader draws the scrolling road and parallax city. Profile.gd handles saves and garage purchases. The game uses pre-rendered Blender cars and single-car waves. Pursuit.gd controls the patrol and rival. The web export uses web/shell.html for its opening animation and account dialog. Native runs use local profiles. No Android package is included.

## Credits

Engine and background loops generated for Neon Rush using Sound.

[Godot Engine and third-party licenses](https://godotengine.org/license/). Exo 2 by the Exo 2 Project Authors is distributed under the [SIL Open Font License](fonts/OFL.txt).

## Car artwork

Open [the coupe](art/coupe.blend) in Blender 4.3.2 to edit the model. The web build uses transparent PNGs in `cars/` and does not require Blender. The orthographic camera renders at 112 × 192, twice the displayed dimensions. Godot draws the shadow from the sprite silhouette and adds steering tilt and lights separately.

To regenerate the original model and all three paint variants from the project root, run `blender -b -t 2 -P art/coupe.py`. This overwrites the Blender scene and sprites. Save any manual edits separately first.
