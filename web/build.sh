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
# love.js needs at least the size of the game's files; add 256 MB to run in, in steps of 16 MB.
bytes=$(du -sb "$stage/game" | cut -f1)
step=$((16 * 1024 * 1024))
memory=$(( (bytes + 256 * 1024 * 1024 + step - 1) / step * step ))
npx --yes love.js@11.4.1 -c -t "Scyld" -m "$memory" "$stage/game" "$out" >/dev/null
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
# The game's files are one large game.data. A git host takes no file over 100 MB, so it goes up in parts,
# which game.js fetches and joins. The page's memory is set to hold it, with room to run.
split -b 50M -d -a 2 "$out/game.data" "$out/game.data."
size=$(wc -c < "$out/game.data")
rm "$out/game.data"
parts=$(cd "$out" && ls game.data.[0-9][0-9] | wc -l)
node -e '
  const fs = require("fs"), [dir, parts, size, mem] = process.argv.slice(1);
  const f = dir + "/game.js", a = "function fetchRemotePackage(packageName, packageSize, callback, errback) {";
  let s = fs.readFileSync(f, "utf8");
  if (!s.includes(a)) { console.error("love.js changed: package loader not found"); process.exit(1); }
  s = s.replace(a, () => a + `
      var all = new Uint8Array(${size}), at = 0, i = 0, v = "?v=" + (window.SCYLD_VERSION || "");
      (function next() {
        if (i === ${parts}) { callback(all.buffer); return; }
        fetch("game.data." + String(i).padStart(2, "0") + v)
          .then(function (r) { if (!r.ok) throw new Error("HTTP " + r.status); return r.arrayBuffer(); })
          .then(function (b) {
            all.set(new Uint8Array(b), at); at += b.byteLength; i++;
            if (Module.setStatus) Module.setStatus("Downloading data... (" + at + "/${size})");
            next();
          })
          .catch(function (e) { if (window.onerror) window.onerror("could not load the game data: " + e.message); });
      })();
      return;`);
  // Keeping a copy this large in the browser database never finishes, so the game does not try.
  const c = "cacheRemotePackage(db, PACKAGE_PATH + PACKAGE_NAME, packageData, {uuid:PACKAGE_UUID}, processPackageData,";
  if (!s.includes(c)) { console.error("love.js changed: package cache not found"); process.exit(1); }
  s = s.replace(c, () => "processPackageData(packageData); if (0) " + c);
  fs.writeFileSync(f, s);
  const h = dir + "/index.html", m = "INITIAL_MEMORY: 67108864", t = "<script src=\"game.js\"></script>";
  let p = fs.readFileSync(h, "utf8");
  if (!p.includes(m) || !p.includes(t)) { console.error("index.html changed: memory or script tag not found"); process.exit(1); }
  fs.writeFileSync(h, p.replace(m, "INITIAL_MEMORY: " + mem));
' "$out" "$parts" "$size" "$memory"
# What was built, shown small in the corner of the page.
( cd "$root"; echo "$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo local) $(git rev-parse --short HEAD 2>/dev/null) $(date -u +%Y-%m-%d)" ) > "$out/build.txt"
# Cache-bust the script tags so phones pick up the new build immediately.
VER=$(cd "$root" && git rev-parse --short HEAD 2>/dev/null || date +%s)
node -e "
  const fs = require('fs'), f = process.argv[1], v = process.argv[2];
  let s = fs.readFileSync(f, 'utf8');
  s = s.replace(/src=\"(touch\.js|game\.js|love\.js)\"/g, 'src=\"\$1?v=' + v + '\"');
  s = s.replace('<script src=\"game.js', '<script>window.SCYLD_VERSION=\"' + v + '\";</script>\\n<script src=\"game.js');
  fs.writeFileSync(f, s);
" "$out/index.html" "$VER"
echo "Built $out ($(du -sh "$out" | cut -f1))"
