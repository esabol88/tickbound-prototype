-- The four awnings are part of the original square. Keep their positions stable.
return {
 dyer={id="cloth",x=30,y=93,name="Eadric’s dyehouse",sprite="69",price=124,wood=4,stone=2,nights=3,
  colours={
   {"The white stag","913a39","d25841","fff1cc",{"1000001","1010101","0110110","0011100","1011101","0111110","0011100","0001000"}},
   {"The fir","16605a","288778","ffdd85",{"0001000","0011100","0111110","0011100","0111110","1111111","0001000","0001000"}},
   {"The north star","303e7e","506cc1","fff3bb",{"0001000","0001000","0011100","1111111","0011100","0001000","0001000","0000000"}}
  }},
 shops={
  {id="bread",x=40,y=88,name="Hanna’s oven",job="range",need="Mend the kitchen range southwest of the hall.",owner="hanna",
   price=22,wood=2,stone=0,nights=1,rent=4,order="Feed the watch",where="North row, left",
   line="At home we put our initials in the crust. You could tell who was missing by the loaves left on the shelf.",
   effect="If the company has missed supper, Hanna feeds them at dawn. You can still invite a guest in person.",link="bread",wares={54,52}},
  {id="iron",x=42,y=88,name="Hild’s foundry",job="forge",need="Relight the forge east of the square.",owner="hild",
   price=34,wood=1,stone=2,nights=2,rent=6,order="Brace the line",where="North row, right",
   line="By noon they’re all coming here for nails. At dusk I turn the same iron into wedges for the gates.",
   effect="Hild braces the next siege at dawn. Each defender takes one less damage per hit in round one.",link="casting",wares={167,168}},
  {id="cart",x=28,y=88,name="Asta’s yard",job="workshop",need="Restore the joinery and follow a dispatched wagon to the chapel to find Asta.",owner="asta",
   price=40,wood=3,stone=1,nights=2,rent=7,order="Run the wagon",where="West of the well",
   line="I’ve never liked the sound of an empty wagon coming up the hill. Let me loose on that road.",
   effect="On days you leave the wagon idle, Asta brings two timber or one stone at dawn, whichever you have less of.",link="signals",wares={39,40}}
 },
 merchants={
  {id="grain",name="Wulfstan",job="Miller",sprite="55",to="hanna",load="sacks of rye",pay=22,buys="wood",sell=17,takes=3,gives="stone",buy=16,qty=2,
   line="You can smell the river in the flour this year. My boy says it makes the bread taste of fish."},
  {id="coal",name="Osmund",job="Charcoal burner",sprite="62",to="hild",load="charcoal",pay=24,buys="stone",sell=19,takes=2,gives="wood",buy=15,qty=3,
   line="I sleep on top of the charcoal mound. Finest bed in winter, unless you roll over."},
  {id="saw",name="Aldred",job="Sawyer",sprite="66",to="bram",load="a new saw",pay=26,buys="wood",sell=23,takes=4,gives="stone",buy=21,qty=3,
   line="I can tell when Bram’s been working by the shavings. You could curl your hair with them."}
 },
 salvage={A={name="illuminated leaves",pay=16},S={name="rock salt",pay=20},G={name="gate iron",pay=26},L={name="mill brass",pay=22}},
 labels={wood="timber",stone="stone"},siegeRent=4,cooperation=2,caravan=9
}
