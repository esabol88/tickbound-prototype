# Character identity registry

Descriptions are visual judgements from the current art. Ages are apparent ages, not story facts.
Where pictures disagree the conflict is listed. Approved directions (Sprint 3) are marked; no file is approved.

Characters with a major conflict (5): Hrefna, Beorn, Wenna, Halvar, Brand.

## The captain (player; default name Ecgwulf)

`data/tiles.lua hero*` · board: `../sprint2/boards/characters/captain.jpg` · decision D14

**Approved direction (no file approved):** Plain-caped in-game captain is the construction reference (D14). Portrait awaits Erik's brief.

| trait | description |
|---|---|
| apparent age | young adult (sprite only) |
| build | slight; large head, about 2.2 heads tall |
| facial features | dark eyes, one pixel wide each |
| complexion | light |
| hair | near-black, tousled, navy highlights |
| clothing | navy tunic, silver shoulder, gold belt, brown boots, long plain red cape/scarf |
| equipment | none carried |
| distinguishing | red cape; no painted portrait exists |
| described from | upper/Actor/captain32.png |

Conflicts: 
- No painted or pixel portrait of the captain exists anywhere in the repository.
- Source sheets put a gold tower on the cape; the game sheets remove it (tools/cuthero32.py).
- A second design (captain_v2) was drawn and set aside.

Proposed (not approved): sprite `A5402` art/upper/Actor/captain32.png

## Garmund

`recruit id aldo` · board: `../sprint2/boards/characters/garmund.jpg` · decision D2

**Approved direction (no file approved):** Dark beard (D2).

| trait | description |
|---|---|
| apparent age | 40s-50s |
| build | broad neck and shoulders |
| facial features | heavy brow, scar on cheek, full beard |
| complexion | tan-brown |
| hair | dark beard; grey in the keep portrait |
| clothing | conical riveted helm with nasal, mail, crimson cloak, round brooch |
| equipment | spear (sprites) |
| distinguishing | helm and nasal; crimson cloak |
| described from | siege/heroes/Garmund.png |

Conflicts: 
- Beard colour: dark in the painting and siege board, grey-white in the keep portrait and keep sprite.
- Helm: purple-grey smooth painting vs riveted iron pixel versions.

Proposed (not approved): painted `A4875` art/siege/heroes/Garmund.png, sprite `A4619` art/people32/garmund.png

## Osric

`recruit id tam` · board: `../sprint2/boards/characters/osric.jpg` · decision D3

**Approved direction (no file approved):** Young adult farmer, straw hat, understated smile; painting is a likeness reference (D3).

| trait | description |
|---|---|
| apparent age | painting: 30s; pixel: late teens-20s |
| build | lean |
| facial features | painting: stubble, closed half-smile; pixel: freckles, open grin |
| complexion | light tan |
| hair | sandy blond, shaggy |
| clothing | straw hat, crimson wrap cloak, round brooch, pale shirt |
| equipment | pike (sprites) |
| distinguishing | straw hat |
| described from | siege/heroes/Osric.png |

Conflicts: 
- Age and expression differ between the painting (older, stubbled) and both pixel portraits (young, freckled).

Proposed (not approved): painted `A4876` art/siege/heroes/Osric.png, sprite `A4623` art/people32/osric.png

## Freawyn

`recruit id mirel` · board: `../sprint2/boards/characters/freawyn.jpg` · decision D15

**Approved direction (no file approved):** A separate archer from Hrefna; olive cloak, distinct silhouette.

| trait | description |
|---|---|
| apparent age | 20s |
| build | slim |
| facial features | straight nose, serious, freckles |
| complexion | light olive-tan |
| hair | brown; long braid over one shoulder |
| clothing | olive-green hooded cloak, brown leather strap |
| equipment | bow (16px and sprite) |
| distinguishing | braid; green cloak |
| described from | portraits/Freawyn.png |

Conflicts: 
- Her war-board figure (roster 32) has loose black hair and a green tunic; her 16 px face is black-haired with a red band.
- roster/portraits/32 is a different curly-haired painting, and Siege Mode gives that face to 'Eadgyth'.
- No pixel-art portrait exists.
- Green bowwoman design is close to Hrefna's keep portrait (braid, green cloak): the two can be confused.

Proposed (not approved): painted `A4704` art/portraits/Freawyn.png, sprite `A4618` art/people32/freawyn.png

## Cuthred

`recruit id cuthred` · board: `../sprint2/boards/characters/cuthred.jpg`

| trait | description |
|---|---|
| apparent age | 40s |
| build | gaunt |
| facial features | lined face, stubble, pale eyes, tired upward look |
| complexion | ruddy |
| hair | russet with grey streak, unkempt |
| clothing | slate-blue ragged cloak, brooch, strap |
| equipment | shield on back (keep portrait) |
| distinguishing | grey streak; upward gaze |
| described from | portraits/Cuthred.png |

Conflicts: 
- Consistent across portraits. The keep portrait adds a shield.
- Name plate trade is 'drill-master' in the keep and 'who looked for you at the ford' on the war board (story, not art).

Proposed (not approved): painted `A4703` art/portraits/Cuthred.png, sprite `A4616` art/people32/cuthred.png

## Ealhstan (Old Ealhstan)

`recruit id hesk` · board: `../sprint2/boards/characters/ealhstan.jpg`

| trait | description |
|---|---|
| apparent age | 60s-70s |
| build | broad |
| facial features | hooked nose, deep lines, long moustache and beard |
| complexion | weathered tan |
| hair | long white mane |
| clothing | painting: pale fur mantle, gold brooches; pixel: crimson cloak with fur; keep: adds iron cap |
| equipment | none visible |
| distinguishing | white mane and beard, fur mantle |
| described from | roster/portraits/62.png |

Conflicts: 
- Mantle: pale fur and no red in the painting; crimson in the pixel versions.
- Headgear: iron cap only in the keep portrait and keep sprite.
- The painting is a roster figure ('Elder Sablefur') chosen for him.

Proposed (not approved): painted `A4836` art/roster/portraits/62.png, sprite `A4621` art/people32/old_ealhstan.png

## Hrefna  (MAJOR CONFLICT)

`recruit id sella; keep sheet 'archer'` · board: `../sprint2/boards/characters/hrefna.jpg` · decision D6

**Approved direction (no file approved):** Keep identity; a separate archer from Freawyn; olive cloak, distinct silhouette (D6).

| trait | description |
|---|---|
| apparent age | 20s (keep art) |
| build | slim |
| facial features | sharp eyes, frown |
| complexion | warm tan |
| hair | auburn-red, long braid |
| clothing | olive-green cloak, round brooch |
| equipment | bow and quiver |
| distinguishing | auburn braid, quiver |
| described from | keep5/people/archer/portrait.png |

Conflicts: 
- MAJOR: war board shows her as a bald old man in work overalls (roster 09), who is also 'Leofwine' in Siege Mode.
- MAJOR: siege close-ups show a generic blue-clad male bow scout.
- No painted portrait of the auburn-haired Hrefna exists.

Proposed (not approved): pixel `A0182` art/keep5/people/archer/portrait.png, sprite `A0183` art/keep5/people/archer/sheet.png

## Beorn  (MAJOR CONFLICT)

`recruit id bram; keep sheet 'axe'` · board: `../sprint2/boards/characters/beorn.jpg` · decision D6

**Approved direction (no file approved):** Keep identity; eyepatch over his anatomical left eye (D6).

| trait | description |
|---|---|
| apparent age | 30s-40s |
| build | broad |
| facial features | full dark beard, heavy brow; eyepatch over his anatomical left eye (canonical) |
| complexion | tan |
| hair | dark brown |
| clothing | brown hooded cloak, brooch |
| equipment | great axe |
| distinguishing | hood and axe |
| described from | keep5/people/axe/portrait.png |

Conflicts: 
- MAJOR: war board shows a clean-shaven long-haired noble in a braided coat (roster 08, also 'Sigeric').
- MAJOR: siege close-ups show a generic red-haired soldier in blue.
- Eyepatch/covered eye appears only in bells/71.png.

Proposed (not approved): pixel `A0192` art/keep5/people/axe/portrait.png, sprite `A0193` art/keep5/people/axe/sheet.png

## Wenna  (MAJOR CONFLICT)

`keep sheet 'wenna'` · board: `../sprint2/boards/characters/wenna.jpg` · decision D4

**Approved direction (no file approved):** The herbwoman (D4).

| trait | description |
|---|---|
| apparent age | keep: 30s; siege painting: 50s-60s |
| build | lean |
| facial features | keep: strong brows; siege: gaunt, balding |
| complexion | light tan |
| hair | keep: dark brown braided under cream headscarf; siege: thin dark, bald crown |
| clothing | keep: green dress, strap, needles; siege: blood-stained surgeon's apron, scissors |
| equipment | needles / surgical tools |
| distinguishing | unresolved |
| described from | keep5/people/wenna/portrait.png |

Conflicts: 
- MAJOR: two different people. Keep art is a woman herbalist; the siege board and muster show a balding man surgeon.
- Story text calls Wenna 'she' (src/home.lua, data), which matches the keep art.
- MAJOR: siege close-ups use 'Man-Crofter', a white-bearded old man.

Proposed (not approved): nothing until the decision is made

## Halvar  (MAJOR CONFLICT)

`keep sheet 'hal'` · board: `../sprint2/boards/characters/halvar.jpg` · decision D5

**Approved direction (no file approved):** The hooded gatekeeper (D5).

| trait | description |
|---|---|
| apparent age | 30s |
| build | broad |
| facial features | siege: moustache, clean chin; keep: stubble, narrow eyes |
| complexion | tan |
| hair | siege: short black crop; keep: dark, long under hood |
| clothing | siege: breastplate and crimson cloak; keep: brown hooded cloak |
| equipment | keep: signal horn |
| distinguishing | unresolved |
| described from | keep5/people/hal/portrait.png |

Conflicts: 
- MAJOR: two different designs: armoured moustached captain (siege board) vs hooded gatekeeper with horn (keep).
- Siege close-ups use a third figure, a gold-helmed soldier.

Proposed (not approved): nothing until the decision is made

## Hanna (keep cook)

`keep sheet 'hanna'; war board id 'hanna' is a different person, Eadburh` · board: `../sprint2/boards/characters/hanna.jpg`

| trait | description |
|---|---|
| apparent age | 50s-60s |
| build | heavy |
| facial features | round, laughing, rosy cheeks |
| complexion | fair-ruddy |
| hair | white-grey under cream kerchief |
| clothing | crimson dress, white apron |
| equipment | none |
| distinguishing | kerchief and laugh |
| described from | keep5/people/hanna/portrait.png |

Conflicts: 
- The war board's id 'hanna' is a different character, Eadburh; the 16 px face filed under it belongs to her.

Proposed (not approved): pixel `A0217` art/keep5/people/hanna/portrait.png, sprite `A0218` art/keep5/people/hanna/sheet.png

## Eadburh

`war board recruit id hanna` · board: `../sprint2/boards/characters/eadburh.jpg`

| trait | description |
|---|---|
| apparent age | 20s |
| build | full-figured |
| facial features | laughing |
| complexion | fair |
| hair | blonde under kerchief |
| clothing | cream bodice |
| equipment | none |
| distinguishing | - |
| described from | roster/portraits/48.png |

Conflicts: 
- Shares pose and kerchief with Hanna's portrait; reads as a younger Hanna.

Proposed (not approved): painted `A4822` art/roster/portraits/48.png, sprite `A4749` art/roster/48.png

## Bram (keep joiner)

`keep sheet 'bram'; war board id 'bram' is Beorn` · board: `../sprint2/boards/characters/bram.jpg`

| trait | description |
|---|---|
| apparent age | 30s |
| build | heavy |
| facial features | broad grin, full beard |
| complexion | ruddy |
| hair | auburn curls |
| clothing | linen shirt, leather apron |
| equipment | pencil behind ear |
| distinguishing | pencil, red beard |
| described from | keep5/people/bram/portrait.png |

Conflicts: 
- Not the war board's 'bram' (that id is Beorn). Siege Mode recruit 'Bram' is this joiner.

Proposed (not approved): pixel `A0197` art/keep5/people/bram/portrait.png, sprite `A0198` art/keep5/people/bram/sheet.png

## Hild

`keep sheet 'hild'` · board: `../sprint2/boards/characters/hild.jpg`

| trait | description |
|---|---|
| apparent age | 20s-30s |
| build | athletic |
| facial features | frown, soot smudge on cheek |
| complexion | warm tan |
| hair | dark brown, tied with ochre band |
| clothing | linen shirt, leather apron |
| equipment | none in portrait; hammer in 16px |
| distinguishing | soot, ochre band |
| described from | keep5/people/hild/portrait.png |

Conflicts: 
- The 16 px art gives her red hair.

Proposed (not approved): pixel `A0222` art/keep5/people/hild/portrait.png, sprite `A0223` art/keep5/people/hild/sheet.png

## Asta

`keep` · board: `../sprint2/boards/characters/asta.jpg`

| trait | description |
|---|---|
| apparent age | 30s |
| build | athletic |
| facial features | scar on cheek, level look |
| complexion | brown |
| hair | black, long braids under red scarf |
| clothing | mustard coat |
| equipment | none |
| distinguishing | red scarf, braids |
| described from | keep5/people/asta/portrait.png |

Conflicts: none seen

Proposed (not approved): pixel `A0187` art/keep5/people/asta/portrait.png, sprite `A0188` art/keep5/people/asta/sheet.png

## Rusk (Old Rusk, gardener)

`keep` · board: `../sprint2/boards/characters/rusk.jpg`

| trait | description |
|---|---|
| apparent age | 70s |
| build | medium |
| facial features | very long white beard, heavy brows |
| complexion | weathered tan |
| hair | white, long |
| clothing | straw hat with oak leaves, olive cloak |
| equipment | none |
| distinguishing | oak sprig |
| described from | keep5/people/rusk/portrait.png |

Conflicts: 
- The roster file named 'Old Rusk' (19) is a bald laughing man, used in the game for Old Hunlaf.

Proposed (not approved): pixel `A0242` art/keep5/people/rusk/portrait.png, sprite `A0243` art/keep5/people/rusk/sheet.png

## Pell

`keep` · board: `../sprint2/boards/characters/pell.jpg`

| trait | description |
|---|---|
| apparent age | late teens |
| build | lean |
| facial features | freckles, serious |
| complexion | light tan |
| hair | golden curls |
| clothing | dark blue tunic, rope coil |
| equipment | rope |
| distinguishing | rope over shoulder |
| described from | keep5/people/pell/portrait.png |

Conflicts: 
- Close in hair and colouring to Osric's pixel portrait.

Proposed (not approved): pixel `A0237` art/keep5/people/pell/portrait.png, sprite `A0238` art/keep5/people/pell/sheet.png

## Eadwig the innkeeper

`prologue speaker` · board: `../sprint2/boards/characters/eadwig.jpg`

| trait | description |
|---|---|
| apparent age | 40s |
| build | broad |
| facial features | laughing, full dark beard |
| complexion | tan |
| hair | dark, curly |
| clothing | pale shirt, brown apron |
| equipment | none |
| distinguishing | - |
| described from | roster/portraits/55.png |

Conflicts: 
- Same painting is 'Heahmund' in Siege Mode.
- His prologue sprite has brown hair and bare arms; the roster figure has black hair.

Proposed (not approved): painted `A4829` art/roster/portraits/55.png, sprite `A4617` art/people32/eadwig.png

## Old Hunlaf

`prologue speaker` · board: `../sprint2/boards/characters/hunlaf.jpg`

| trait | description |
|---|---|
| apparent age | 70s |
| build | medium |
| facial features | laughing, closed eyes |
| complexion | ruddy |
| hair | bald crown, white beard |
| clothing | russet wrap |
| equipment | none |
| distinguishing | laugh |
| described from | roster/portraits/19.png |

Conflicts: none seen

Proposed (not approved): painted `A4793` art/roster/portraits/19.png, sprite `A4622` art/people32/old_hunlaf.png

## Hildeburh

`prologue` · board: `../sprint2/boards/characters/hildeburh.jpg`

| trait | description |
|---|---|
| apparent age | adult (sprite only) |
| build | - |
| facial features | - |
| complexion | fair |
| hair | auburn |
| clothing | brown dress, green bodice |
| equipment | none |
| distinguishing | - |
| described from | people32/hildeburh.png |

Conflicts: 
- No portrait exists.

Proposed (not approved): sprite `A4620` art/people32/hildeburh.png

## Brand  (MAJOR CONFLICT)

`war board recruit id dell` · board: `../sprint2/boards/characters/brand.jpg` · decision D7

**Approved direction (no file approved):** Own portrait matching the written role (D7).

| trait | description |
|---|---|
| apparent age | 20s |
| build | slim |
| facial features | sharp, earring |
| complexion | warm tan |
| hair | dark, shaved sides |
| clothing | black leather, metal pauldron |
| equipment | none |
| distinguishing | shaved sides |
| described from | roster/portraits/10.png |

Conflicts: 
- MAJOR: story text says 'his name is Brand... he... his daughter' (data); the painting used reads as a woman and is also 'Aelfwyn' in Siege Mode.

Proposed (not approved): nothing until the decision is made

## Eormen

`war board recruit id ruk` · board: `../sprint2/boards/characters/eormen.jpg`

| trait | description |
|---|---|
| apparent age | not determinable (bust only) |
| build | not determinable (bust only) |
| facial features | grey, tusked or fanged |
| complexion | stone grey |
| hair | none visible |
| clothing | - |
| equipment | - |
| distinguishing | - |
| described from | board16/portraits.png |

Conflicts: 
- Only a 16 px face exists.

Proposed (not approved): face16 `A0019` art/board16/portraits.png

## Sixfingers (Hama)

`foe captain` · board: `../sprint2/boards/characters/sixfingers.jpg`

| trait | description |
|---|---|
| apparent age | 40s |
| build | very broad |
| facial features | hidden under helm; long dark beard |
| complexion | brown |
| hair | dark brown, long |
| clothing | gilded horned helm, green cloak |
| equipment | sword (old duel sprite) |
| distinguishing | horned gilded helm |
| described from | bells/faces.png |

Conflicts: 
- Wears green where the direction gives attackers near-black green: the only close match.

Proposed (not approved): pixel `A0016` art/bells/faces.png, sprite `A4861` art/siege/cast/Hama-guard.png

## Black Swerting

`foe leader` · board: `../sprint2/boards/characters/swerting.jpg`

| trait | description |
|---|---|
| apparent age | pixel: 40s; painting: 50s-60s |
| build | broad |
| facial features | stern, raised chin |
| complexion | tan |
| hair | black, long (painting: silver) |
| clothing | black fur, iron crown; night sky |
| equipment | - |
| distinguishing | crown |
| described from | siege6/leaders/swerting/portrait.png |

Conflicts: 
- The fallback painting bells/72.png is a different man: silver-haired, navy officer's coat.
- No world sprite.

Proposed (not approved): pixel `A5222` art/siege6/leaders/swerting/portrait.png

## Hrothmund

`Unsung (secret hero)` · board: `../sprint2/boards/characters/hrothmund.jpg`

| trait | description |
|---|---|
| apparent age | 70s |
| build | very broad |
| facial features | hooked nose |
| complexion | tan |
| hair | bald, white braided beard |
| clothing | leather and iron |
| equipment | great axe |
| distinguishing | twin beard braids |
| described from | siege7/portraits/portrait_hrothmund.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5366` art/siege7/portraits/portrait_hrothmund.png, sprite `A0402` art/keep7/people/hrothmund/sheet.png

## Sorhwine

`Unsung (secret hero)` · board: `../sprint2/boards/characters/sorhwine.jpg`

| trait | description |
|---|---|
| apparent age | 30s |
| build | lean |
| facial features | iron half-mask |
| complexion | olive |
| hair | black, long |
| clothing | dark cloak |
| equipment | long sword |
| distinguishing | iron mask |
| described from | siege7/portraits/portrait_sorhwine.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5367` art/siege7/portraits/portrait_sorhwine.png, sprite `A0407` art/keep7/people/sorhwine/sheet.png

## Dunnmaw

`Unsung (secret hero)` · board: `../sprint2/boards/characters/dunnmaw.jpg`

| trait | description |
|---|---|
| apparent age | beast |
| build | huge |
| facial features | blind wrapped eyes, tusks |
| complexion | - |
| hair | shaggy |
| clothing | armour plates |
| equipment | - |
| distinguishing | a boar-bear beast |
| described from | siege7/portraits/portrait_dunnmaw.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5364` art/siege7/portraits/portrait_dunnmaw.png, sprite `A0397` art/keep7/people/dunnmaw/sheet.png

## Ulfkell

`Unsung (secret hero)` · board: `../sprint2/boards/characters/ulfkell.jpg`

| trait | description |
|---|---|
| apparent age | 40s |
| build | broad |
| facial features | scars |
| complexion | ruddy |
| hair | bald, red braid and beard |
| clothing | crimson cloak with tree device |
| equipment | axe (sprite) |
| distinguishing | tree of the keep on cloak |
| described from | siege7/portraits/portrait_ulfkell.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5368` art/siege7/portraits/portrait_ulfkell.png, sprite `A0412` art/keep7/people/ulfkell/sheet.png

## Æsc

`Unsung (secret hero)` · board: `../sprint2/boards/characters/aesc.jpg`

| trait | description |
|---|---|
| apparent age | 50s |
| build | lean |
| facial features | scarred, sharp |
| complexion | tan |
| hair | ash-blond, wild |
| clothing | feathered mantle |
| equipment | hawk |
| distinguishing | hawk |
| described from | siege7/portraits/portrait_aesc.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5362` art/siege7/portraits/portrait_aesc.png, sprite `A0387` art/keep7/people/aesc/sheet.png

## Wyrdwyn

`Unsung (secret hero)` · board: `../sprint2/boards/characters/wyrdwyn.jpg`

| trait | description |
|---|---|
| apparent age | 20s |
| build | slight |
| facial features | pale, upward gaze |
| complexion | grey-blue (ghost) |
| hair | black, wet-looking |
| clothing | grey knit |
| equipment | bell rope |
| distinguishing | monochrome ghost |
| described from | siege7/portraits/portrait_wyrdwyn.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5369` art/siege7/portraits/portrait_wyrdwyn.png, sprite `A0417` art/keep7/people/wyrdwyn/sheet.png

## Cuthwulf

`Unsung (secret hero)` · board: `../sprint2/boards/characters/cuthwulf.jpg`

| trait | description |
|---|---|
| apparent age | 50s |
| build | heavy |
| facial features | closed-eyed smile |
| complexion | ruddy |
| hair | bald crown, russet-grey beard |
| clothing | brown habit |
| equipment | hive, bees |
| distinguishing | bees |
| described from | siege7/portraits/portrait_cuthwulf.png |

Conflicts: 
- Pixel portrait only; no painted portrait.

Proposed (not approved): pixel `A5363` art/siege7/portraits/portrait_cuthwulf.png, sprite `A0392` art/keep7/people/cuthwulf/sheet.png
