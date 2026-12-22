# 04G siege attack review
Each PNG has two rows (right, left), ten 96×64 cells per row. Original 48px actor scale. Anchor (48,63). Nearest sampling. The extended canvas accommodates reach. Use this only in side combat. Do not resize to fit walk cells. Columns 0 and 9 are identical equipped stances, distinct from exploration idle. Column 5 is first contact or arrow release. The arrow is baked through frame 5 only. Combat rules and runtime timing are unchanged. Preview uses 12 fps with rests between actions. Actual engine playback untested.

Top row in preview from left to right
Spear Watch thrust, Captain slash, Beorn axe chop, Osric staff jab, Clan Sword Guard slash.
Bottom row
Wenna shove, Hrefna bow shot, Brand shove, Halvar slash, Garmund thrust.
Equipment is provisional. Garmund uses a spear without a separate shield layer. Osric's staff and both shoves are design proposals.

Run node build.cjs then node preview.cjs in this repository with pngjs, ImageMagick and ffmpeg. Uses sibling 04G-directions and town_square. Review Contact.png at column 5 and Gameplay-1x.gif at native scale.

## Revision 2
Captain, Clan Sword Guard and Halvar ease into the sword ready angle. Beorn has a lower axe ready pose and continuous recovery. Blade-Review.gif shows these four at 3×. No timing changes in the manifest.
