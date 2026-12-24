# SCYLD • Revision 4 • B3 approved by Erik
23 December 2026. Use the third panel in both comparisons. This overrides earlier barracks character display scales. Layout D remains approved. Test other rooms before extending it globally.

- Preserve original 04G 48 × 48 sheets, timing and facing. Draw the cast at 75% in the barracks. The 36 × 36 world frame becomes 72 × 72 screen pixels at 2×. Visible standing height varies with the pose.
- Match the study by sampling the source directly into the final target with nearest filtering. Snap final positions to whole screen pixels. At 2×, the frame top left is 36 px left and 72 px above the bottom-center edge of the standing cell. Keep the actor's existing foot contact and depth key. Do not scale collision or movement.
- Keep 32 × 32 grid, eight 60 × 64 stacks and camera unchanged. Check the stove approach, passing behind the bunks, doorway and adjacent soldiers in motion. Look for uneven edges at 1.5× sampling. Report matched in-game captures before widening scope.
- Approval covers visual scale only. The repeated bunk in the study is a placeholder. Retain hand-painted lighting variation. No engine changes made.
# SCYLD | Art direction and decision record

Archived revision 2 · 23 December 2026 · E01 Barracks · Owner of approvals: Erik Sabol

## Read this first when resuming

Use this file as project context alongside the actual pictures in the companion ZIP. The generic Game Art Direction Playbook covers the workflow. This file records SCYLD decisions. Read the current project handoff and check the game revision before implementation. If a newer explicit decision supersedes a rule, record the replacement and its scope. Keep prior decisions legible. Never infer approval of every detail in a picture from approval of its style.

**Current state.** Erik approved the latest integrated painting for style and D for layout. The new bunk rendering, exact layer exports, restoration transitions, lighting implementation and in-game depth sorting still need production proof. E01c now supplies the corrected master, shell and scale check. See the revision note below.

Erik directs and approves. ChatGPT creates the artwork and reviews visual continuity. Claude Code prepares guides, integrates, validates and returns captures. Keep implementation changes separate from art studies.

## Reference order

Open these at gameplay size first. Each answers a different question.

1. [Integrated painting](references/01-painting.png) governs brushwork, light, colour and how the bunks belong to the room. Its lower mattresses and rug alignment need correction. It is a flattened concept.
2. [Centered stove concept](references/02-architecture.png) governs the architecture, open east passage, bare side walls and stove inset. Its earlier furniture dimensions and layout are obsolete.
3. [Layout D](references/03-layout-D.png) governs eight larger stacks and spacing. Use the painting for surface treatment. The figures demonstrate the intended scale.
4. [Rejected isolated rendering](references/04-rejected-render.png) shows attractive individual details that became conspicuously computer-generated in context. Do not use as the style anchor.
5. [Rejected low-resolution trial](references/05-rejected-low-res.png) shows detail loss and mismatched procedural curtains and chests. Keep only for diagnosis.

If the images are unavailable, retrieve the companion archive before attempting a close match. Do not reconstruct the style from adjectives alone.

## The central lesson

When Erik said the beds looked “too pristine,” he meant the **rendering language**. The background looked hand-painted or hand-coloured. The props looked independently computer-rendered. Adding grime, patches or damage to the same glossy rendering missed the point. A fully restored room can be beautiful and carefully maintained.

Compose the finished room first. Use the same scale of painted marks, selective definition, colour shifts and shadow shapes across timber, textiles, metal and architecture. Let a dark bedpost recede into the floor. Reserve a bright edge for the side catching light. Don't outline every surface with an equally bright highlight. Keep the 04G characters crisp and legible against this painted world.

In E01 the second upper bunk catches stove warmth. The third catches cool window light. Outer stacks fall toward violet shadow. Use modest variation in folds, pillow angles and hems. Avoid eight identical highlights, creases or patches. Avoid photoreal fabric noise, uniform studio lighting and shiny bevels. Resolve the whole room at actual display size before judging a prop enlarged on transparency.

## Fixed direction for the fortress

- Keep the playable campaign, independent restoration ledger, saves, navigation and painted siege presentation. The prototype supplies art references. Its floor plans do not automatically replace campaign maps.
- Campaign grid 32 × 32. Approved 04G character frame 48 × 48 with local foot pixel (24,47). Captain about 44 px tall. Apply B3 in the barracks. Keep painted texture resolution independent of logical world size.
- Oblique view with square ground cells, parallel edges, upright posts and consistent visible top depth. Avoid converging perspective and nonuniform stretching.
- North wall carries windows, doors, lanterns, banners, racks, memorials and decorative architecture. East, west and south walls stay bare except for structure. Side exits are gaps through the wall with continuous flooring and a readable threshold. No pasted-on frontal arch or door leaf. Keep openings readable without UI.
- Center a stove and flue under the keystone of their own inset. Check comparable nested details against their local architectural frame.
- Place props where someone would actually use them. Keep loose candles and decorative clutter off walking routes. Use floor wear, light and personal effects to make the room feel inhabited.
- Defenders use crimson. Enemy clans use deep forest green toward black. Use shape and equipment to preserve identity at small sizes. Keep named faces, apparent age, costume and anatomical left/right consistent between modes.

## E01 geometry and corrections

| Item | Current decision |
|---|---|
| Canvas | 416 × 288 world pixels, including 64 px extra north headroom. Reference display 832 × 576. |
| World mapping | Canvas equals world minus (320,2464). Cell top left is ((tx−10)×32, (ty−79)×32+64). |
| Entrance | East transition (22,82). Keep open when passable. Retire the earlier 48 × 72 upright door proposal. |
| Bunks | D. Eight double stacks, four per row. Each 60 × 64 world px. Earlier 44 × 50 and six-stack variants are superseded. No additional stacks at higher tiers. |
| Placement | Bottom-center edge anchors at x = 64, 160, 256, 352 and y = 160, 256. Horizontal clear space between envelopes is 36 px. |
| Bedding | Both mattresses, blankets and support rails run to the far post behind the ladder. Inspect the spaces between rungs on every variant, especially the lower berth. |
| Runner | Minor correction requested. Center by eye within the aisle between rows. The nominal aisle spans y = 160–192. Use y = 176 only as a starting guide. Perspective, bunk height, overhang and shadows can make unequal visible strips of floor look centered. Judge the full room at play scale. Do not enforce equal pixel margins. Keep the east path clear. |
| Interaction | Proposed repaired hall interaction at chimney (15,79) from (15,80). Check visibility behind the upper row. Preserve ruined heap interaction at (16,82) if still used by current code. |

The included proposed-layout-D.json is a trial placement, not proof of current game collision. With two blocked ground cells per stack, a grid-only check reached all 39 remaining interior cells from (21,82). Verify actual actors, visitors, interaction triggers, camera clipping and saves. Tall art can overlap a walkable cell. Sort by ground contact. Test passing in front and behind. A flat preview cannot establish collision correctness.

## Production method

1. Obtain aligned floor, collision, transition, interaction, object-envelope and character guides from current game data. Freeze the geometry for the trial.
2. Approve a composed painting. Use the latest E01 composition for lighting relationships. Make the corrected scene before manufacturing a library of isolated objects.
3. Preserve a clean floor and shell beneath removable art. Extract or repaint matching pieces using the scene as the direct reference. A newly generated empty room can drift. Register it against the approved scene and inspect seams.
4. Give the bunk a shared painted base, curtain and locker states, contact shadow, and local light treatment. Use painted replacement patches where an item reveals hidden fabric. Keep unaffected pixels stable. Use code for alignment, masks, export and checks. Avoid substituting mechanically drawn art details.
5. Keep fixed architectural shade in the shell. Give switchable sources separate authored pools, beams and receiver highlights. A bunk under the window needs a different light response from one under the stove. Turning a source off must remove its contribution. Use local masks or placement variants as needed.
6. Trial source density is 240 × 256 per 60 × 64 stack. At 2× show it at 120 × 128 with appropriate painted-art filtering. Avoid first reducing to a 60 × 64 texture. Render 04G figures independently with nearest filtering. Verify the final framebuffer. Higher source resolution alone did not fix the rejected style.
7. Test one stack next to the captain and in two distinct light zones. Then assemble all eight. Compare against reference 01 at normal zoom. Return a side-by-side crop and the complete room. Only then expand production.

## Restoration and storytelling

Keep the seven separate projects for glazing, stove, bunk curtains, watch flag, west lockers, east lockers and barracks rug. Check the current game definitions for costs, dependencies and finishes. Curtains affect each bunk. Each bank of lockers affects its own four stacks. Avoid extra freestanding chests. A tier upgrade should visibly reward progress while leaving unpurchased features absent. Keep the tier runner and independent rug logically separate even if they share a visual treatment in the concept.

Keep eight fixed memorial hooks and stable defender-to-bunk assignments. A fallen defender's weapon and an emptied berth should tell the story quietly. Folded bedding, removed personal effects and a closed locker are proposed details. Verify that the right hook and bed change together and that all valid states remain readable. Avoid adding explanatory UI unless playtesting shows a need.

## Review checklist for every new family

- Can the furniture perform its function? Compare a reclining figure to usable mattress length, a seated figure to seat and tabletop, and the tallest standard figure to the doorway. Include ladder clearance, headroom and steps. Outer dimensions alone proved misleading.
- Compare the prop in the room, beside a person, then alone. If it looks pasted on, examine lighting direction, shadow colour, edge sharpness, repetition and mark size before changing materials or increasing resolution.
- Check empty, occupied, crowded, ruined, restored, mixed, memorial, daytime and evening states. Toggle each feature alone. Inspect contacts, silhouettes and occlusion at camera edges.
- Verify frame dimensions, anchors, alpha, naming, dependencies and registration. Distinguish a file check, a mockup, a grid test and a verified game capture.
- For character motion compare weapon lengths with approved heroes. Side spears travel beside the hip. Check rear sword angles, wrists through recovery, pelvis-to-leg continuity in falls, back-layer pops and held items. Omit exaggerated final arm raises. Review slow, normal and transition frames.

## Update after every decision

Append date, decision, affected files, exact scope, reason, superseded approach, remaining tests and next task. Update the summary and reference index. Carry the new version into future sessions with the pictures. Do not silently replace an approved source. When context is missing, ask for the file or the one unresolved decision instead of reopening the whole style discussion.

### Handoff prompt

> Read SCYLD-Art-Direction.md, inspect references 01–03 and compare against the rejected studies. Check the latest handoff for changes. Preserve the accepted D layout and integrated painted look. Continue with the first unresolved task. Report what you actually verified and update this record when I make a decision.
# E01c • Review candidate, December 23
Master and shell are 1500 × 1049 source paintings. Master extends the red blankets behind the lower ladder rungs and adjusts the runner by eye. Shell removes contents and directed lighting. Both remain art references pending game-grid registration. Preserve the approved D coordinates in proposed-D.json. Do not replace the map with a flattened painting.

Scale preview uses a centered aspect-preserving crop to 832 × 576, composited with original 04G sprites at integer 2×. No sorting or collision is simulated. The outer stacks sit too far inward in the painting. In particular the upper right stack overlaps Garmund at (19,81). Its painted left edge is approximately x=303 world compared with target 322. Reposition independent stacks to D anchors rather than moving residents to conceal the error.

Alignment.csv compares master to shell only. 49-pixel square greyscale patches searched ±10 source pixels. Seven landmarks match within one pixel per axis. Stove crown match is weak because the flue is gone. Check manually before masking. Avoid subtracting paintings directly as textures differ.

Next proof: isolate one upper stack at the D envelope and test its lit/unlit appearances, post clearance, curtain and locker. Compare to master. Keep rug placement optical. No production approval or game changes.

## Revision 3 • E01d trial, pending review
# E01d • Upper stack 02, visual test
Open SCYLD-E01d.html offline. The 16 stills cross four furnishing states, two lighting studies and two 04G positions. Evening swaps the entire background between reference paintings. It is not a stove-only simulation. The stationary captain moves between cells (13,81) and (15,80). At the stove, check how much of the face is hidden. Test an outline or a proximity fade in game if needed.

Use states/{ambient|lit}-c{0|1}-k{0|1}.png. c = bunkCurtains. k = lockersW for stack 02. Choose one PNG per stack. Render 240 × 256 source to 60 × 64 world or 120 × 128 on a 2× target, filtered separately from nearest 04G. Use world anchor (160,160), local bottom edge (30,64). Draw trial shadow_world.png first. Sort the bed at y=160. Proposed grid data only.

Source is the E01c master crop (454,321) size 240 × 256. Contours are traced. The fully furnished lit export retains original RGB wherever visible. The painted reveal fills only the curtain zone. Unlit colours approximate a reduction of baked warm light. Interpolate matching states for a trial fade. Do not stack textures. No engine changes or release approval. Run node export.cjs with sharp and pngjs to reproduce eight states. Preview files are separate.

## Revision 5 • E01e candidate, awaiting review
# E01e • Eight barracks stacks, review build
Open SCYLD-E01e.html offline. Tap individual beds to toggle memorial states. The residents are scale references only. They are not bound to fallen identities. The gold buttons toggle projects, the sample cast and the time-of-day study.

## LÖVE handoff
Use layout.json for row-major IDs, anchors, proposed collision and east/west groups. Choose one PNG per stack. No stacking or tinting required.
    
    local path = ("textures/%02d/%s-%s-c%d-k%d.png"):format(id,
        evening and "lit" or "ambient", fallen and "empty" or "made",
        bunkCurtains and 1 or 0, projects[item.locker] and 1 or 0)

Use actual game project booleans. Bind each stack to one defender. Both berths are stripped on a loss. Curtains and a closed footlocker stay if restored. Preserve the eight memorial hook associations for the wall pass. Art is location-specific. Avoid exchanging stacks between light zones.
Each 240 × 256 transparent frame covers 60 × 64 world units. Use source bottom center (120,256), draw quarter scale in world coordinates, sort by anchor Y. Draw shadow_world.png below all actors at 60 × 64. Render directly at target resolution with linear sampling on paintings. Use B3 04G sheets at 0.75 world scale, nearest, foot snapped. Keep collision unchanged until tested.
Production candidates are the textures, shadow and layout only. Other files are review material. Check passage to the stove, blocked cells, depth transitions, loaded saves and restoration toggles in the playable branch.

## Reproduction and limitations
node build.cjs, node preview.cjs, node verify.cjs with sharp and pngjs. Checks compare lit fully restored RGB to master crops under the retained alpha mask, check 240 × 256 frames and bound changes to the locker and curtain areas. verify.cjs tests texture selection under a simulated DOM. No browser or engine testing claimed.
The made beds retain their original folds. New painted imagery fills hidden portions and stripped bedding. Location 07's exposed locker comes from the memorial painting. Ambient shading is an approximation. Evening swaps background studies, including wall furnishings. The rug, shell and actors are context. Independent room lighting, animated fire, ruined room and wall hooks are outside this furnishing pass.

## E01f • North wall
Erik approved E01e. Keep eight full-length double bunks, ladder in front of the lower mattress, B3 characters at 75%, and optical runner alignment. Keep the east passage clear. Decorations belong on the north elevation only. Center the stove inside the arch. Match the painted wear and color variation in the wood. Preserve the wall silhouette when fittings disappear. Separate fitting state from light state. A fallen defender leaves a bare stack and one hanging weapon. Confirm weapon identities against the roster before binding.

## E01f2 • Memorial weapons
Keep the memorial rack quiet. Use matte blued iron, rubbed leather and aged bronze. Reserve bright gold for the ceremonial display above. Check all eight together at gameplay scale in both lighting states.

## E01f3 • Paint fixtures in place
Paint directly into crops of the approved room. Retain broken warm flecks, irregular purple iron edges and contact shadows. Export feathered patches specific to each hook. Recoloring isolated inventory art lost the grain at gameplay size.

## E01g • Restoration
Retain the eight bunk positions through ruin and repair. Keep debris off travel routes. The memorial art in E01f3 is approved. Restrict the stove flicker to the firebox.

## E01h • Finishes
Use the existing finish indices. Dye only curtain cloth, runner and standard. Keep red quilts, warm fire and faction cues. Window and stove decorations share metal and glass motifs. Preserve separately selectable locker banks. Review each new material against the approved first finish.
