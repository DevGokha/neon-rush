# Private Sites deployment

The deployed game is at [Neon Rush](https://neon-rush-midnight-circuit.pinkwombat32.chatgpt.site). Sites maintains the private deployment checkout, project ID, publishing credentials and production database. This directory mirrors the application adapter. GitHub pushes do not publish a Sites version.

The Sites build uses the Godot browser export, a Worker and the D1 binding DB. The Worker scopes driver profiles to the authenticated ChatGPT visitor. Keep the site owner-only. For updates, retain the existing hosting manifest, D1 binding and applied migrations. A new release should reuse the existing Sites project and game accounts.

After exporting the game and copying the app icons, from the project root, prepare the updated inputs in the existing Sites checkout with the following commands. Set SITE to that checkout first.

```bash
: "${SITE:?Set SITE to the existing Sites checkout}"
cp -R web/hosting/{worker,drizzle,build.mjs,package.json} "$SITE/"
mkdir -p "$SITE/game"
cp build/{index.html,index.js,index.audio*.js,index.pck,app.webmanifest,rush-*.png} "$SITE/game/"
gzip -nc -9 build/index.wasm > "$SITE/game/engine.bin"
(cd "$SITE" && node build.mjs)
```

Publish the resulting Sites source and build through the private Sites workflow. The adapter serves the compressed game engine to modern browsers with DecompressionStream support. Keep personal saves, passwords and session data outside both source repositories.

The original development preview has its own SQLite database. To transfer progress to the live game, select the exported progress JSON under **Optional preview save** during account creation. This import only applies to new drivers. Existing preview credentials are separate.
