# SCYLD 04G motion test

Five front-facing tests using the approved 04G standing references. Review only. Preview composited over town_square/base_sound at 4× nearest neighbor, 192 px per cell. This is larger than a 128 px cell. No runtime scale decision or integration.

Each transparent sheet uses 48×48 cells. Foot anchor (24,47). Rows from top, zero-based columns.

- Idle and blink uses 0–15 at 8 fps. Offset each actor by three frames.
- March uses 0–7 at 8 fps. Move the actor separately. The preview travels 32 display pixels per second.
- Brace uses 0–7. Play 0,0,1,2,3,4,4,4,4,5,6,7 at 6 fps.
- Remaining cells are blank. Repeated frames hold poses. Watch the sword overlap, boots and cloak edges before extending to other directions.

Run build.py from the parent of a checkout named repo with Python, Pillow, DejaVu fonts, ffmpeg and writable /mnt/data to reproduce the preview.

Revision 2 fixes the boot seams. All 160 frames preserve the approved cuff pixels in rows 38–40. March lifts the soles by up to two pixels. Spear and sword hands stay planted relative to the body origin.

Revision 3 keeps the tunic fixed during the march and moves the head, free hands and feet. Idle and brace unchanged.

Revision 4 anchors marching sleeves and limits the free wrist motion to one pixel. Weapon grips stay fixed.
