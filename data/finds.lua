-- What the fortress's hiding places hold (maps/fortress.lua secrets; modes/fortress.lua). Each run deals
-- these out to the hiding places it chooses: the key always, then the others at random. The vault behind the
-- black iron door in the cellar always holds the vault find. Lore is the first thread of what lies under
-- the mountain (bible: Run structure > Secrets of the fortress).
-- gives: resources for the stores. key: opens the black iron door.
return {
  eye_key = { name = "An iron key", order = 1, key = true, gives = {},
    text = "Heavy, and cold even in the hand. Its bow is cast as a closed eye. Somewhere there is a door for it." },
  tally_slate = { name = "A mason's tally", order = 2, gives = { stone = 4 },
    text = "Slate, scratched with a builder's count. 'Course forty-one. The old stone again, under ours. Nobody "
      .. "laid it. The foreman says lay on it and say nothing.' A stack of good dressed stone sits beside it." },
  ledger_page = { name = "A ledger page", order = 3, gives = { wood = 5 },
    text = "Grain counted in a neat hand, and in the margin, over and over, the same small mark: a closed eye. "
      .. "Under the page, seasoned planks someone hid and never came back for." },
  sermon = { name = "A torn sermon", order = 4, gives = {},
    text = "Half a page, the ink brown with age. '...and do not call it stone. The mountain is not stone. The "
      .. "mountain is a lid, and we are the weight upon it, and we must not be lifted.'" },
  letter = { name = "An unsent letter", order = 5, gives = { iron = 3 },
    text = "From a sentry to his sister. He writes about the cold, the food, a dog that follows him on watch. "
      .. "At the end: 'At night the floor of the lowest cellar is warm. No one will say why.' His pay is "
      .. "folded inside: three bars of iron." },
  cellar_plan = { name = "A plan of the cellars", order = 6, gives = {},
    text = "Drawn on hide. It shows the keep's cellars as you know them, and one stair more: a stair going down, "
      .. "where there is only rock." },
  pitch_cask = { name = "A sealed cask", order = 7, gives = { pitch = 4 },
    text = "Pitch, still good under its wax. Someone hid it before the last siege of a fortress older than yours." },
  wooden_horse = { name = "A wooden horse", order = 8, gives = { wood = 3 },
    text = "A child's toy, worn smooth. Carved under its belly, in a child's hand: 'I hid here when they came.' "
      .. "Beside it, a bundle of kindling and planks." },
  vault = { name = "The vault", order = 9, gives = { iron = 6, stone = 6 }, vault = true,
    text = "A small dry room, swept clean. Iron and stone stacked as if for a repair no one finished. Cut into "
      .. "the far wall, the closed eye, and under it: 'What we keep below, we keep for you. Do not open it.'" },
}
