-- SCYLD / keep7. LÖVE 11, zero-based cells. No global state changes.
local M, lg, root = {}, love.graphics, "art/keep7/"
local manifest, cache = nil, {}

-- For the bundled manifest only (plain strings, numbers, booleans, tables).
-- M.configure(decodedTable) bypasses this reader.
local function readPack()
  local s = assert(love.filesystem.read(root.."manifest.json"))
  local pos = 1
  local function peek()
    pos = assert(s:find("%S",pos))
    return s:sub(pos,pos)
  end
  local function parse()
    local c = peek()
    pos = pos+1
    if c == '"' then
      local j = assert(s:find('"',pos,true))
      local text = s:sub(pos,j-1)
      pos = j+1
      return text
    elseif c == "{" or c == "[" then
      local close, result = c=="{" and "}" or "]", {}
      while peek() ~= close do
        local key = #result+1
        if c == "{" then
          key = parse()
          assert(peek()==":")
          pos = pos+1
        end
        result[key] = parse()
        if peek() ~= "," then break end
        pos = pos+1
      end
      assert(peek()==close)
      pos = pos+1
      return result
    end
    local j = assert(s:find("[,%s%]%}]",pos))
    local token = s:sub(pos-1,j-1)
    pos = j
    if token == "null" then return nil end
    if token == "true" then return true end
    if token == "false" then return false end
    return assert(tonumber(token),"Invalid manifest token: "..token)
  end
  return parse()
end

function M.clear(id)
  if id then cache[id]=nil else cache={} end
end
function M.configure(decoded)
  M.clear()
  manifest = decoded or readPack()
  return manifest
end
function M.spec(id)
  if not manifest then M.configure() end
  return assert(manifest.frames[id],"Unknown keep7 asset: "..id)
end
function M.frame(id,age,hold)
  local f = M.spec(id)
  age = age or 0
  if age<0 then return nil end
  if f.mode=="select" then
    assert(age==math.floor(age) and age<f.count,"Expected zero-based selection")
    return age
  end
  if f.mode=="static" then return 0 end
  local i = math.floor(age*f.fps)
  if f.mode=="loop" then return i%f.count end
  if i<f.count then return i end
  if hold==true or (hold==nil and f.holdLast) then return f.count-1 end
end

local function load(id)
  if cache[id] then return cache[id] end
  local f = M.spec(id)
  local path = root..manifest.files[id].path
  local w,h = f.size[1],f.size[2]
  local cap = math.min(8192,lg.getSystemLimits().texturesize)
  local cols, rows = f.columns or f.count, f.rows or 1
  assert(cap>=w and cap>=h*rows,"Texture cap too small for "..id)
  local batch, cells = math.floor(cap/w), {}
  local full
  if cols>batch or f.key then
    full=love.image.newImageData(path)
    if f.key then
      full:mapPixel(function(x,y,r,g,b,a)
        if r==0 and g==1 and b==0 then return 0,0,0,0 end
        return r,g,b,a
      end)
    end
  end
  for base=0,cols-1,batch do
    local count=math.min(cols-base,batch)
    local page
    if cols>batch then
      local part=love.image.newImageData(w*count,h*rows)
      part:paste(full,0,0,base*w,0,w*count,h*rows)
      page=lg.newImage(part)
      part:release()
    else
      page=lg.newImage(full or path)
    end
    page:setFilter("nearest","nearest")
    for row=0,rows-1 do
      for k=0,count-1 do
        local q=lg.newQuad(k*w,row*h,w,h,count*w,h*rows)
        cells[row*cols+base+k]={page,q,{}}
      end
    end
  end
  if full then full:release() end
  cache[id]=cells
  return cells
end
function M.cell(id,i)
  local cell=assert(load(id)[i or 0],"Cell index out of range")
  return cell[1],cell[2]
end
-- Caller owns colour and blend mode, as in watch.lua.
function M.draw(id,age,x,y,sx,sy,angle,hold)
  local i=M.frame(id,age,hold)
  if i==nil then return false end
  local image,q=M.cell(id,i)
  local p=M.spec(id).pivot
  lg.draw(image,q,x,y,angle or 0,sx or 1,sy or sx or 1,p[1],p[2])
  return true
end

-- Position the actor by the centre of its feet. Advance distance only on motion.
function M.walk(id,x,y,direction,distance,scale)
  local name=id.."_walk"
  local f=M.spec(name)
  local row=assert(({front=0,right=1,back=2,left=1})[direction])
  local phase=math.floor(distance*f.phaseCount/f.stride)%f.phaseCount
  local page,q=M.cell(name,row*f.phaseCount+phase)
  scale=scale or 1
  lg.push("all")
  lg.setColor(1,1,1,f.opacity)
  lg.draw(page,q,x,y,0,direction=="left" and -scale or scale,scale,f.size[1]/2,31)
  lg.pop()
end
return M
