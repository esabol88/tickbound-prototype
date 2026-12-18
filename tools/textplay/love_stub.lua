-- A stand-in for LÖVE, so the game's own Lua runs with no window (tools/textplay: the text version for
-- ChatGPT and other programs). Graphics, sound and images are inert objects; the file system reads the game's
-- folder and writes saves to SAVE_DIR; the clock is a simulated one the driver advances.
-- ROOT and SAVE_DIR are set by the driver (play.py) before this file runs.
local ROOT, SAVE = ROOT or ".", SAVE_DIR or "save"

-- An inert object: any method returns another inert object, except the few measurements code does arithmetic on.
local inert
local NUM = { getWidth = 32, getHeight = 32, getAscent = 12, getDescent = 3, getLineHeight = 1, getBaseline = 12,
  getDPIScale = 1, getPixelWidth = 32, getPixelHeight = 32, getSample = 0, getSampleCount = 1, getDuration = 1,
  getVolume = 1, tell = 0, getChannelCount = 1, getSampleRate = 22050, getLayerCount = 1, getMipmapCount = 1 }
local mt = {}
mt.__index = function(_, k)
  if NUM[k] then return function() return NUM[k] end end
  if k == "getDimensions" then return function() return 32, 32 end end
  if k == "getViewport" then return function() return 0, 0, 32, 32 end end
  if k == "getPixel" then return function() return 0, 0, 0, 0 end end
  if k == "getWrap" then return function(_, text) return 100, { tostring(text or "") } end end
  if k == "isPlaying" or k == "isLooping" or k == "hasGlyphs" then return function() return false end end
  if k == "mapPixel" or k == "send" or k == "hasUniform" then return function() end end
  if k == "type" or k == "typeOf" then return function() return "Inert" end end
  return function() return inert() end
end
mt.__call = function() return inert() end
inert = function() return setmetatable({}, mt) end

local clock = 0
local function module(t) return setmetatable(t or {}, { __index = function() return function() return inert() end end }) end

-- files: the game's folder for reading, SAVE_DIR for writing (and reading back what was written)
local function exists(p) local f = io.open(p, "rb"); if f then f:close(); return true end end
local function isdir(p) local ok = os.rename(p, p); return ok and not exists(p .. "/.") == false end
local function savePath(p) return SAVE .. "/" .. p end
local function gamePath(p) return ROOT .. "/" .. p end
local function readAll(p) local f = io.open(p, "rb"); if not f then return nil end; local s = f:read("*a"); f:close(); return s end
local fs = module({
  read = function(p) local s = readAll(savePath(p)) or readAll(gamePath(p)); if s then return s, #s end; return nil, "Could not open " .. p end,
  write = function(p, s) local f = assert(io.open(savePath(p), "wb")); f:write(s); f:close(); return true end,
  append = function(p, s) local f = assert(io.open(savePath(p), "ab")); f:write(s); f:close(); return true end,
  remove = function(p) return os.remove(savePath(p)) ~= nil end,
  getInfo = function(p)
    if exists(savePath(p)) or exists(gamePath(p)) then return { type = "file", size = 1, modtime = 0 } end
    if PLAY_ISDIR and (PLAY_ISDIR(savePath(p)) or PLAY_ISDIR(gamePath(p))) then return { type = "directory" } end
    return nil
  end,
  load = function(p)
    local s = readAll(savePath(p)) or readAll(gamePath(p))
    if not s then error("Could not open file " .. p .. ". Does not exist.") end
    return assert(loadstring(s, "@" .. p))
  end,
  lines = function(p) local s = readAll(savePath(p)) or readAll(gamePath(p)) or ""; return s:gmatch("([^\n]*)\n?") end,
  getSaveDirectory = function() return SAVE end,
  getAppdataDirectory = function() return SAVE .. "/appdata-none" end,
  getSource = function() return ROOT end,
  getWorkingDirectory = function() return ROOT end,
  getIdentity = function() return "scyld-text" end,
  setIdentity = function() end,
  createDirectory = function() return true end,
  getDirectoryItems = function(p) return PLAY_LISTDIR and PLAY_LISTDIR(gamePath(p)) or {} end,
  isFused = function() return false end,
})

local rng = function(seed)
  local g = { seed = seed or 1 }
  local function nxt() g.seed = (g.seed * 1103515245 + 12345) % 2147483648; return g.seed / 2147483648 end
  g.random = function(_, a, b) local r = nxt(); if not a then return r end; if not b then a, b = 1, a end; return a + math.floor(r * (b - a + 1)) end
  g.randomNormal = function(_, sd, mean) return (mean or 0) + (sd or 1) * (nxt() + nxt() + nxt() - 1.5) end
  g.setSeed = function(_, s) g.seed = s end
  g.getSeed = function() return g.seed end
  return g
end

love = {
  _version = "11.4", _version_major = 11, _version_minor = 4, _headless = true,
  getVersion = function() return 11, 4, 0, "Mysterious Mysteries" end,
  graphics = module({
    getWidth = function() return 1280 end, getHeight = function() return 720 end,
    getDimensions = function() return 1280, 720 end,
    getDPIScale = function() return 1 end,
    getScissor = function() return nil end,
    getCanvas = function() return nil end, getShader = function() return nil end,
    getColor = function() return 1, 1, 1, 1 end,
    getCanvasFormats = function() return { normal = true, rgba8 = true } end,
    getSupported = function() return {} end, getSystemLimits = function() return { texturesize = 8192 } end,
    getFont = function() return inert() end,
    transformPoint = function(x, y) return x, y end, inverseTransformPoint = function(x, y) return x, y end,
    isActive = function() return false end,
  }),
  image = module({ newImageData = function() return inert() end }),
  audio = module({ newSource = function() return inert() end, stop = function() end, setVolume = function() end, getActiveSourceCount = function() return 0 end }),
  sound = module({ newSoundData = function() return inert() end }),
  video = module({}),
  font = module({}),
  filesystem = fs,
  timer = module({
    getTime = function() return clock end, getDelta = function() return 1 / 60 end,
    getFPS = function() return 60 end, step = function() return 1 / 60 end, sleep = function() end,
  }),
  math = module({
    random = function(a, b) if not a then return math.random() end; if not b then return math.random(a) end; return math.random(a, b) end,
    newRandomGenerator = function(seed) return rng(seed) end,
    setRandomSeed = function(s) math.randomseed(s) end,
    noise = function() return 0.5 end,
    triangulate = function() return {} end,
    newTransform = function() return inert() end,
  }),
  mouse = module({
    getPosition = function() return -1000, -1000 end, getX = function() return -1000 end, getY = function() return -1000 end,
    isDown = function() return false end, setVisible = function() end, setCursor = function() end,
  }),
  keyboard = module({ isDown = function() return false end, setKeyRepeat = function() end }),
  window = module({ getMode = function() return 1280, 720, {} end, setTitle = function() end, getFullscreen = function() return false end }),
  event = module({ quit = function() LOVE_QUIT = true end, push = function() end }),
  system = module({ getOS = function() return "Headless" end }),
  data = module({}),
  thread = module({}),
  physics = module({}),
  joystick = module({}),
  touch = module({ getTouches = function() return {} end }),
  handlers = {},
}
function LOVE_ADVANCE(dt) clock = clock + dt end
package.path = ROOT .. "/?.lua;" .. ROOT .. "/?/init.lua;" .. package.path
if not package.preload.utf8 then
  package.preload.utf8 = function()
    local u = {}
    u.charpattern = "[%z\1-\127\194-\244][\128-\191]*"
    function u.len(s) local n = 0; for _ in s:gmatch(u.charpattern) do n = n + 1 end; return n end
    function u.offset(s, n) if n <= 0 then return nil end; local i, c = 1, 0
      for p in s:gmatch("()" .. u.charpattern) do c = c + 1; if c == n then return p end end
      return #s + 1 end
    function u.char(...) local out = {}; for _, c in ipairs({ ... }) do
      if c < 128 then out[#out + 1] = string.char(c)
      elseif c < 2048 then out[#out + 1] = string.char(192 + math.floor(c / 64), 128 + c % 64)
      else out[#out + 1] = string.char(224 + math.floor(c / 4096), 128 + math.floor(c / 64) % 64, 128 + c % 64) end end
      return table.concat(out) end
    function u.codes(s) return s:gmatch("()(" .. u.charpattern .. ")") end
    return u
  end
end
return love
