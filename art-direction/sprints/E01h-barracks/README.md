# SCYLD • E01h barracks
Open SCYLD-E01h.html offline. Cycle individual fittings, toggle wall projects, tap stacks or select Two lost. All lights resets every fixture. E01e bunks are approved. E01h is an art review build.

## Drawing
Use wall/base.png at 832 × 576. Positions in wall.json are top left pixels at this resolution. Divide by two for 416 × 288 world space. The patches are registered to this room. For each of west, east, hearth, glass draw nothing if absent, Cold if installed, or Lit plus Pool if illuminated. Then draw blades, standard, armour, rail and hooks when present. Rail supports loss1–5 and hooks supports loss6–8. The weapon order is illustrative. A loss strips both berths. Draw runner, shadows, then actors and stacks sorted by foot Y as in viewer.template. The runner and actor previews are embedded in the HTML and extracted by preview.cjs. Original source paintings are included.
 
## Scope
Two north lamps. Static floor light pools and approximate local bed lighting. The runner and wall displays retain painted highlights. Three finishes per project. No game changes. Validate collision, depth, saved defender IDs and the stove clue in LÖVE before integration. Preserve the open passage and eight-stack layout over older specifications.
 
## Rebuild
From here with Node, sharp and pngjs run node wall.cjs then node fire.cjs then node finishes.cjs then node preview.cjs then node verify.cjs then node samples.cjs. Verification uses a simulated canvas to check image selection across 81 fixture combinations and all bunk variants. Rendered PNGs are separate sharp composites.

## Restoration preview
Before repairs shows wall/ruin.png alone. Preserve saved furnishing state while previewing. The ruined room is a single plate with baked debris. Check collision independently. Firelight cycles wall/fire.png left to right through sixteen 56 × 48 frames at 100 ms each. Draw at (307,113) in 832 × 576 coordinates only for the burning stove in a repaired room. With reduced motion use the static lit stove. This is a local brightness animation of the painted flames.
