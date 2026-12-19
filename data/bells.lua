local D = {
cap=25, -- the Muster: how many defenders a siege takes, every post on the six walls (src/bells/muster.lua)
walls={"The Outworks","The Gatehouse","The Iron Wall","The High Wall","The King’s Wall","The Last Wall"},
span={{1,6},{2,6},{2,6},{2,5},{3,5},{3,4}},
book={
 g={"Garmund",2,3,18,"Takes half damage from spears.","Tell my wife I stood where I said I would."},
 o={"Osric",3,2,10,"Triple damage against wounded foes.","I can still hold it. Put the shaft under my arm."},
 e={"Ealhstan",1,5,9,"Gains 1 attack per lost wall.","I was here when they laid the first stone."},
 f={"Hrefna",0,4,7,"Shoots first down her lane, even from the wall behind.","There’s one in my sleeve. Give it to the boy with the bow."},
 c={"Cuthred",6,2,14,"Adjacent allies take 1 less damage per hit.","Close up, lads. Don’t leave a gap for me."},
 d={"Wenna",7,1,8,"Heals the hero directly ahead for 3 after combat.","The clean needles are in my collar."},
 k={"Halvar",8,4,14,"Deals 3 extra damage to enemy leaders.","Give the next order. They’re waiting for it."},
 m={"Beorn",13,4,13,"His axe also hits each lane beside his target for 2.","Leave the gate open. My men are coming."},
 s={"Spears",4,4,8,"Strikes the nearest defender."},
 a={"Axes",9,6,4,"Hard hitting, easily killed."},
 b={"Bows",10,3,5,"Fires first at the hero opposite, or the nearest on the front wall."},
 t={"Shields",11,2,10,"Takes half damage from arrows."},
 r={"Berserkers",12,3,7,"Double attack while wounded."},
 H={"Sixfingers",5,5,12,"Adjacent troops gain 3 attack."},
 B={"Black Swerting",14,6,13,"Kill him to end the siege. Deals 2 extra damage to wounded heroes."}
},
form={{"g",1,3},{"c",1,4},{"o",1,5},{"e",2,2},{"d",2,3},{"k",2,5},{"f",2,4},{"m",1,2}},
waves={{"..sts.",3},{".a.sa.",4},{".sH.s.",4},{".bs.t.",4},{".atbs.",4},{".t.Bas",5},{".asbtr",6}}
}

-- The test roster (data/bells_recruits.lua): into the book, and listed for Siege Mode's Muster.
D.recruits = {}
for _, v in ipairs(require("data.bells_recruits")) do
  D.book[v[1]] = { v[2], 0, v[3], v[4], v[5], v[6], kind = v[7], portrait = v[8][1], sheet = v[8][2], weapon = v[9], role = v[10] }
  D.recruits[#D.recruits + 1] = v
end
-- The Unsung (data/bells_unsung.lua, art/siege7): in the book, and listed for Siege Mode's Muster.
D.unsung = {}
for _, v in ipairs(require("data.bells_unsung")) do
  local id = v[8]
  D.book[v[1]] = { v[2], 0, v[3], v[4], v[5], v[6], kind = v[7], unsung = id, posts = v[9], sigil = #D.unsung, short = v[10], -- (sigil: art/siege7 legend_sigil, in this order)
    portrait = "art/siege7/portraits/portrait_" .. id .. ".png",
    sheet = v[9] == 1 and ("art/keep7/people/" .. id .. "/sheet.png") or nil }
  D.unsung[#D.unsung + 1] = v
end
return D
