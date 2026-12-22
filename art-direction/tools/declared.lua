-- Prints every strip the painted and upper placement files declare: file<TAB>cell w<TAB>cell h<TAB>frames<TAB>source.
local seen = {}
local function walk(t, src, depth)
  if depth > 8 then return end
  local f = t.file or t.strip
  local cell, frames = t.cell, t.frames
  if t.sheet and type(t.sheet) == "table" then cell, frames = t.sheet.cell, t.sheet.frames end
  if type(f) == "string" and type(cell) == "table" and tonumber(cell[1]) then
    print(table.concat({ "art/painted/" .. f, cell[1], cell[2], tonumber(frames) or "", src }, "\t"))
  end
  for _, v in pairs(t) do if type(v) == "table" then walk(v, src, depth + 1) end end
end
local p = io.popen("find art/painted -name '*.lua'")
for path in p:lines() do
  local chunk = loadfile(path)
  if chunk then
    local ok, t = pcall(chunk)
    if ok and type(t) == "table" then walk(t, path, 0) end
  end
end
