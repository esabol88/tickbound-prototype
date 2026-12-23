-- love . --chars48: the ten 04G characters on the town square, every action, for review (integration branch only).
-- 1-7 or left/right: action. Up/down: facing. +/-: scale. Space: replay. Esc: quit.
local C = require("src.chars48")
local S = {}
local ACTIONS = { "walk", "front idle", "brace", "hit", "attack", "collapse", "rise" }
local DIRS = { "down", "right", "up", "left" }
local APPROVED = { -- per the hash lists at 831504e
  ["front idle"] = { Wenna = true, Hrefna = true, Brand = true, Halvar = true, Garmund = true },
  attack = { Captain = true, Beorn = true, ["Clan-Sword-Guard"] = true, Halvar = true },
  collapse = "all", rise = "accepted for now",
}
local function status(action, name)
  local a = APPROVED[action]
  if a == "all" then return "approved" end
  if type(a) == "string" then return a end
  return (a and a[name]) and "approved" or "not approved"
end

function S.start(args, quit)
  local L = love.graphics
  local act, dir, z, t = 1, 2, 3, 0
  local bg = L.newImage("art/painted/Scenes/town_square/base_sound.png")
  love.keypressed = function(k)
    if k == "escape" then quit()
    elseif tonumber(k) and ACTIONS[tonumber(k)] then act, t = tonumber(k), 0
    elseif k == "right" then act, t = act % #ACTIONS + 1, 0
    elseif k == "left" then act, t = (act - 2) % #ACTIONS + 1, 0
    elseif k == "down" then dir, t = dir % 4 + 1, 0
    elseif k == "up" then dir, t = (dir - 2) % 4 + 1, 0
    elseif k == "=" or k == "+" or k == "kp+" then z = math.min(4, z + 1)
    elseif k == "-" or k == "kp-" then z = math.max(1, z - 1)
    elseif k == "space" then t = 0 end
  end
  love.update = function(dt)
    t = t + math.min(dt, 0.1)
    for _, a in ipairs(args or {}) do -- --chars48-reel: play every action once, then quit (for captures)
      if a == "--chars48-reel" and t > 2 then
        if act == #ACTIONS then quit() else act, t = act + 1, 0 end
      end
    end
  end
  love.draw = function()
    local W, H = L.getDimensions()
    L.setColor(1, 1, 1, 1)
    local s = math.max(W / bg:getWidth(), H / bg:getHeight())
    L.draw(bg, (W - bg:getWidth() * s) / 2, (H - bg:getHeight() * s) / 2, 0, s, s)
    local action, side = ACTIONS[act], DIRS[dir]
    for i, name in ipairs(C.names) do
      local x = math.floor(W * (((i - 1) % 5) + 0.5) / 5)
      local y = math.floor(H * (i <= 5 and 0.45 or 0.82))
      L.setColor(0.04, 0.03, 0.1, 0.5); L.ellipse("fill", x, y, 11 * z, 2.5 * z)
      L.setColor(1, 1, 1, 1)
      if action == "walk" then C.walk(name, side, t, x, y, z)
      elseif action == "front idle" then C.idle(name, t, x, y, z)
      elseif not C.play(name, action, t % (C.seconds(action) + 1), side, x, y, z) then C.walk(name, side, nil, x, y, z) end
      local st = action == "walk" and "not approved" or status(action, name)
      L.setColor(0, 0, 0, 0.7); L.rectangle("fill", x - 90, y + 8, 180, 36)
      L.setColor(1, 1, 1, 1); L.printf(name, x - 90, y + 10, 180, "center")
      if st == "approved" then L.setColor(0.5, 1, 0.6, 1) else L.setColor(1, 0.8, 0.3, 1) end
      L.printf(st, x - 90, y + 26, 180, "center")
    end
    local sided = action == "attack" or action == "collapse" or action == "rise"
    local facing = action == "front idle" and "front" or sided and (side == "left" and "left" or "right") or side
    L.setColor(0, 0, 0, 0.8); L.rectangle("fill", 0, 0, W, 26)
    L.setColor(1, 1, 1, 1)
    L.print(("%d %s, facing %s, x%d    1-7 or left/right: action   up/down: facing   +/-: scale   space: replay   esc: quit")
      :format(act, action, facing, z), 8, 6)
  end
end
return S
