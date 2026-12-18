-- Stable resident IDs match data/home. First line is a lead, second a comment about a room.
-- Last two lines are the survivor's observation and their own response to it.
local folk={
 osric={"Pikeman","I need a word with the old man after supper. If he asks, I haven’t lost the book.","A rug under your feet makes the library quiet enough to hear yourself thinking.","He used to cover every word but the one I was on. I’ve cut a little window in a scrap of hide.","I got through a whole page yesterday. I still look up when I finish a line."},
 old={"Keeper of the records","The lad knows the cost of every lamp in the keep. Ask him to read the word ‘oil’ and he’s lost.","Now we have a reading rug, I can put a book down without pulling half the binding off it.","I’ve still got his slate. I was going to show him how to sign his wages.","I leave the opening lines blank now. A man ought to write his own name."},
 bram={"Carpenter","Hild’s got a fine forge. She’s laid the fire with my measuring sticks.","Give me a dry bench and I can make the mould for Hild. She can do the casting.","",""},
 hild={"Smith","That carpenter wants an iron joint that opens from either side. I told him to make me a wooden one first.","I’d take a working forge over a crown. Though I could make a nice hammer out of a crown.","",""},
 hanna={"Cook","The west road used to bring us bread so fresh the sacks would steam. Ask the carters at the chapel.","I’ll feed them at the table if I have to carry the pot there in my arms. Just get that range going.","",""},
 asta={"Cartwright","I used to ride home in Hanna’s flour cart. She made me wash my feet first.","A good range holds heat till morning. We could keep a whole second supper in it.","",""},
 wenna={"Surgeon","Old Rusk brings me an armful of weeds every morning. Today I showed him which end of a fever they’re good for.","Give him the roof garden and give me a dry sickroom. Let’s see what he can grow.","He used to write the doses on the handles of his spoons.","I keep finding little bundles of seeds in the seams of my bag."},
 rusk={"Gardener","Wenna comes up in the afternoon. She can tell a plant by the taste of its root. Reckless woman.","Grow it on the roof, dry it in the sickroom. I can do the first half.","She had a little knife for splitting the roots. I didn’t think it would be this sharp.","I still cut the roots the way she taught me. Thin enough to see the sun."},
 garm={"Gate captain","Cuthred’s timing the run from the square to the outer gate. Won’t tell me what I’m up against.","A man can learn the run in the drill yard. Coming back with a man on your shoulders takes practice.","I kept the watch open for him till the last possible moment.","He was faster than me. You can tell the men that now."},
 cuth={"Shield captain","Garmund’s got a theory about how fast a man can get to the wall. He’s forgotten about the stairs.","Clear the training ground and we can mark out a route for the relief.","I had a hand on his belt. The leather parted.","I’ve given every man a length of rope. He’d have liked that."},
 pell={"Lift keeper","Halvar says he can hear me sneeze from the roof. Let’s hear him do it back.","Fix the cage and I’ll find which chain goes all the way to his lookout.","The cable went slack last night. I thought he’d taken hold of it.","I still ring twice at dawn. There’s a new lad at the top. He rings back once."},
 hal={"Lookout","I’ve tried shouting down the shaft. Pell gets every vowel. The rest come out in the kitchen.","The roof and the cellar ought to speak to each other. That lift’s the trick.","The cage has never been so quiet.","I oil it on the way down now."},
 archer={"Archer","I found a left-handed axe in the old armoury. Beorn used to swear there was no such thing.","The old arms room off the east side of the hall still has a good grinding stone.","I had to split the shaft to get the head off. He’d have done it with his thumb.","I’ve left that axe on the rack. Take it if you’re going down."},
 axe={"Axeman","Hrefna used to put an arrow through the eye of an axe. I’d like to know which side she stood on.","A dry rack in the east wing. That’s all a blade needs in winter.","She’d put a little notch in every shaft. I know them by touch now.","The one with the feathers tied round the head is hers. Take it down with you."}
}
local pairsList={
 {id="reading",a="osric",b="old",watch=4,place="library",spots={{19,101},{17,101}},goal=4,
  talk={
   {"Is that an O?","It is. There’s one in your name."},
   {"Why do they put a letter there if you don’t say it?","I’ll tell you when I catch the man who did it."},
   {"‘Return by the shelf.’ That makes no sense.","What’s the next word?"},
   {"‘Chapel.’ It says ‘Return by the chapel shelf.’","Try the first shelf on the left of the north wall. I haven’t used those steps in forty years."}},
  result={"I’ve written CHAPEL over the north shelf. All six letters. Try it.","He’s found the stair on his own. The little shelf at the back of the chapel opens from that side, too."}},
 {id="casting",a="bram",b="hild",watch=2,place="forge",spots={{52,91},{51,90}},goal=3,
  talk={{"Turn it the other way up.","I did. It fell in half."},{"That still hot?","Use your other hand this time."},{"Two beams on one side. Two blocks on the other.","A fair exchange. I’ll put it on the supply cart."}},
  result={"The cart can trade timber for stone now. No need to unload a whole wagon.","Our scales are on the supply cart. One trade a day, either way."}},
 {id="bread",a="hanna",b="asta",watch=1,place="kitchen",spots={{17,106},{21,106}},goal=3,
  talk={{"You brought the sack back empty.","Turn it inside out."},{"Still warm?","Burnt a hole in the lining."},{"There’s always one who misses supper.","I’ll put a hot stone under the pot for them."}},
  result={"Missed supper? Come to the kitchen range at night. I keep a portion back.","You’ve got until dawn to eat at the range now."}},
 {id="salve",a="wenna",b="rusk",watch=2,place="roof garden",spots={{162,102},{165,102}},goal=3,
  talk={{"Show me the one that grows in the cracks.","Don’t tell anyone. They’ll mend the cracks."},{"That’s enough for one dressing.","That’s enough for ten if we dry it."},{"Try it on your thumb.","I can bend it. Give the rest to the captain."}},
  result={"We leave a dressing in the infirmary each morning. Come before your next trip below.","Wenna’s got the jar. You can have a dressing in the infirmary every day."}},
 {id="relief",a="garm",b="cuth",watch=1,place="drill yard",spots={{31,69},{33,69}},goal=3,
  talk={{"From the well to the outer gate. Go.","You first."},{"You’ve cut across the old steps.","You said get there first."},{"We’ll take the captain next time.","Look for a shield west of the well. We’ll bring you back from the keystone."}},
  result={"Join the runners west of the well for a fast run to the first standing wall.","West of the well to the front, west of the keystone back. Free of charge."}},
 {id="signals",a="pell",b="hal",watch=2,place="cellar",spots={{81,101},{84,101}},goal=3,
  talk={{"One pull for down. Two for up.","What about three?"},{"Pull three times, then let go.","There’s a little bell in the captain’s room."},{"I’ll run that line through the chest.","You’d better tell the captain before they open it."}},
  result={"Lift the lid on your travelling chest. You can call the cage straight to your quarters.","Pell rigged a lift bell in the captain’s chest. He owes me a glove."}},
 {id="steel",a="archer",b="axe",watch=1,place="stair tower",spots={{49,98},{51,98}},goal=3,
  talk={{"We could hang a spear here.","We could hang three."},{"Hold it still.","That would be easier if you’d take your foot off it."},{"Put the maul beside the sword.","Let the captain choose before going below."}},
  result={"The new stand is in the east stair tower. Pick a weapon before you leave.","We’ve filled the stand in the stair tower. Take what feels right."}}
}
local sounds={
 reading={"Wait for me, sir. I’ve got the book.","You can read it from the doorway now."},
 relief={"Again. From the well this time.","The runners are just west of the well."},
 bread={"Did you sew the lining in?","There’s bread by the range if you’re late."},
 signals={"Quiet. He’s knocking back.","Try the pull in your travelling chest."},
 salve={"You can smell it from the stairs.","Fresh dressing in the sickroom."},
 steel={"Mind your toes.","We left the rack by the east stairs."},
 casting={"Stand back a bit.","Try the new scales on the cart."}
}
return {folk=folk,stories=pairsList,sounds=sounds}