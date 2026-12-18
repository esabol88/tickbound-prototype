-- SCYLD · third siege art pack. Zero-based frames and pixel pivots.
local M = {}
local root = "art/siege3/"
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
    local filter = (path:find("/atmosphere/") or path:find("/board/")) and "linear" or "nearest"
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
-- Scene drawing for the supplied 1184 by 806 board.
local glyphs=[=[ ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,;:'"!?-–—()/&+−×%·’‘“”…=→[]#]=]
local fonts={}
local function color(hex,a)
 lg.setColor(tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5,6),16)/255,a or 1)
end
local function white(a) lg.setColor(1,1,1,a or 1) end
local function clamp(v) return math.min(1,math.max(0,v)) end
function M.font(id)
 if not fonts[id] then
  local f=lg.newImageFont(root.."type/watch_"..id..".png",glyphs,(id=="display" or id=="gold") and -2 or 0)
  f:setFilter("linear","nearest")
  fonts[id]=f
 end
 return fonts[id]
end
function M.size(n) return n>=25 and n/26 or n/12 end
function M.typeface(n) return M.font(n>=25 and "display" or "shadow"),M.size(n) end
function M.text(font,str,x,y,w,align,k,fit)
 str=tostring(str)
 if fit then k=math.min(k,(w-.2)/math.max(1,font:getWidth(str))) end
 lg.setFont(font)
 lg.printf(str,x,y,w/k+.05,align or "left",0,k,k)
end
local function centre(id,str,x,y,w,s,c,a)
 color(c or "ffffff",a)
 local f=M.font(id)
 local k=math.min(s,(w-.2)/math.max(1,f:getWidth(str)))
 M.text(f,str,x-w*.5,y-f:getHeight()*k*.5,w,"center",k,false)
end
local function selectCell(id,i,x,y,s,t)
 local im,q=M.cell(id,i)
 lg.draw(im,q,x,y,0,s or 1,t or s or 1)
end
local previous,changed,fade
function M.reset()
 M.round=nil;previous=nil;changed=-100;fade=1
end
M.reset()
function M.clock(round,t)
 round=math.max(1,math.min(7,round))
 if M.round~=round then
  previous=M.round;changed=previous and t or -100;M.round=round
  if previous then
   for _,key in ipairs({"sky","far","mid","stage","brazier"}) do cache["watch_"..key.."_0"..previous]=nil end
  end
 end
 fade=clamp((t-changed)/1.35)
 if fade==1 and previous then cache["watch_grade_0"..previous]=nil;previous=nil end
end
function M.grade(x,y,w,h)
 if previous then white(1-fade);M.draw("watch_grade_0"..previous,0,x,y,w/1536,h/1024) end
 white(fade);M.draw("watch_grade_0"..M.round,0,x,y,w/1536,h/1024)
end
function M.header(name,t)
 white()
 M.draw("watch_header",0,0,0,1184/1536,65/64)
 selectCell("watch_track",M.round-1,18,12,.94,1)
 M.draw("watch_advance",t-changed,37+(M.round-1)*37.6,32)
 M.draw("watch_goal",0,834,4)
 centre("gold",name,592,33,284,1.21)
 centre("display","Hold until dawn",1004,20,276,1.00,"ffda8b")
 centre("shadow","7 rounds, or kill the enemy captain",1004,43,296,1.31,"d4dfea")
end
local star={.58,1,.98,.85,.32,0,0}
local fire={.62,1,.92,.82,.57,.37,.21}
local farTint={"bf6498","3960a0","1c3255","33415b","64798c","dd93a9","f68971"}
local nearTint={"4c3273","142a56","0b1431","192644","374a64","6a7397","98527e"}
function M.world(round,t,x,y,w,h,a)
 local n=round or M.round or 1
 local suffix="_0"..n
 lg.push("all");lg.translate(x,y);lg.scale(w/1536,h/1024)
 white();M.draw("watch_sky"..suffix,0,0,0)
 lg.setBlendMode("add")
 if star[n]>0 then white(star[n]);M.draw("watch_twinkle",t,0,0) end
 lg.setBlendMode("alpha")
 for i,depth in ipairs({"far","near"}) do
  local off=math.floor(t*(i==1 and -5 or 12))%1024
  color(i==1 and farTint[n] or nearTint[n],i==1 and .45 or .55)
  for j=-1,1 do M.draw("watch_cloud_"..depth,0,off+j*1024,i==1 and 222 or 137) end
 end
 white();M.draw("watch_far"..suffix,0,0,0)
 M.draw("watch_mid"..suffix,0,0,0)
 lg.setBlendMode("add");white(fire[n]);M.draw("watch_campfires",t,0,468)
 lg.setBlendMode("alpha");white();M.draw("watch_stage"..suffix,0,0,0)
 lg.setBlendMode("add")
 for j,u in ipairs(M.braziers==false and {} or {77,1459}) do -- (Scyld: off, the braziers painted out of the stage)
  white(.42+.12*math.sin(t*10+j*4)+.09*math.sin(t*17+j*2))
  M.draw("watch_brazier"..suffix,0,u,676,.92)
 end
 if n==7 then white(.54+.13*math.sin(t*1.6));M.draw("watch_sunbeams",0,0,0) end
 lg.setBlendMode("alpha")
 if a<1 then color("060619",1-a);lg.rectangle("fill",0,0,1536,1024) end
 lg.pop()
end
function M.ribbon(text,champ,t,dur)
 local key=champ and "watch_champion" or "watch_company"
 local rem=dur-t
 white(clamp(math.min(t,rem)*10))
 if t<8/24 then M.draw(key.."_open",t,592,111,.86)
 elseif rem<8/24 then M.draw(key.."_close",8/24-rem,592,111,.86,.86,0,true)
 else M.draw(key.."_lintel",0,592,111,.86) end
 local a=clamp((math.min(t,rem)-.14)*8)
 if a>0 then centre(champ and "gold" or "display",text,592,112,612,1.56,champ and "ffffff" or "fff2d9",a) end
end
local sx={.60,1.28,1.14,.92,1.03,1}
local sy={.42,1.1,1.2,1.05,.98,1}
function M.number(diff,enemy,big,x,y,age,a)
 if diff==0 or (age and age<0) then return end
 local key="watch_"..(diff>0 and "heal" or enemy and "host" or "wound")
 local size=big and "_large" or "_small"
 local str=(diff>0 and "+" or "-")..math.abs(diff)
 local k=(big and 1 or .52)*math.max(1,#str/2.5)
 local j=age and math.min(6,math.floor(age*18)+1) or 6
 white(a);M.draw(key.."_slash",0,x,y,k*sx[j],k*sy[j])
 if age then M.draw(key.."_pop",age,x,y,k) end
 local advance=big and 33 or 16
 for i=1,#str do
  local ch=str:sub(i,i)
  local im,q=M.cell(key..size,tonumber(ch) or (ch=="+" and 10 or 11))
  local p=M.spec(key..size).pivot
  lg.draw(im,q,x+(i-(#str+1)/2)*advance*sx[j],y,0,sx[j],sy[j],p[1],p[2])
 end
end
function M.result(u,enemy,x,t,a,y)
 y=y or 304
 M.number(u.after-u.before,enemy,true,x,y,t,a)
 if t>.28 then
  local id=u.after<=0 and (enemy and "broken" or "fallen") or "holds"
  white(a);M.draw("watch_"..id,t-.28,x,y+91,.82,.82,0,true)
 end
end
function M.breach(t,head,sub)
 white();M.draw("watch_breach_drop",t,592,298,.90,.90,0,true)
 local a=clamp((t-.22)*7)
 centre("gold",head,592,278,545,1.18,"ffffff",a)
 centre("shadow",sub,592,308,540,1.6,"ffe5c8",a)
end
return M
