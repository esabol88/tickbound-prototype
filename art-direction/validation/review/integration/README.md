# Integration 01 (2026-12-23, branch art/integration-01)

Ten approved files installed: P1-P5, C2, C3, W1-W3. Source and installed hashes are in
`../../data/decisions.v1.json`. Eight are byte copies. `bells/07.png` and `bells/42.png` are scaled from the
1254 px masters to 360 px. No game code changed.

**Verified:** art check 0 new hard failures, 11 old ones resolved (alpha 3, superseded 5, shared face 3);
art tests 41 pass; game tests 142 pass; the game's `portraitPath` returns the three new portraits for Brand,
Hrefna and Beorn; the muster shows the new Wenna and Halvar (`before-after.png`).

**Not seen on screen:** Brand, Hrefna and Beorn portraits in dialogue, war board or muster; Garmund and Beorn
compact portraits in the keep talk box; the three work strips; other window sizes; web, Windows, macOS, phones.

## Portrait screens (`screens/`)

Staged in a throwaway copy and drawn by the game's own code: dialogue (Brand, Hrefna, Beorn), war board panel
(same three) and keep talk box (Garmund, Beorn). All show the new files. For the war board, the recruit was
swapped onto Garmund's slot, so two panels still print "Garmund"; that is the staging, not the game.
The three work strips have no loader in the game code, so no screen shows them.
