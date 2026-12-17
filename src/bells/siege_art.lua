-- Optional helper for LÖVE 11. Copy to src/bells/siege_art.lua.
-- All frames use zero-based indices. All origin and slice coordinates are cell pixels.
-- Example: require("src.bells.siege_art").draw("impact_1", age, x, y, 0.75)
local M = {}
local root = "art/siege2/"
local lg = love.graphics
local cache, meta = {}, {}

-- Read only the numeric and path fields that this fixed pack needs.
-- Call configure(decodedManifest) instead if the project already decodes JSON.
local function array(s, key)
  local a = s:match('"' .. key .. '"%s*:%s*(%b[])')
  if not a then return nil end
  local out = {}
  for n in a:gmatch("[%d%.%-]+") do out[#out+1] = tonumber(n) end
  return out
end
function M.configure(decoded)
  cache, meta = {}, {}
  if decoded then
    for _,f in pairs(decoded.files) do
      local id = assert(f.path:match("([%w_]+)%.png$"))
      meta[id] = {path=f.path, spec=assert(decoded.frames[id])}
    end
    return
  end
  local json = assert(love.filesystem.read(root .. "manifest.json"))
  local frames = assert(json:match('"frames"%s*:%s*(%b{})'))
  local files = assert(json:match('"files"%s*:%s*(%b{})'))
  for name,block in frames:gmatch('"([%w_]+)"%s*:%s*(%b{})') do
    local path = assert(files:match('"path"%s*:%s*"([%w_/]+/' .. name .. '%.png)"'), name)
    meta[name] = {path=path, spec={
      size=array(block,"size"), pivot=array(block,"pivot"),
      count=tonumber(block:match('"count"%s*:%s*(%d+)')),
      fps=tonumber(block:match('"fps"%s*:%s*([%d%.]+)')),
      mode=block:match('"mode"%s*:%s*"(%w+)"'),
      nineSlice=array(block,"nineSlice")
    }}
  end
end
function M.spec(name)
  if not next(meta) then M.configure() end
  return assert(meta[name], "No siege asset named " .. name).spec
end
function M.frame(name, age, hold)
  local s = M.spec(name)
  if age < 0 then return nil end
  if s.count == 1 then return 0 end
  local f = math.floor(age*s.fps)
  if s.mode == "loop" then return f % s.count end
  if f < s.count then return f end
  if hold then return s.count-1 end
end
local function get(name)
  if cache[name] then return cache[name] end
  local s = M.spec(name)
  local path = root .. meta[name].path
  local w,h = s.size[1],s.size[2]
  local cap = math.min(8192,lg.getSystemLimits().texturesize)
  assert(cap>=w and cap>=h, "Cell exceeds hardware cap")
  local per = math.floor(cap/w)
  local data
  if s.count > per then data = love.image.newImageData(path) end
  local result = {cells={},pages={}}
  for i=0,s.count-1,per do
    local count=math.min(per,s.count-i)
    local image
    if data then
      local sub=love.image.newImageData(w*count,h)
      sub:paste(data,0,0,i*w,0,count*w,h)
      image=lg.newImage(sub)
      sub:release()
    else
      image=lg.newImage(path)
    end
    local filter = (path:match("^company/") or path:match("^icons/")) and "nearest" or "linear"
    image:setFilter(filter,filter)
    result.pages[#result.pages+1]=image
    for j=0,count-1 do
      result.cells[i+j]={image,lg.newQuad(j*w,0,w,h,count*w,h)}
    end
  end
  if data then data:release() end
  cache[name]=result
  return result
end
function M.cell(name,i)
  local c=assert(get(name).cells[i],"Invalid zero-based frame index")
  return c[1],c[2]
end
-- Caller owns colour, opacity and blend mode. Pass negative sx and positive sy to mirror.
function M.draw(name,age,x,y,sx,sy,angle,hold)
  local i=M.frame(name,age,hold)
  if i==nil then return false end
  local im,q=M.cell(name,i)
  local p=M.spec(name).pivot
  lg.draw(im,q,x,y,angle or 0,sx or 1,sy or sx or 1,p[1],p[2])
  return true
end
-- Stretch the centre and sides. All four corner regions keep their original dimensions.
function M.panel(name,x,y,width,height)
  local s=M.spec(name)
  local edge=assert(s.nineSlice,"Panel has no nine-slice metadata")
  local left,top,right,bottom=edge[1],edge[2],edge[3],edge[4]
  local w,h=s.size[1],s.size[2]
  assert(width>=left+right and height>=top+bottom,"Panel is too small for the corners")
  local xs,ys={0,left,w-right,w},{0,top,h-bottom,h}
  local dx,dy={x,x+left,x+width-right,x+width},{y,y+top,y+height-bottom,y+height}
  local group=get(name)
  group.slices=group.slices or {}
  for j=1,3 do for i=1,3 do
    local k=(j-1)*3+i
    local sw,sh=xs[i+1]-xs[i],ys[j+1]-ys[j]
    local q=group.slices[k] or lg.newQuad(xs[i],ys[j],sw,sh,w,h)
    group.slices[k]=q
    lg.draw(group.pages[1],q,dx[i],dy[j],0,(dx[i+1]-dx[i])/sw,(dy[j+1]-dy[j])/sh)
  end end
end
function M.clear()
  cache={}
end
return M
