# Distant backgrounds

- **[DIRECTED]** Detailed pixel painting is allowed for distance.
- **[PROPOSED]** "Distant" means nothing can stand on it, touch it or pick it up, and a wall edge, window or
  parapet separates it from the playable plane.
- **[PROPOSED]** Atmospheric: lower contrast and no near-black outlines, so it does not compete with sprites.
- **[PROPOSED]** A walkway, parapet or floor in a battle picture is not background: it takes the
  characters' pixel density.
- **[PROPOSED, D13]** Large paintings may be scaled with smooth filtering if their aspect is kept.
- Candidates: `art/siege3/sky/watch_sky_01.png`, the war board dusk range, the painted fortress beacon valley.
  The code-drawn lookout vista is much flatter than these.

## Approved direction (2026-12-22)

- **[DIRECTED D11]** The painted fortress sets the immediate environment's pixel density; distant painted vistas are preserved.
- **[DIRECTED D13]** Filtering by asset class; report final transforms including off-screen canvases; fractional scale is reported separately from distortion; documented nine-slices, transient effects and intentional perspective are exempt; no automatic resampling.

Where an older [PROPOSED] line above disagrees, this section holds.
