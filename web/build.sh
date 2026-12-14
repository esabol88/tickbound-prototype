#!/usr/bin/env bash
# Build the web version of Scyld with love.js, for a phone or any browser.
#   web/build.sh [out_dir]
# Needs Node. The build goes to web/dist unless out_dir is given.
# Mini Medieval is CC BY 4.0 (see art/minimed/license.txt) and is included in public builds.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
root="$(dirname "$here")"
out="${1:-$here/dist}"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT

mkdir -p "$stage/game"
for p in main.lua conf.lua src data maps modes art audio tests; do cp -r "$root/$p" "$stage/game/"; done

rm -rf "$out"
npx --yes love.js@11.4.1 -c -t "Scyld" -m 67108864 "$stage/game" "$out" >/dev/null
rm -rf "$out/theme"
# love.js keeps saves in the browser but only writes them out when the page unloads, which phones skip.
# Let the page write them out too (index.html does it every few seconds and when the tab is hidden).
# Module.FS lets the playtest panel (index.html, ?playtest=1) hand the game its commands as a file.
node -e '
  const fs = require("fs"), f = process.argv[1];
  const a = "window.addEventListener(\"beforeunload\"";
  let s = fs.readFileSync(f, "utf8");
  if (!s.includes(a)) { console.error("love.js changed: save hook not found"); process.exit(1); }
  s = s.replace(a, "Module.syncSaves=function(){FS.syncfs(false,function(err){if(err)Module.printErr(err)})};Module.FS=FS;" + a);
  fs.writeFileSync(f, s);' "$out/love.js"
cp "$here/index.html" "$out/index.html"
cp "$here/touch.js" "$out/touch.js"
cp "$here/manifest.json" "$out/manifest.json"
cp "$here/icon-192.png" "$out/icon-192.png"
cp "$here/icon-512.png" "$out/icon-512.png"
# The game's files go in a script (game-data.js) in place of game.data, so the build also runs where only
# common file types are served (a claude.ai artifact). game.js reads them from there.
node -e '
  const fs = require("fs"), dir = process.argv[1];
  fs.writeFileSync(dir + "/game-data.js", "window.SCYLD_DATA=\"" + fs.readFileSync(dir + "/game.data").toString("base64") + "\";\n");
  fs.unlinkSync(dir + "/game.data");
  const f = dir + "/game.js", a = "function fetchRemotePackage(packageName, packageSize, callback, errback) {";
  let s = fs.readFileSync(f, "utf8");
  if (!s.includes(a)) { console.error("love.js changed: package loader not found"); process.exit(1); }
  s = s.replace(a, a + "\n      if (window.SCYLD_DATA) { var b = atob(window.SCYLD_DATA), u = new Uint8Array(b.length);" +
    " for (var i = 0; i < b.length; i++) u[i] = b.charCodeAt(i); window.SCYLD_DATA = null; callback(u.buffer); return; }");
  fs.writeFileSync(f, s);' "$out"
# What was built, shown small in the corner of the page.
( cd "$root"; echo "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo local) $(git rev-parse --short HEAD 2>/dev/null) $(date -u +%Y-%m-%d)" ) > "$out/build.txt"
# Cache-bust the script tags so phones pick up the new build immediately.
VER=$(cd "$root" && git rev-parse --short HEAD 2>/dev/null || date +%s)
node -e "
  const fs = require('fs'), f = process.argv[1], v = process.argv[2];
  let s = fs.readFileSync(f, 'utf8');
  s = s.replace(/src=\"(touch\.js|game-data\.js|game\.js|love\.js)\"/g, 'src=\"\$1?v=' + v + '\"');
  fs.writeFileSync(f, s);
" "$out/index.html" "$VER"
echo "Built $out ($(du -sh "$out" | cut -f1))"
