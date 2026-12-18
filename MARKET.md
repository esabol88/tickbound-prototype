# SCYLD · The Winter Market
18 December 2026 · Standalone Windows and LÖVE candidate for owner review


## Player actions

Follow the coin sign by the supply cart east of the town well. Three merchants stay two days each and then rotate. Make one agreement per stay. Cash trades are immediate. A delivery pays 22–26 silver and takes one watch on handoff. The destination tracks the recipient's current location. Return a load at the same stall to change plans. Unfinished work expires without penalty when that merchant leaves. Ordinary cart work for 12 silver remains available.

The two northern counters open after repairs to the range and forge respectively. The west business also needs the cartwright recruited from the west road and a working joinery. Pay the crew, spend a watch, and wait for the opening. The same crew handles other major decorative work. Carpets and other floor designs remain walkable.

| Owner | Investment in silver, timber and stone | Nights | Base silver per dawn | Optional order |
| --- | --- | --- | --- | --- |
| Hanna | 22, 2, 0 | 1 | 4 | Feed the company when needed. Personally inviting a guest still matters. |
| Hild | 34, 1, 2 | 2 | 6 | Brace the next defence when it lacks cover. |
| Asta | 40, 3, 1 | 2 | 7 | Use an idle wagon for supplies. Explicit orders take priority. |

The market book in Space lets the captain change standing orders remotely. Unneeded services revert to rent for that dawn. The residents' bread and casting projects add two silver to corresponding shops. A salt route raises Asta's rent by two. Surviving an assault pays an extra four silver per open business.

Merchants pay once for each of four cleared hostile rooms on safe return. After falling, revisit the cleared room and make it home. Salt unlocks an export option at the war table, sharing the single wagon with timber and stone. The cartwright raises its return from nine silver to twelve.

After the first successful siege and two open shops, find Eadric at the cart southwest of the well. His permanent commission costs 124 silver, four timber, two stone and three nights. Choose the white stag, fir or north star. The colours carry from the square to the great hall, surviving walls and war board. The first fit of each of the 65 existing designs still costs resources. Subsequent style changes are free.

## Owner direction and tests

Edit data/market.lua for named merchants, prices, salaries, costs, shop prerequisites, new heraldry and first-clear rewards. src/market.lua handles the economy, actor handoffs, construction, shop art and dawn. src/bunting.lua draws the standards and lanterns with no collision. The hook in src/under.lua tracks visited rooms. The existing watch, save, repair, combat, restoration and rendering paths are shared. Save state lives in run.house.market. No additional services or dependencies.

Run lovec . --market for focused checks and lovec . --survey for full regression. Both use market_qa. See Verification.txt in the Windows package. Focused checks stage rare states. The winter route uses the ordinary starting purse, full map knowledge for pathfinding, deterministic fights and no grants of resources. It targets all 13 repairs, Hrefna, a paid delivery, two businesses and Eadric on day nine. The parallel loss path still exercises collapse.

The late winter can become very passive with strong siege play. The three merchants repeat, and Eadric stays by his cart. No mobile build or production integration. Next action after player feedback is to compare late-winter spending and skipped days, then expand geographic restoration sets with distinct effects and prices.
