## 04G standing approval • 2026-12-22

Erik approved Wenna, Hrefna, Brand, Halvar and Garmund at d0625c8. Preserve these five 48×48 stances alongside the original five. Verify approved.sha256 in each of 04G-study and 04G-roster. Next prepare motion tests using the new five. March v4, runtime scale and integration remain pending. Earlier review requests below are historical.

# SCYLD • Winter roster • 04G

Review Board.png, then Native.png. The top row is locked. The lower row is approved. Keep Hall is a composite with the existing sound-state backdrop. Motion.gif and Motion.mp4 compare the **original five only**, using the unchanged March v4 sheets. The forward motion resets between excerpts. This is an art test, not a game capture.

## Candidates in reading order

| File | Keep / siege / other | Distinguishing detail and watch point |
|---|---|---|
| Wenna.png | wenna / d | Cream linen, dark braid, herb pouch. Keep the lean adult face distinct from Hrefna. |
| Hrefna.png | archer / f / sella | Auburn hair, olive cloak and quiver. Bowstring nearly disappears at 1×. Preserve bow side. |
| Brand.png | dell / burned villagers | Grey temples, exhausted eyelids, frayed ochre. Eyes manually clarified. Check age against portrait. |
| Halvar.png | hal / k | Hood, stubble, tapered horn. The band reads better than its strap at 1×. |
| Garmund.png | garm / g / aldo | Dark complexion, black beard, nasal helm, crimson, round shield. Add spear only in an equipment pose. |

Each PNG is one front-facing 48×48 RGBA frame with binary alpha. Occupied rows 3–46, anchor (24,47), bottom row clear. No new direction, attack or walk frames. Source.png is an untouched generation, including uncorrected eyes. Use the individual files for review. Preserve the approved five and the 32 px environments.

## Inventory at 31bb48e

- roles.csv contains 311 scoped records, not a count of unique people. Filter by family. The 54 Bells entries are eight core defenders, 32 recruits, seven Unsung and seven host roles. Siege6 has 25 host unit art families. Pack entries need usage confirmation. Do not count them as 25 extra live enemies.
- bindings.csv contains 561 Lua table entries including alternate tile resolution, roster IDs and borrowed sprites. Numeric IDs are strings. Import columns as text. Source keys may be symbolic. Home IDs identify legacy costume choices.
- identities.csv contains 132 registry links for 31 identities, retaining historical conflicts. variants.csv indexes 580 audit images from relevant packs, including atlases and support files. These two files preserve audit evidence, not proof of current display.
- The tables overlap. 73 pool names include alternate names for 26 Siege Mode recruits. The 32 crowd figures comprise 12 villagers, 10 defenders and 10 attackers. The same figure can serve multiple people. Procedural arrangements and player names cannot be enumerated as unique individuals. No runtime coverage claim.

## Conversion order for Claude Code after approval

1. Key by mode plus actor ID, then map to one identity. Never merge by an English name or a bare Lua key. Home bram is the carpenter, recruits.bram is Beorn. Folk wenna is Leofgyth. Brand's dell uses roster 10 in the tile lookup, also Aelfwyn in Siege Mode. Preserve the latter. Sorhwine has dedicated keep7 and siege7 art. Dunnmaw has no book sheet and uses two posts. Check custom sizing before assignment.
2. src/bells/scenebook.lua heroFigure selects explicit sheets before PEOPLE or HERO_CROWD. Replace f/Bow-Scout, d/Man-Crofter, k/Sword-Captain and m/Axe-Forester with Hrefna, Wenna, Halvar and Beorn only once side actions exist. Separate rank-and-file company animations are still required. Host axes currently borrow swords and slingers borrow bows. Check the portrait flip in src/bells/board.lua and figure flip in scenebook.lua. Do not flip Beorn's patch.
3. Cover the captain's carry, hurt and upper-room poses, the 14 keep specialists and seven Unsung, then prologue, named companies, merchant and civilian roles. Add dedicated left and right for asymmetry. Keep the crowd contract of four walk and run directions plus standing. Replace legacy cheer with a grounded reaction. Cover work pairs and siege run/attack/hit/death separately. All unconverted humanoid families need 04G treatment. Review beasts, art-only packs and the non-character keep actor separately.
4. No production replacement yet. Use nearest filtering, integer origins and a separate logical footprint. Compare 2× (96) and 3× (144) with old 4× (128). Check actual visible height, collisions, shadows, doorways, overlaps and labels. No fractional squeeze. Request matched captures of inn, keep, below, muster, watch, clashes and retreats on desktop, web and phone. Check eyes, horn, quiver and shield at 1×. Have Erik approve motion and scale separately.

## Reproduction
Run inventory.py from repo root with Python and texlua. In this folder run bash prep.sh, bash board.sh, bash motion.sh, then python verify.py with ImageMagick, DejaVu, FFmpeg and Pillow available. Scripts use temporary files under /tmp. Motion uses the original playback schedule in ../04G-motion/README.md. Original animation review covers 160 cells. Brace intentionally holds. Look at the short stride and sword overlap in motion before extending. Production artcheck reported 0 new hard failures and 50 existing, with changed draw inputs. It does not validate incoming art.
