local m=dofile("finishes.lua")
local seen,n={},0
local function check(f)
 if seen[f] then return end
 local file=assert(io.open(f,"rb"))
 file:close()
 seen[f]=true
 n=n+1
end
for c=0,3 do for k=0,3 do for id=1,8 do for l=0,1 do for f=0,1 do
 check(m.bunk({bunkCurtains=c,lockersW=k,lockersE=3-k},id,l==1,f==1))
end end end end end
assert(n==512)
for _,key in ipairs({"watchFlag","barracksRug","stove","barracksGlass"}) do
 assert(m.fixture({},key,true)==nil)
 for i=1,3 do for l=0,1 do
 local path,pool=m.fixture({[key]=i},key,l==1)
 check(path)
 if pool then check(pool) end
 end end
end
print(n,"unique paths checked")
