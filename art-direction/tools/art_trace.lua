-- Art audit tracer. Loaded only by capture.py, in a temporary copy of the game; never by the game itself.
-- Records which image files are loaded and drawn, from which line, with which quad, at what on-screen scale.
local T = { loads = {}, draws = {}, fonts = {}, shaders = {}, prims = {}, shots = {}, label = "" }
local lg, li = love.graphics, love.image
local OUT = os.getenv("ART_TRACE_OUT")
local paths = setmetatable({}, { __mode = "k" }) -- Image or ImageData -> source file
local frame, pendingShots, presents, nshot = {}, {}, 0, 0

local function caller()
  for lvl = 3, 16 do
    local i = debug.getinfo(lvl, "Sl")
    if not i then break end
    if i.what ~= "C" and not i.short_src:find("art_trace", 1, true) and i.currentline > 0 then
      return (i.short_src:gsub('^%[string "', ""):gsub('"%]$', "")) .. ":" .. i.currentline
    end
  end
  return "?"
end

local function esc(s) return (s:gsub('[%c"\\]', function(c) return string.format("\\u%04x", c:byte()) end)) end
local function json(v)
  local t = type(v)
  if t == "string" then return '"' .. esc(v) .. '"' end
  if t == "number" then return (v ~= v or v == math.huge or v == -math.huge) and "null" or string.format("%.10g", v) end
  if t == "boolean" then return tostring(v) end
  if t ~= "table" then return "null" end
  local out = {}
  if #v > 0 then
    for i = 1, #v do out[i] = json(v[i]) end
    return "[" .. table.concat(out, ",") .. "]"
  end
  for k, x in pairs(v) do out[#out + 1] = json(tostring(k)) .. ":" .. json(x) end
  return "{" .. table.concat(out, ",") .. "}"
end
function T.flush()
  if not OUT then return end
  local f = io.open(OUT, "wb")
  if f then f:write(json({ loads = T.loads, draws = T.draws, fonts = T.fonts, shaders = T.shaders, prims = T.prims, shots = T.shots })); f:close() end
end

local newData = li.newImageData
li.newImageData = function(a, ...)
  local d = newData(a, ...)
  if type(a) == "string" then
    paths[d] = a
    T.loads[a .. "|data|" .. caller()] = { path = a, kind = "data", site = caller(), w = d:getWidth(), h = d:getHeight() }
  end
  return d
end
local probe = newData(1, 1)
local methods = getmetatable(probe).__index
local paste = methods.paste
methods.paste = function(self, src, ...)
  if paths[src] and not paths[self] then paths[self] = paths[src] end
  return paste(self, src, ...)
end
local newImage = lg.newImage
lg.newImage = function(a, ...)
  local im = newImage(a, ...)
  local p = type(a) == "string" and a or paths[a]
  local site = caller()
  if p then paths[im] = p end
  -- art the game builds in code (no file): keep a copy of each, so the audit can show it
  local gen = os.getenv("ART_GEN_DIR")
  if not p and gen and type(a) == "userdata" and (T.ngen or 0) < 400 then
    local ok, d = pcall(function() return a:typeOf("ImageData") and a or newData(a) end)
    if ok then
      T.ngen = (T.ngen or 0) + 1
      local f = io.open(string.format("%s/gen_%03d_%s_%dx%d.png", gen, T.ngen, site:gsub("[^%w]+", "-"), d:getWidth(), d:getHeight()), "wb")
      if f then f:write(d:encode("png"):getString()); f:close() end
    end
  end
  T.loads[(p or "(generated)") .. "|image|" .. site] = { path = p or "(generated)", kind = "image", site = site, w = im:getWidth(), h = im:getHeight() }
  return im
end
local newVideo = lg.newVideo
lg.newVideo = function(a, ...)
  if type(a) == "string" then T.loads[a .. "|video|"] = { path = a, kind = "video", site = caller() } end
  return newVideo(a, ...)
end

local draw = lg.draw
local function record(p, d, a, ...)
  local q, x, y, r, sx, sy
  local iw, ih = d:getDimensions()
  local qx, qy, qw, qh = 0, 0, iw, ih
  if type(a) == "userdata" and a.typeOf and a:typeOf("Quad") then
    qx, qy, qw, qh = a:getViewport(); x, y, r, sx, sy = ...
  elseif type(a) == "userdata" then
    local e1, e2, _, _, e5, e6 = a:getMatrix()
    x, y, r, sx, sy = 0, 0, 0, math.sqrt(e1 * e1 + e5 * e5), math.sqrt(e2 * e2 + e6 * e6)
  else
    x, y, r, sx, sy = a, ...
  end
  sx = sx or 1; sy = sy or sx
  local ox, oy = lg.transformPoint(0, 0)
  local ax, ay = lg.transformPoint(1, 0)
  local bx, by = lg.transformPoint(0, 1)
  local ex = math.abs(sx) * math.sqrt((ax - ox) ^ 2 + (ay - oy) ^ 2)
  local ey = math.abs(sy) * math.sqrt((bx - ox) ^ 2 + (by - oy) ^ 2)
  local c = lg.getCanvas()
  local tw, th
  if c and c.getDimensions then tw, th = c:getDimensions() else tw, th = lg.getDimensions() end
  local minf = d:getFilter()
  local site = caller()
  local key = table.concat({ p, qx, qy, qw, qh, string.format("%.3f", ex), string.format("%.3f", ey), minf, tw, th, site }, "|")
  local e = T.draws[key]
  if not e then
    local px, py = lg.transformPoint(x or 0, y or 0)
    e = { path = p, qx = qx, qy = qy, qw = qw, qh = qh, iw = iw, ih = ih, sx = ex, sy = ey, filter = minf,
      target = (c and "canvas " or "screen ") .. tw .. "x" .. th, site = site, n = 0, rotated = (r or 0) ~= 0,
      fractional = math.abs(px - math.floor(px + 0.5)) > 0.01 or math.abs(py - math.floor(py + 0.5)) > 0.01 }
    T.draws[key] = e
  end
  e.n = e.n + 1
  frame[p] = true
end
lg.draw = function(d, ...)
  local p = d and paths[d]
  if not p and d and d.typeOf and d:typeOf("Canvas") then p = "(canvas " .. d:getWidth() .. "x" .. d:getHeight() .. ")" end
  if p then record(p, d, ...) end
  return draw(d, ...)
end

local newFont = lg.newFont
lg.newFont = function(a, b, ...)
  local f = newFont(a, b, ...)
  local file = type(a) == "string" and a or "(love default)"
  local size = type(a) == "string" and (b or 12) or (a or 12)
  T.fonts[file .. "|" .. size .. "|" .. caller()] = { path = file, size = size, site = caller() }
  return f
end
local newImageFont = lg.newImageFont
lg.newImageFont = function(a, ...)
  if type(a) == "string" then T.loads[a .. "|imagefont|"] = { path = a, kind = "imagefont", site = caller() } end
  return newImageFont(a, ...)
end
local newShader = lg.newShader
lg.newShader = function(code, ...)
  local site = caller()
  T.shaders[site] = { site = site, chars = #tostring(code) }
  return newShader(code, ...)
end
for _, name in ipairs({ "rectangle", "circle", "ellipse", "arc", "line", "polygon", "points" }) do
  local orig = lg[name]
  lg[name] = function(...)
    local k = caller():gsub(":%d+$", "") .. "|" .. name
    T.prims[k] = (T.prims[k] or 0) + 1
    return orig(...)
  end
end

local capture = lg.captureScreenshot
lg.captureScreenshot = function(a)
  nshot = nshot + 1
  local shot = { n = nshot, name = type(a) == "string" and a or ("callback " .. nshot) }
  pendingShots[#pendingShots + 1] = shot
  if type(a) == "function" then
    return capture(function(img)
      local open = io.open
      io.open = function(path, mode) if path:match("%.png$") then shot.name = path end return open(path, mode) end
      local ok, err = pcall(a, img)
      io.open = open
      if not ok then error(err, 0) end
      T.flush()
    end)
  end
  return capture(a)
end
local present = lg.present
lg.present = function(...)
  if #pendingShots > 0 then
    for _, s in ipairs(pendingShots) do
      local list = {}
      for p in pairs(frame) do list[#list + 1] = p end
      table.sort(list)
      s.assets = list
      T.shots[#T.shots + 1] = s
    end
    pendingShots = {}
  end
  frame = {}
  presents = presents + 1
  if presents % 120 == 0 then T.flush() end
  return present(...)
end
local quit = love.event.quit
love.event.quit = function(...) T.flush(); return quit(...) end
_G.ART = T
return T
