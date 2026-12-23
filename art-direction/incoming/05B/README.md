# 05B • Clan infantry review

From left to right in the preview, Spear Elder, Shield Wolf, Shield Bear, Sword Chief and Spear Rider. These are the five additional melee roles referenced by src/bells/scenebook.lua. Rider appears on foot for the crowd scene. The 04G Clan Sword Guard already exists. It and the player Captain frame the lineup in Scale.png.

The runtime candidates are the 15 sheets inside walk, hit and collapse. Use manifest.json with exact crowd names. Walk and hit have 48×48 frames. Collapse has two profiles in 96×64 frames at matching actor scale. The standing pose is walk column 0. Use nearest filtering and preserve the documented anchors. Source and Base are unequipped working art. No raised arms or victory cycle.

The preview uses the town square as a backdrop. Playback combines walking, impact and a fall for review only. Equipment is simplified during collapse. No game integration, mounted action, attack or ranged art in this batch. Review rear sword carry separately before production.

Run bash build.sh inside the art branch with Node, pngjs, ImageMagick and ffmpeg. The builder reuses 04G common functions and collapse folds. Check the exports with sha256sum -c sheets.sha256.
