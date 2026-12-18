-- SCYLD / siege5. LÖVE 11, zero-based cells. No global state changes.
local M, lg, root = {}, love.graphics, "art/siege5/"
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
  return assert(manifest.frames[id],"Unknown siege5 asset: "..id)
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

-- Three pinned pieces on a two-second cycle. Age is in seconds.
function M.colours(n,t,x,y,k)
  if not manifest then M.configure() end
  local v=manifest.layout.walls
  local id="colours_"..n
  k=k or 1
  local coords={v.colours[1],v.pennantAt[n],v.colours[2]}
  for i,xy in ipairs(coords) do
    M.draw(id..(i==2 and "_pennant" or "_tower"),t+v.colourPhase[i],
      x+k*xy[1],y+k*xy[2],k)
  end
end

function M.braziers(t,x,y,k,fade)
  if not manifest then M.configure() end
  local v=manifest.layout.walls
  k=k or 1
  fade=fade or 1
  if fade<=0 then return end
  lg.push("all")
  lg.setColor(1,1,1,fade)
  for i,xy in ipairs(v.braziers) do
    local u,w=x+xy[1]*k,y+xy[2]*k
    local age=t+v.brazierPhase[i]/32
    lg.setBlendMode("add","alphamultiply")
    M.draw("watch_radiance",age,u,w-19*k,k)
    lg.setBlendMode("alpha","alphamultiply")
    M.draw("watch_flame",age,u,w,k*.92*fade)
  end
  lg.pop()
end

-- Call after the corresponding Outworks collapse image, before foreground dust.
function M.falling(n,t,x,y,k,restored)
  local f=math.floor(t*10+0.00001)
  local wo="wall"..n
  local co="colours_"..n
  k=k or 1
  local function opacity(a) lg.setColor(1,1,1,math.max(0,math.min(1,a))) end
  lg.push("all")
  lg.setBlendMode("alpha","alphamultiply")
  if f<=6 then
    opacity((7-f)*.6)
    M.draw("clean_towers",0,x,y,k)
  end
  opacity(1)
  if f==0 then M.draw(wo.."_dress",0,x,y,k)
  elseif f<8 then M.draw(wo.."_break",(f-.95)/10,x,y,k) end
  if f>=7 then
    opacity((t-.68)*1.54)
    M.draw(wo.."_ruin",0,x,y,k)
  end
  if restored then
    if t>=1 then
      opacity((t-1)*2.5)
      M.draw(co.."_ruin",0,x,y,k)
    end
    if t<1.23 then
      opacity((1.23-t)*3)
      M.draw(co.."_fall",t,x,y,k)
    end
  end
  M.braziers(t,x,y,k,math.max(0,1-t*2.35))
  lg.pop()
end
return M
