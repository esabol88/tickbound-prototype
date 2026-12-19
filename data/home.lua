local D={}
D.hours={"Morning","Afternoon","Evening","Night"}
D.days={
 "Rain came through the barracks. The watch slept under the long tables. Get the hearth going or give them a roof.",
 "The watch has taken to hauling wounded men up the east stair. Someone has chalked a wheel on the cellar door.",
 "At noon the bell will carry all the way to the north gate. The watch wants the beacon tested.",
 "A hard frost. At supper the men will be counting the empty places.",
 "Tonight the west road closes for winter. At first light the watch will report what we’ve left standing."}
D.jobs={
 range={18,105,"Kitchen range",1,0,"Scrape out the flue and build a fire. Hanna will serve supper in the great hall each evening.","Hanna puts a covered pot on the range. Come to the long table at dusk."},
 bench={25,103,"Broken trestle",1,0,"Fit the spare boards. With a working range, everyone can sit down to supper.","Someone has already carved a name in the new board."},
 stair={115,104,"Blocked back stair",0,1,"Pull out the loose stone. These steps once ran straight to the library, beside the kitchen.","Light comes up through the stair. You can smell the library."},
 lift={82,102,"Great lift",2,1,"Brace the drum. The cage serves the roof, quarters, hall, square and cellar. Move up or down, then step sideways.","The cable draws taut. The lift answers every landing now."},
 workshop={52,82,"Joinery",1,1,"Stand the roof beams. Bram can take on a job while you work elsewhere.","Bram hangs his saw by the door. Speak to him here in daylight."},
 barracks={16,82,"Barracks",2,1,"Patch the roof. The night watch can finally sleep somewhere dry.","The blankets vanish from the floor of the hall."},
 infirmary={16,90,"Infirmary",1,1,"Drain the sickroom. Wenna will take patients and help them return to duty.","Wenna ties a white rag to the door. A line forms outside."},
 forge={53,90,"Forge",1,2,"Set the firebrick. Hild can fit a new clutch to the great lift, extending it to the outer watch.","Sparks climb the chimney. Look for Hild by the forge."},
 chapel={27,81,"Chapel",0,1,"Reset the cracked bell. The watch can come in by sound in the fog.","The first note sends birds up from the sixth wall."},
 drill_yard={30,68,"Drill yard",1,0,"Set the posts and clear room to train behind wall five. The watch will take drills here in the afternoon.","The youngest recruit is already cheating."},
 watchtower={54,10,"North beacon",1,1,"Rebuild the basket at the first wall. A signal fire can warn the keep in time.","From here you can see the faces of the men at the next wall."},
 garden={164,103,"Roof garden",1,0,"Build a windbreak and transplant the rosemary. It will take a night to settle.","Earth under your nails. The gardener asks you to come back tomorrow."},
 extension={54,90,"Outer cable",1,1,"Fit a second drum. The lift will reach the drill yard and the first wall.","The chain runs on and on. There are two new stops below the cellar."}
}
D.order={"range","bench","stair","lift","workshop","barracks","infirmary","forge","chapel","drill_yard","watchtower","garden","extension"}
D.lift={{167,95,"The roof"},{130,104,"Your quarters"},{48,101,"The great hall"},{41,87,"The square"},{82,102,"Cellar"},{39,69,"Drill yard"},{39,10,"First wall"}}
D.stops={{51,96,129,97},{129,96,51,97},{126,96,171,95},{171,94,126,97},{51,105,85,99},{85,98,51,106}}
D.people={
 {"bram","Bram","07",{29,101},{32,89},{26,99},{30,104},"Joinery is east of the chapel. Give me a bench and I can finish a repair before you’re back."},
 {"hanna","Hanna","04",{17,106},{32,91},{29,102},{21,108},"If I set the pot over that ash now, the soup will taste of the last man’s boots."},
 {"wenna","Wenna","10",{31,90},{33,100},{42,100},{30,103},"West of the well. You’ll know the sickroom by the water running out under the door."},
 {"hild","Hild","22",{42,90},{42,89},{40,102},{38,104},"My forge is east of the well. When it’s hot again I can run a second cable out to the walls."},
 {"osric","Osric","16",{35,98},{34,73},{29,103},{34,103},"I used to count the stairs on night duty. Never came out the same twice."},
 {"rusk","Old Rusk","19",{163,101},{165,100},{36,100},{157,103},"A roof is a poor place for a garden. I’ll grant you that."},
 {"garm","Garmund","06",{122,100},{34,79},{42,102},{32,98},"The beacon stands east of the first gate. Take the long road north through all six walls."},
 {"pell","Pell","20",{81,100},{83,104},{39,101},{82,106},"There’s a stop between the square and the cellar. Look on the other side."}
}
D.days[2]="They come tonight. Finish your work or use Space to take the walls."
D.days[3]="Hanna has saved a place at supper for everyone who comes back."
D.days[4]="A second host is marching under a banner of six fingers. They arrive tonight."
D.days[5]="Old Rusk wants you on the roof. The frost has lifted."
D.days[6]="Black Swerting comes tonight. Kill him or keep a wall until dawn."
D.days[7]="The thaw."
D.perks={
 range="Eat at the long table for 2 recovery across the company.",
 bench="Supper restores 4 instead of 2.",
 barracks="Everyone recovers 2 more HP before the next siege.",
 infirmary="Everyone recovers 3 more HP before the next siege.",
 drill_yard="Every defender hits for 1 more in the opening round.",
 watchtower="Opening round hits against us deal 1 less while Wall 1 stands.",
 chapel="Ring once per siege to shift the enemy formation.",
 stair="Heroes can change walls freely, even after retreat.",
 forge="Hild can brace the line for one assault. Speak to her.",
 garden="Bring rosemary to the wounded after the next dawn.",
 workshop="Bram supplies a beam at dawn and can repair one room overnight."
}
D.roster={garm="g",osric="o",wenna="d",old="e",cuth="c",hal="k",archer="f",axe="m"}
for _,v in ipairs({
 {"asta","Asta","72",{45,89},{45,91},{31,99},{39,98},"I filed the axle down. One extra load every trip and you can still turn the wagon with one hand."},
 {"old","Ealhstan","13",{26,82},{19,99},{39,102},{18,99},"There’s a stair behind the shelves in the library. Hrefna went down for bowstrings."},
 {"cuth","Cuthred","35",{37,89},{37,77},{41,101},{36,99},"Keep me between two good men. I can turn a blade meant for either."},
 {"hal","Halvar","39",{36,79},{37,88},{40,99},{35,104},"Send me against their captain. I know the cut of his mail."},
 {"archer","Hrefna","42",{124,99},{37,80},{31,102},{16,81},"Give me a clear lane. I can shoot over your shoulder from the next wall."},
 {"axe","Beorn","71",{52,88},{38,88},{38,101},{18,81},"Let them bunch up. I’ll take the men on either side as well."}
}) do table.insert(D.people,v) end
D.dates={5,11,17,22,27,32,36,40,44,48} -- (ten sieges, Erik 2026-12-19; the last is the last day)
D.assaults={"The ford","On the ice","The long bows","Red morning","Sixfingers","The wolf moon","The burning stair","Sixfingers returns","The broken ice","Black Swerting"}
D.days={
 "Snow over the pass.",
 "The cellar drum serves every floor of the keep. A second drum could carry you all the way to the outer wall.",
 "The winter market pays twelve silver for a watch driving the supply cart.",
 "The sentries can see the campfires. Find the keystone at the first gate if you want a way to cover a retreat.",
 "They come tonight. Take the walls from the watch menu or finish your last job.",
 "Hanna has been counting bowls. Come to the hall at dusk.",
 "The furthest western shelf of the library has worn a groove in the floor.",
 "Bram says the old hall once had a hearth in the northwest corner.",
 "Ealhstan swears the wagons go through the chapel. The war table has the dispatch orders.",
 "Ice gathers at the edge of the well. The water underneath sounds very far away.",
 "Tonight they come over the ice.",
 "A man has left a sprig of rosemary beside the stair to the roof.",
 "Boot prints in the salt below the keep. There’s a second stair in the cellar.",
 "There are two lifts in the mountain. Pell only talks about one.",
 "Hanna wants music in the east end of the hall. She remembers the songs.",
 "A scout counted bows until he lost the light.",
 "Keep the wounded out of the open lanes tonight.",
 "The blankets of the watch are stiff with frost.",
 "There are red marks above the old kitchen door. Scratches, shoulder high.",
 "The surveyors want a place for their maps on the east end of the library shelves.",
 "The watch reports more men on the road. Some of them have no weapons.",
 "A red dawn. The horns will sound tonight.",
 "The roof is clear enough to see the old observatory foundations.",
 "The sentries swear the road moves at night.",
 "The standard of Sixfingers has been sighted at the pass.",
 "Hild has been sharpening the same blade since noon.",
 "Break the centre tonight. Don’t let his men stand beside him.",
 "A little water ran down the walls today.",
 "Sixfingers’ men have pulled back to the tree line. They are not leaving.",
 "Wolves on the ridge. The archers count eyes instead of men.",
 "The moon is full tomorrow. Garmund wants the gates checked twice.",
 "The wolf moon is up. They come tonight with it behind them.",
 "Smoke from the south stair. Someone set the old scaffold alight in the night.",
 "Bram keeps water barrels on every landing now.",
 "Pitch carts on the road. The watch can smell them from the gate.",
 "They will try the stair with fire tonight. Keep the barrels full.",
 "Hanna has stopped counting bowls. She sets them all out.",
 "The standard with the six-fingered hand is at the ford again.",
 "The pass is quiet. Nobody believes it.",
 "Sixfingers returns tonight. He knows the walls now.",
 "The river is cracking. You can hear it from the roof.",
 "Ealhstan says the ice never holds this late. He hopes he is wrong.",
 "The far bank is black with men waiting for the ice.",
 "The ice breaks tonight. They will cross before it does.",
 "Black Swerting’s horns at dusk. Short, then long.",
 "The last of the carts are making for home.",
 "Tomorrow night is the last stand. Someone has set a clean bowl at your place.",
 "Black Swerting comes tonight. Kill him or keep a wall until dawn."
}
return D