-- SCYLD / siege6. LÖVE 11, zero-based cells. No global state changes.
local M, lg, root = {}, love.graphics, "art/siege6/"
local manifest, cache, dust = nil, {}, {}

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
  dust={}
end
function M.configure(decoded)
  M.clear()
  manifest = decoded or readPack()
  return manifest
end
function M.spec(id)
  if not manifest then M.configure() end
  return assert(manifest.frames[id],"Unknown siege6 asset: "..id)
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
-- Index is a zero-based frame even for a timed panel.
function M.panel(id,x,y,width,height,index)
  local f=M.spec(id)
  local edge=assert(f.nineSlice,"Missing nine-slice data")
  local l,t,r,b=edge[1],edge[2],edge[3],edge[4]
  local w,h=f.size[1],f.size[2]
  assert(width>=l+r and height>=t+b,"Panel smaller than its insets")
  local cell=assert(load(id)[index or 0],"Panel index out of range")
  local image,q,slices=cell[1],cell[2],cell[3]
  local u,v=q:getViewport()
  local iw,ih=image:getDimensions()
  local xs,ys={0,l,w-r,w},{0,t,h-b,h}
  local dx,dy={x,x+l,x+width-r,x+width},{y,y+t,y+height-b,y+height}
  for j=1,3 do for i=1,3 do
    local k=(j-1)*3+i
    local dw,dh=dx[i+1]-dx[i],dy[j+1]-dy[j]
    if dw>0 and dh>0 then
      local sw,sh=xs[i+1]-xs[i],ys[j+1]-ys[j]
      slices[k]=slices[k] or lg.newQuad(u+xs[i],v+ys[j],sw,sh,iw,ih)
      lg.draw(image,slices[k],dx[i],dy[j],0,dw/sw,dh/sh)
    end
  end end
end

-- The campaign is numbered from one. All image cells start at zero.
function M.stage(siege)
  if not manifest then M.configure() end
  return assert(manifest.layout.snow.stageForSiege[siege],"Expected siege 1..10")
end
function M.stageIcon(s,x,y,k)
  return M.draw("stage_icons",s-1,x,y,k)
end
local direction={front=0,right=1,back=2,left=3}
function M.pose(dir,action,phase)
  local d=assert(direction[dir],"Unknown direction")
  if action=="stand" then return 32+d end
  assert(action=="walk" or action=="run","Expected walk, run or stand")
  return (action=="run" and 16 or 0)+d*4+math.floor(phase or 0)%4
end

-- Build a separate, clipped snow mask once per actor and stage. Raw sheets are immutable.
local function snowMask(id,s)
  local key=id.."/"..s
  if dust[key] then return dust[key] end
  local host=love.image.newImageData(root..manifest.files["host_"..s].path)
  local body=love.image.newImageData(root..manifest.files[id].path)
  host:mapPixel(function(x,y,r,g,b,a)
    if a==0 then return 0,0,0,0 end
    local u,v,w,alpha=body:getPixel(x,y)
    if alpha==0 or (u==0 and v==1 and w==0) then return 0,0,0,0 end
    return r,g,b,a
  end)
  body:release()
  local image=lg.newImage(host)
  host:release()
  image:setFilter("nearest","nearest")
  dust[key]=image
  return image
end

-- Takes a slug such as "hounds", a roster id such as "57" or a full frame id.
function M.crowd(id,dir,action,phase,x,y,k,stage,tilt)
  if not manifest then M.configure() end
  id=tostring(id)
  id=manifest.frames[id] and id or (tonumber(id) and "hero_" or "crowd_")..id
  local f=M.spec(id)
  assert(f.key and f.columns==4 and f.rows==9,"Expected clan figure")
  local i=M.pose(dir,action,phase)
  local image,q=M.cell(id,i)
  k=k or 1
  lg.draw(image,q,x,y,tilt or 0,k,k,f.pivot[1],f.pivot[2])
  if stage and stage>0 then
    lg.draw(snowMask(id,stage),q,x,y,tilt or 0,k,k,f.pivot[1],f.pivot[2])
  end
  return true
end
-- Call when moving between stages to discard unused weather pages.
function M.useStage(stage)
  if not manifest then M.configure() end
  assert(stage>=1 and stage<=4 and stage==math.floor(stage))
  for id,entry in pairs(cache) do
    local f=manifest.frames[id]
    if f.stage and f.stage~=stage then cache[id]=nil end
  end
  dust={}
end
function M.weather(stage,layer,t,x,y,k)
  if layer=="wind" and stage<3 then return false end
  local id
  if layer=="frost" or layer=="wind" then id=layer.."_"..stage
  else id="fall_"..stage.."_"..layer end
  return M.draw(id,t,x or 0,y or 0,k)
end
function M.drift(stage,wall,x,y,k,thawTime)
  M.draw("drift_"..stage.."_wall"..wall,0,x,y,k)
  if stage==4 and thawTime then M.draw("melt",thawTime,x,y,k) end
  return true
end
return M
