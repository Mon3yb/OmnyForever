-- Omny Forever Core: the global OmnyForever table Modules use (Modules cannot
-- share the addon namespace, see docs/adr/0001).
local Core = {}
OmnyForever = Core

-- Which game this is. Ask for what differs, not for the client: realms (names are "Name-Realm" and there are no
-- surnames). WoW Forever is what everything is written for, so whatever is not known to be Retail counts as it.
-- Here and not in a file of its own: a new file is missing after an update until the client restarts.
local interface = type(GetBuildInfo) == "function" and select(4, GetBuildInfo()) or 0
local retail = WOW_PROJECT_ID ~= nil and WOW_PROJECT_ID == WOW_PROJECT_MAINLINE and (tonumber(interface) or 0) >= 100000
Core.Flavor = {
  realms = retail,
  subtitle = retail and "Retail Edition" or "Your WoW Forever AddOns",
}

-- Descriptors are registered at file load. Only inspect saved variables and
-- live frames when editing, after login, including for lazily built windows.
local anchors, byId = {}, {}
function Core.RegisterAnchor(id, descriptor)
  assert(type(id) == "string" and not byId[id], "Invalid or duplicate anchor: " .. tostring(id))
  for _, key in ipairs({ "size", "read", "default", "save" }) do
    assert(type(descriptor[key]) == "function", id .. " missing " .. key)
  end
  descriptor.id = id
  byId[id] = descriptor
  anchors[#anchors + 1] = descriptor
  return descriptor
end

function Core.GetAnchors()
  local result = {}
  for i, descriptor in ipairs(anchors) do result[i] = descriptor end
  return result
end

-- Unscaled windows with a single position field in their existing DB.
-- Returns a restore function for windows that used to have fixed positions.
function Core.RegisterWindowAnchor(module, field, label, accent, database, window, width, height, point, y)
  local function default() return { point = point, relPoint = point, x = 0, y = y } end
  local function read()
    local db = database()
    local p = db and db[field]
    if type(p) == "table" and type(p.point) == "string" then return p end
  end
  local function restore()
    local f = window()
    if not f then return end
    local p = read() or default()
    f:ClearAllPoints()
    f:SetClampedToScreen(true)
    f:SetPoint(p.point, UIParent, p.relPoint or p.point, tonumber(p.x) or 0, tonumber(p.y) or 0)
  end
  Core.RegisterAnchor(module .. "." .. field, {
    module = module, label = label, accent = accent, default = default, read = read,
    size = function()
      local f = window()
      return width, f and f:IsShown() and f:GetHeight() or height
    end,
    save = function(p)
      database()[field] = p
      restore()
    end,
  })
  return restore
end

-- The logo (candle and infinity, Media/Icon.tga): Minimap Button, AddOn list (TOC IconTexture) and Hub title.
Core.ICON = "Interface\\AddOns\\OmnyForever\\Media\\Icon"

-- A Module's chat print: "<Name>: text" with the name in the Module's colour
-- (hex "rrggbb").
function Core.Printer(name, hex)
  local prefix = "|cff" .. hex .. name .. "|r: "
  return function(text)
    DEFAULT_CHAT_FRAME:AddMessage(prefix .. text)
  end
end

-- A Module's debug command, in chat: only until UI/DebugWindow.lua replaces it
-- (a new file: missing after an update until the client restarts, while a
-- reload already brings the Modules that call it).
function Core.Debug(_, _, Print, fill, ...)
  Print("debug")
  fill(print, ...)
end

-- Modules ---------------------------------------------------------------------

local modules = {}

-- A Loaded Module registers itself once, at load:
--   key      unique id (the Module's name without "OmnyForever_")
--   name     display name
--   accent   { r, g, b } in 0..1
--   tab      optional builder of its Module Tab: tab(page), page is an empty
--            frame filling the Hub below the context row; called once, the first
--            time the tab is shown. Without one the Module has no Module Tab.
--            Set page.OmnyResize = function(width, height) ... end for
--            layout updates. The dimensions are in unscaled page units.
--   tooltip  optional: tooltip(GameTooltip) adds the Module's lines to the
--            Minimap Button tooltip, below a heading with its name.
function Core.RegisterModule(def)
  assert(type(def) == "table" and type(def.key) == "string", "OmnyForever.RegisterModule: key missing")
  assert(type(def.name) == "string", "OmnyForever.RegisterModule: name missing (" .. def.key .. ")")
  assert(type(def.accent) == "table", "OmnyForever.RegisterModule: accent missing (" .. def.key .. ")")
  for _, m in ipairs(modules) do
    if m.key == def.key then error("OmnyForever.RegisterModule: " .. def.key .. " is already registered", 2) end
  end
  modules[#modules + 1] = def
end

-- The registered Modules in registration order (a copy of the list).
function Core.Modules()
  local list = {}
  for i, m in ipairs(modules) do list[i] = m end
  return list
end

-- News ------------------------------------------------------------------------

local news = {}

-- A Module's news for the What's New window, once at load, from its News.lua:
--   key      the key it registers with (the Core's own: "OmnyForever")
--   icon     its picture in the window: a file name in Interface\Icons, or a path
--   entries  its versions, newest first (the format: Logic/News.lua)
--   targets  optional: what a [label](target) in a line opens, by name. The
--            Hub is already on the Module's page when target() is called; it
--            shows the right sub-page and may return the frame to highlight.
function Core.RegisterNews(key, icon, entries, targets)
  assert(type(key) == "string" and type(icon) == "string" and type(entries) == "table",
    "OmnyForever.RegisterNews: key, icon or entries missing")
  assert(not news[key], "OmnyForever.RegisterNews: " .. tostring(key) .. " is already registered")
  news[key] = {
    icon = icon:find("\\", 1, true) and icon or "Interface\\Icons\\" .. icon, entries = entries, targets = targets or {},
  }
end

-- The news registered for `key` ({ icon, entries, targets }), or nil.
function Core.News(key) return news[key] end
