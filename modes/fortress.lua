-- The fortress between sieges (bible: Run structure > The days between sieges). The leader walks the
-- fortress on the tile engine. Bump a recruit in the great hall to send them on a task, bump the smith to
-- make gear and weapons of war, bump your bed to end the day. The rules of the days live in src/run.lua;
-- this mode only shows them and asks. It sets game.prompt (a popup) and main.lua shows it, so there are
-- no LOVE calls here.
--
-- A prompt: { title, text, portrait = { sprite, ramp }, options = { { label, detail, disabled, fade, act } } }.
-- Choosing an option calls act(); with fade, the screen fades out first and act() runs while it is dark.
-- act() may return another prompt to show next, or "siege" to start the siege.
local U = require("src.util")

local Fortress = {
  id = "fortress",
  name = "The Fortress",
  map = "fortress",
  globals = { food_drain_ticks = 1e9, think_radius = 0, player_sight = 30 },
  intro = "Arrows move; bump into people and things to use them.",
}

local function cap(s) return (s:gsub("^%l", string.upper)) end

local function costText(run, cost)
  local parts = {}
  for _, res in ipairs(run:resourceIds()) do if cost[res] then parts[#parts + 1] = cost[res] .. " " .. res end end
  return table.concat(parts, ", ")
end

-- Put the recruits who are at home in the hall, and take away the ones who are not.
function Fortress.refresh(game)
  local run, world = game.run, game.world
  for k = #world.actors, 1, -1 do
    local a = world.actors[k]
    if a.rid then world:remove(a) end
  end
  for i, r in ipairs(run:present()) do
    local spot = world.def.hall[i]
    if spot and world:isFree(game.player, spot[1], spot[2]) then
      local a = game:spawn("hero", spot[1], spot[2])
      local company = run.D.actors[r.recruit.company]
      a.def = U.copy(a.def)
      a.def.sprite, a.def.ramp = company.sprite, company.ramp
      a.name, a.rid = r.recruit.name, r.rid
    end
  end
  world:refresh(game.player)
end

-- After any choice that took the day forward: what the morning brings.
local function morning(game)
  local run = game.run
  Fortress.refresh(game)
  if run.phase == "siege" then
    return { title = "The host is at the walls", text = ("Day %d. Horns on the road, and the host is at the first wall. Every company is home.")
      :format(run.day), options = { { label = "Man the walls", act = function() return "siege" end } } }
  end
  if run.notice then
    return { title = "The host is coming", text = run.notice .. (" Riders have gone out to call everyone home."),
      options = { { label = "Make ready" } } }
  end
end

local function bedPrompt(game)
  local run = game.run
  local away = #run.recruits - #run:present()
  return {
    title = "Your bed",
    text = ("Day %d. %s"):format(run.day, away > 0
      and ("%d of your recruits %s away on tasks."):format(away, away == 1 and "is" or "are")
      or "Everyone is in the hall."),
    options = {
      { label = "Sleep until morning", fade = true, act = function()
          run:endDay()
          game:msg(("{c1}Day %d.{white}"):format(run.day))
          return morning(game)
        end },
      { label = "Not yet" },
    },
  }
end

local function heroPrompt(game, a)
  local run = game.run
  local r = run:recruitById(a.rid)
  local company = run.D.actors[r.recruit.company]
  local gear = {}
  for _, slot in ipairs({ "weapon", "armour" }) do if r.gear[slot] then gear[#gear + 1] = run.D.gear[r.gear[slot]].name:lower() end end
  local p = {
    title = ("%s, %s"):format(r.recruit.name, r.recruit.title),
    text = ("%s: %d of %d men%s. Where should we go?"):format(cap(company.name), run:men(r),
      math.ceil(r.max / run.G.health_per_man), #gear > 0 and (", with " .. table.concat(gear, " and ")) or ""),
    portrait = { r.recruit.portrait, company.ramp },
    options = {},
  }
  local ids = U.keys(run.D.tasks)
  table.sort(ids, function(x, y) return run.D.tasks[x].order < run.D.tasks[y].order end)
  for _, id in ipairs(ids) do
    local t = run.D.tasks[id]
    local ok, why = run:canAssign(r.rid, id)
    local haul, finds = run:taskHaul(r, id)
    local detail = ("%d days. Brings back about %s"):format(t.days, costText(run, haul))
    if finds then detail = detail .. ", and someone who may join you" end
    p.options[#p.options + 1] = { label = t.name, detail = ok and detail or cap(why) .. ".", disabled = not ok, fade = true,
      act = function()
        run:assign(r.rid, id)
        Fortress.refresh(game)
      end }
  end
  local rest = run:restOf(r)
  p.options[#p.options + 1] = { label = "Stay in the hall",
    detail = rest > 0 and ("Rest: about %d men back on their feet each day."):format(math.ceil(rest / run.G.health_per_man))
      or "The company is at full strength." }
  return p
end

local smithPrompt
local function gearPrompt(game, recipeId)
  local run = game.run
  local rc = run.D.recipes[recipeId]
  local g = run.D.gear[rc.makes.gear]
  local p = { title = rc.name, text = ("%s Whose company gets them?"):format(g.text), options = {} }
  for _, r in ipairs(run.recruits) do
    local fits = not g.fits or g.fits == (run:isRanged(r) and "ranged" or "melee")
    local has = r.gear[g.slot] == rc.makes.gear
    local detail = not fits and ("These are for %s companies."):format(g.fits)
      or has and "They have them already."
      or r.gear[g.slot] and ("Replaces their %s."):format(run.D.gear[r.gear[g.slot]].name:lower())
      or (r.task and "Away: the smith will have them ready when they are back." or "")
    p.options[#p.options + 1] = { label = r.recruit.name, detail = detail, disabled = not fits or has,
      act = function()
        local ok, why = run:craft(recipeId, r.rid)
        if not ok then game:msg(cap(why) .. ".") end
        return smithPrompt(game)
      end }
  end
  p.options[#p.options + 1] = { label = "Back", act = function() return smithPrompt(game) end }
  return p
end

smithPrompt = function(game)
  local run = game.run
  local stock = {}
  for _, res in ipairs(run:resourceIds()) do stock[#stock + 1] = ("%d %s"):format(run.res[res], res) end
  local p = { title = "The smith", text = run.D.actors.smith.talk .. "\nIn the stores: " .. table.concat(stock, ", ") .. ".",
    portrait = { "axeman_1", "ember" }, options = {} }
  local ids = U.keys(run.D.recipes)
  table.sort(ids, function(x, y) return run.D.recipes[x].order < run.D.recipes[y].order end)
  for _, id in ipairs(ids) do
    local rc = run.D.recipes[id]
    local m = rc.makes
    local why
    if not run:canAfford(rc.cost) then why = "Not enough: needs " .. costText(run, rc.cost) .. "."
    elseif m.build and run.built[m.build] then why = "Already built."
    elseif m.repair_keep and run.keep.health >= run.keep.max then why = "The keep needs no repair." end
    local detail = why or (costText(run, rc.cost) .. (rc.text and (". " .. rc.text) or ""))
    p.options[#p.options + 1] = { label = rc.name, detail = detail, disabled = why ~= nil,
      act = function()
        if m.gear then return gearPrompt(game, id) end
        local ok, err = run:craft(id)
        if not ok then game:msg(cap(err) .. ".") end
        return smithPrompt(game)
      end }
  end
  p.options[#p.options + 1] = { label = "Nothing today" }
  return p
end

function Fortress.on_start(game)
  local run = game.run
  run.sink = function(text) game:msg(text) end
  Fortress.refresh(game)
  game:msg("Your captains wait in the great hall: bump one to give them a task. The smith works in the forge to "
    .. "the east. Sleep in your bed, in your quarters to the west, to end the day.")
end

function Fortress.on_bump(game, other, tx, ty)
  local run = game.run
  if not run then return false end
  if other and other.rid then game.prompt = heroPrompt(game, other); return true end
  if other and other.kind == "smith" then game.prompt = smithPrompt(game); return true end
  local id = game.world:terrainId(tx, ty)
  if id == "bed" then game.prompt = bedPrompt(game); return true end
  if id == "gate" then
    game:msg("The gate stays barred. Send your recruits out from the hall; they know the way.")
    return true
  end
  return false
end

-- The side panel: the day, the host, the stores, who is away.
function Fortress.panel(game)
  local run = game.run
  local when
  if run.warned then when = ("{warn}The host arrives on day %d.{white}"):format(run.arrival)
  else when = ("The host: day %d to %d."):format(run.window[1], run.window[2]) end
  local stock = {}
  for _, res in ipairs(run:resourceIds()) do stock[#stock + 1] = ("%s %d"):format(cap(res), run.res[res]) end
  local away = {}
  for _, r in ipairs(run.recruits) do
    if r.task then away[#away + 1] = ("%s %dd"):format(r.recruit.short or r.recruit.name:match("^%S+"), r.task.left) end
  end
  return {
    ("{c1}Day %d{white}  Siege %d of %d"):format(run.day, run.siege, run.G.run_sieges),
    when,
    table.concat(stock, "  "),
    #away > 0 and ("{quiet}Away: " .. table.concat(away, ", ")) or "{quiet}Everyone is home.",
  }
end

function Fortress.check_victory() return false end

return Fortress
