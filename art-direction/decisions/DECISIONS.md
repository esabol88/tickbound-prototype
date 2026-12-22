# Decisions

**All fifteen were answered on 2026-12-22** (D1:1 D2:1 D3:2 D4:1 D5:1 D6:1 D7:1 D8:2 D9:1 D10:1 D11:1 D12:2
D13:1 D14:1 D15:1, with qualifications in `LOG.md`). The table below is the question record.

Each had a board with numbered options in `../sprint2/boards/decisions/`.
Answer in the form "D1:1, D2:2, ...".

| # | question | options | recommended | why |
|---|---|---|---|---|
| D1 | Which portrait rendering is canonical? | 1 soft painted, 2 pixel-cluster | 1 | Closest to "painted"; leaves pixel art its own job. Costs about 20 new paintings. |
| D2 | Garmund's beard | 1 dark, 2 grey | 1 | The painting leads. |
| D3 | Osric's age | 1 older, 2 young | 1 | The painting leads, and it keeps him apart from Pell. |
| D4 | Who is Wenna? | 1 herbwoman, 2 surgeon, 3 both | 1 | Story text says "she". |
| D5 | Who is Halvar? | 1 gatekeeper, 2 armoured captain | 1 | Matches the written role and has a sprite. Weaker evidence than D4. |
| D6 | Hrefna and Beorn | 1 keep art, 2 war-board faces | 1 | Matches the story; war-board faces belong to others. Also say: eyepatch for Beorn, yes or no. |
| D7 | Brand | 1 new male portrait, 2 change the story | 1 | A story fact should not be changed by a borrowed picture. |
| D8 | Faction colours | 1 as now, 2 as directed, 3 crimson and dark non-green | 2 | It is your stated direction. Option 3 is cheaper. |
| D9 | Shared construction | 1 captain family, 2 chibi, 3 slim crowd | 1 | Direction 3. Most soldiers and villagers would be redrawn. |
| D10 | Baseline row | 1 row 30, 2 row 31 | 1 | One sheet moves, not dozens. It edits the reference itself, so say no if the captain is frozen. |
| D11 | Environment reference | 1 painted fortress, 2 tiles, 3 full-resolution painting | 1 | Exact pixel match with the captain. |
| D12 | Interface language | 1 navy and gold, 2 flat gold rule, 3 painted gradient | 1 | Largest component set. This one is taste; the evidence does not settle it. |
| D13 | Large-source art | 1 filter backgrounds and re-export the rest, 2 re-author, 3 leave | 1 | Removes the visible faults for the least work. |
| D14 | Master captain file | 1 game sprite, 2 source sheet with gold tower | 1 | It is what the game has shown; say 2 if the tower belongs on the cape. |
| D15 | Shared faces | 1 exclusive, 2 shared allowed | 1 | One name, one face. |

## Still open

- Which eye Beorn's patch covers (the only source, `art/bells/71.png`, shows his left).
- The captain's painted portrait: awaits Erik's brief.
- Prop height guide: proposed only.

## Smaller questions, no board

- Do named defenders keep green cloaks if attackers become near-black green? (Freawyn, Hrefna)
- Should the captain have a painted portrait, and if so who describes the face? None exists.
- Is there a design bible outside the repository?

## Not artistic, noticed on the way

The ids `hanna` and `bram` mean Eadburh and Beorn on the war board, but the keep also has a Hanna and a Bram.
The roster file named "Old Rusk" is used for Old Hunlaf. These are naming hazards in code, not changed here.
