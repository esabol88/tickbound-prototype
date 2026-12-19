-- Art round 6 (art/siege6): the host's companies in their own clansmen's faces, and Black Swerting in his own,
-- where they had borrowed roster faces. draw returns false when the pack is missing, so the caller draws as before.
local L = love.graphics
local ok, S6 = pcall(require, "art.siege6.siege6")
if not ok then S6 = nil end
local F = {}
local ID = { B = "portrait_swerting", s = "portrait_spears", a = "portrait_axes", b = "portrait_bows",
             t = "portrait_shields", r = "portrait_berserkers" }
local smooth = {}
function F.draw(t, x, y, d, flip, alpha)
  local id = S6 and ID[t]
  if not id then return false end
  local okc, im, q = pcall(S6.cell, id, 0)
  if not okc then return false end
  if not smooth[im] then im:setFilter("linear", "linear"); smooth[im] = true end
  local k = d / S6.spec(id).size[1]
  L.setColor(1, 1, 1, alpha or 1)
  if flip then L.draw(im, q, x + d, y, 0, -k, k) else L.draw(im, q, x, y, 0, k, k) end
  return true
end
F.pack = S6
return F
