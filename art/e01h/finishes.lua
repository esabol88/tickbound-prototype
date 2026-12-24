-- Relative paths only. Pass a table of currently active design indices.
local M = {}
local function index(d,key)
  local i=d[key]
  if not i then return 0 end
  assert(i==0 or i==1 or i==2 or i==3,key)
  return i
end
function M.bunk(d,id,lit,fallen)
  assert(id>=1 and id<=8)
  local side=(id-1)%4<2 and "lockersW" or "lockersE"
  return ("textures/%02d/%s-%s-c%d-k%d.png"):format(id,lit and "lit" or "ambient",fallen and "empty" or "made",index(d,"bunkCurtains"),index(d,side))
end
function M.fixture(d,key,lit)
  local i=index(d,key)
  if i==0 then return nil end
  local name=assert(({watchFlag="standard",barracksRug="rug",stove="hearth",barracksGlass="glass"})[key])
  local suffix=i==1 and "" or tostring(i)
  local pool
  if name=="glass" or name=="hearth" then
    if lit then pool="wall/"..name.."Pool"..(name=="glass" and suffix or "")..".png" end
    name=name..(lit and "Lit" or "Cold")
  end
  return "wall/"..name..suffix..".png",pool
end
return M
