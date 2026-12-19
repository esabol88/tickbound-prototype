-- Silver only (Desktop/SCYLD-Keep-Design-Draft.md, Erik 2026-12-19). Timber and stone are gone from the keep: every
-- price folds them into silver at these rates, and every source of them pays their worth in silver instead.
-- The data files keep their old columns (saves and the separate builds depend on them); this runs once at start.
local S = { WOOD = 6, STONE = 8 }
function S.worth(wood, stone) return S.WOOD * (wood or 0) + S.STONE * (stone or 0) end
function S.fold(H)
  if S.done then return end
  S.done = true
  for _, t in pairs(H.D.jobs) do t.price = S.worth(t[4], t[5]); t[4] = 0; t[5] = 0 end
  -- great works are hall tiers: their materials are folded in. Small purchases stay cheap: their materials go.
  for _, p in ipairs(require("data.renew")) do
    if p.great then p.cost = p.cost + S.worth(p.wood, p.stone) end
    p.wood = 0; p.stone = 0
  end
  local M = require("data.market")
  for _, s in ipairs(M.shops or {}) do s.price = s.price + S.worth(s.wood, s.stone); s.wood = 0; s.stone = 0 end
  if M.dyer then M.dyer.price = M.dyer.price + S.worth(M.dyer.wood, M.dyer.stone); M.dyer.wood = 0; M.dyer.stone = 0 end
end
return S
