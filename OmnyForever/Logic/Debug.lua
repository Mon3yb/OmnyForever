-- Omny Forever: the Debug Window's text (pure). A Module's debug command
-- writes its lines through OmnyForever.Debug instead of print; the lines go
-- into one window with a selectable, copyable text (UI/DebugWindow.lua), so
-- they can be pasted whole into a bug report.
local Core = OmnyForever

-- A line as plain text: colours and textures dropped, a link written as its
-- text and its link data ("[Linen Cloth] (item:2589:0:0:...)"), so pasted
-- text reads well and keeps everything the link said.
-- A secret value (Forever hides some from AddOns) is never read.
function Core.DebugPlain(text)
  if issecretvalue then
    local ok, secret = pcall(issecretvalue, text)
    if not ok or secret then return "<secret>" end
  end
  text = tostring(text)
  text = text:gsub("|H(.-)|h(.-)|h", "%2 (%1)")
  -- Forever's links are coloured by name: "|cnIQ2:".
  text = text:gsub("|cn[^:|]*:", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
  return text
end

-- Runs fill(print, ...) with a print that collects plain lines (several
-- arguments joined by spaces, like the global print). An error in fill ends
-- the list with an "ERROR:" line instead of losing what came before.
-- Returns the lines.
function Core.DebugLines(fill, ...)
  local lines = {}
  local function collect(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[i] = Core.DebugPlain((select(i, ...))) end
    local text = table.concat(parts, " ")
    for line in (text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = line end
  end
  local ok, err = pcall(fill, collect, ...)
  if not ok then lines[#lines + 1] = "ERROR: " .. Core.DebugPlain(err) end
  return lines
end

-- The first line of a Debug Window: what it is, when, which version and
-- client. info = { title, version, core, build, interface, time } (any may
-- be nil); core is the Core's version, shown after a Module's own.
function Core.DebugHeader(info)
  local parts = { (info.title or "?") .. " debug" }
  if info.version then parts[#parts + 1] = "version " .. info.version end
  if info.core then parts[#parts + 1] = "Core " .. info.core end
  if info.build then parts[#parts + 1] = "client " .. info.build .. (info.interface and (" (" .. info.interface .. ")") or "") end
  if info.time then parts[#parts + 1] = info.time end
  return table.concat(parts, ", ")
end
