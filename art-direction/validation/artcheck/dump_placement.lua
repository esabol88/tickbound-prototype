-- luajit dump_placement.lua ROOT  -> one line per placed room piece: room id file x y w h baseline
local root = arg[1]
local p = io.popen('find "' .. root .. '/art/painted/Scenes" -name placement.lua | sort')
for path in p:lines() do
  local chunk = loadfile(path)
  local ok, t = pcall(chunk or error)
  if ok and type(t) == "table" and t.layers then
    local ids = {}
    for id in pairs(t.layers) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
      local l = t.layers[id]
      if type(l) == "table" and l.file and l.at and l.size then
        print(table.concat({ t.id, id, "art/painted/" .. l.file, l.at[1], l.at[2], l.size[1], l.size[2], l.baseline or "" }, "\t"))
      end
    end
  end
end
