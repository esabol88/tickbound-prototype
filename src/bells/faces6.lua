-- Art round 6 (art/siege6): the host's companies in their own clansmen's faces, and Black Swerting in his own,
-- where they had borrowed roster faces. draw returns false when the pack is missing, so the caller draws as before.
local L = love.graphics
local ok, S6 = pcall(require, "art.siege6.siege6")
if not ok then S6 = nil end
local F = {}
local book = require("data.bells").book
local pics = {}
local ID = { B = "portrait_swerting", s = "portrait_spears", a = "portrait_axes", b = "portrait_bows",
             t = "portrait_shields", r = "portrait_berserkers" }
local smooth = {}
function F.draw(t, x, y, d, flip, alpha)
  local b = book[t]
  if b and b.portrait then -- a recruit's own painted face (data/bells_recruits.lua)
    if pics[b.portrait] == nil then
      local okp, im = pcall(L.newImage, b.portrait, { mipmaps = true })
      if okp then im:setFilter("linear", "linear"); im:setMipmapFilter("linear") end
      pics[b.portrait] = okp and im or false
    end
    local im = pics[b.portrait]
    if im then
      local k = d / im:getWidth()
      L.setColor(1, 1, 1, alpha or 1)
      if flip then L.draw(im, x + d, y, 0, -k, k) else L.draw(im, x, y, 0, k, k) end
      return true
    end
  end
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
-- A recruit's Round 6 weapon icon (sling, hammer, staff ...): true if drawn.
function F.weapon(t, enemy, x, y, k)
  local b = book[t]
  if not (S6 and b and type(b.weapon) == "string") then return false end
  local okc, im, q = pcall(S6.cell, "weapon_" .. b.weapon, enemy and 1 or 0)
  if not okc then return false end
  L.draw(im, q, x, y, 0, k or 1, k or 1)
  return true
end
F.pack = S6
return F
