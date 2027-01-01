-- Arcade: a player's icon, which is their murloc unless they chose another one, with its frame and level, one drawing for every size.
--   local a = ns.Avatar.New(parent, size)   a square frame; the caller places it. It takes no mouse.
--   a:SetPlayer(name, class)   who it is of: me, somebody else, a Dummy. class: what the caller knows of it, nil: nothing
--   a:Set(def)                 or anything: { icon (a key of Profile.ICONS, or "m-" and the text of a look), class, dummy, frame (a number), level }
--   a:SetIconSize(size)        another size
--   a:SetLocked(on)            pale and grey: a gold icon not earned yet
-- The level shows from LEVEL_FROM px on, a little over the lower right corner. An icon this client does not
-- know, or has no file of, shows the class instead.
--   ns.Avatar.Tooltip(owner, name, class)      hangs who somebody is on the mouse, below owner
--   ns.Avatar.Fit(fontString, text, short, width)   the text, or the short one where it has no room
--   ns.Avatar.Of(name, class)  what SetPlayer shows, and the title: see Profile:Of
local _, ns = ...

local Style, Art = ns.Style, ns.Art
local C = Style.COLOR
local floor, max, min = math.floor, math.max, math.min

local Avatar = { LEVEL_FROM = 24 }
ns.Avatar = Avatar

local function rgb(hex) return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 } end

-- The colours of the frames, by their numbers.
Avatar.FRAMES = { [0] = rgb("4a5564"), rgb("c17f4c"), rgb("c9d3df"), rgb("ffce53"), rgb("b98cf5") }

-- Behind the sprites: top and bottom.
local GOLD = { rgb("6b4312"), rgb("ffd56a") }
local BACK = {
  a_murlocs = { rgb("0f3c55"), rgb("5fa89a") }, a_demon = { rgb("3a0f1c"), rgb("a8372f") }, a_spider = { rgb("1d2440"), rgb("5a6fa8") },
  a_daily = { rgb("54305e"), rgb("ff9b52") }, a_sheep = { rgb("25513a"), rgb("7fbf5a") }, a_fear = { rgb("3a2a5e"), rgb("8d6bd0") },
  a_sap = { rgb("40303a"), rgb("94707a") }, a_fire = { rgb("5a1420"), rgb("ea6a34") },
}
for _, key in ipairs({ "hockey", "boom", "shove", "tictactoe", "cards", "solitaire" }) do BACK["a_" .. key] = Art.SKY[key] end

local DUMMY = "Interface\\Icons\\INV_Misc_Toy_01"
local ICONS = "Interface\\Icons\\"

-- Whether this client has an icon's file, as far as it tells; asked once.
local missing = {}
local function hasFile(tex, path)
  if missing[path] == nil then
    local gone = false
    if type(GetFileIDFromPath) == "function" then
      local ok, id = pcall(GetFileIDFromPath, path)
      gone = ok and type(id) == "number" and id <= 0
    end
    missing[path] = gone or tex:SetTexture(path) == false
  end
  return not missing[path]
end

-- Of whom --------------------------------------------------------------------------------------------

local function classOf(name)
  for _, member in ipairs(ns.App.Members()) do if member.name:lower() == name:lower() then return member.class end end
end

function Avatar.Of(name, class)
  if not name then return { class = class } end
  if name == ns.Practice.BOT or ns.Tables.IsDummy(name) then return { name = name, dummy = true } end
  class = class or classOf(name)
  local profile = ns.App.profile
  if profile then return profile:Of(name, class) end
  return { name = name, class = class }
end

-- The drawing ------------------------------------------------------------------------------------------

local function drawSprite(a, key, name)
  local inner = a.size - 2 * a.edge
  local art, back = Art.TEXTURE[name], a.grey and { { 0.10, 0.11, 0.13 }, { 0.20, 0.21, 0.24 } } or key:sub(1, 1) == "f" and GOLD or BACK[key]
  ns.Poster.Gradient(a.back, back[2], back[1])
  Art.Set(a.pic, name)
  local zoom = min(inner / art.w, inner / art.h) * 0.9
  if zoom >= 2 then zoom = floor(zoom * 2) / 2 end
  if zoom < 1 then a.pic:SetTexture(art.file, "CLAMP", "CLAMP", "LINEAR") end -- a shrunk one would lose whole rows
  a.pic:SetPoint("CENTER")
  a.pic:SetSize(floor(art.w * zoom + 0.5), floor(art.h * zoom + 0.5))
end

local function drawWhole(a, path)
  a.back:SetVertexColor(0, 0, 0, 1)
  a.pic:SetAllPoints(a.back)
  a.pic:SetTexture(path)
  a.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
end

-- A murloc before the sea: whole where there is room for all its pixels, else its head.
local function drawMurloc(a, look)
  local inner, back = a.size - 2 * a.edge, BACK.a_murlocs
  ns.Poster.Gradient(a.back, back[2], back[1])
  a.murloc = a.murloc or ns.MurlocPic.New(a, inner)
  a.murloc:SetPoint("CENTER")
  a.murloc:SetSize(inner, inner)
  a.murloc:Set(look, inner >= 32 and "on" or "idle", 1, inner < 32)
end

local function redraw(a)
  local def = a.def
  local frame = def.frame and Avatar.FRAMES[def.frame] and def.frame or 0
  local ink = Avatar.FRAMES[frame]
  a.edge = frame == 0 and 1 or a.size >= 48 and 3 or 2
  a.rim:SetVertexColor(ink[1], ink[2], ink[3], 1)
  a.back:ClearAllPoints()
  a.back:SetPoint("TOPLEFT", a.edge, -a.edge)
  a.back:SetPoint("BOTTOMRIGHT", -a.edge, a.edge)
  a.pic:ClearAllPoints()
  local icon = ns.Profile.ICONS[def.icon or ""]
  local look = ns.Murloc.Read((def.icon or ""):match("^m%-(.+)$"))
  a.pic:SetShown(def.dummy or not look)
  if a.murloc then a.murloc:SetShown(not def.dummy and look ~= nil) end
  if def.dummy then drawWhole(a, DUMMY)
  elseif look then drawMurloc(a, look)
  elseif icon and icon.art then drawSprite(a, icon.key, icon.art)
  elseif icon and icon.file and hasFile(a.pic, ICONS .. icon.file) then drawWhole(a, ICONS .. icon.file)
  else
    drawWhole(a, nil)
    Style.SetClassIcon(a.pic, icon and icon.class or def.class)
  end
  a.pic:SetDesaturated(a.grey == true)
  a.pic:SetAlpha(a.grey and 0.38 or 1)
  local level = a.size >= Avatar.LEVEL_FROM and def.level
  a.level:SetShown(level ~= nil and level ~= false)
  if level then
    a.level.text:SetText(tostring(level))
    a.level:SetSize(max(14, (a.level.text:GetStringWidth() or 0) + 5), 13)
    a.level.border(ink[1], ink[2], ink[3], 1)
  end
end

local function newLevel(a)
  local level = CreateFrame("Frame", nil, a)
  level:SetPoint("BOTTOMRIGHT", 4, -4)
  level:SetFrameLevel((a:GetFrameLevel() or 0) + 2) -- over the murloc
  Style.Fill(level, C.bg)
  level.border = Style.Border(level, C.line)
  level.text = Style.Text(level, "GameFontHighlightSmall", C.text)
  level.text:SetPoint("CENTER", 0, 0)
  return level
end

function Avatar.New(parent, size)
  local a = CreateFrame("Frame", nil, parent)
  a.size, a.def = size, {}
  a:SetSize(size, size)
  a.rim = Style.Fill(a, C.line, "BACKGROUND")
  a.back = Style.Rect(a, { 0, 0, 0, 1 }, "BORDER")
  a.pic = a:CreateTexture(nil, "ARTWORK")
  a.level = newLevel(a)

  function a:Set(def)
    local old = self.def
    if self.drawn and old.icon == def.icon and old.class == def.class and old.dummy == def.dummy and old.frame == def.frame and old.level == def.level then return end
    self.def, self.drawn = def, true
    redraw(self)
  end
  function a:SetPlayer(name, class) self:Set(Avatar.Of(name, class)) end
  function a:SetIconSize(n)
    if self.size == n then return end
    self.size = n
    self:SetSize(n, n)
    redraw(self)
  end
  function a:SetLocked(on)
    if self.grey == on then return end
    self.grey = on
    redraw(self)
  end
  return a
end

-- Beside it -----------------------------------------------------------------------------------------------

function Avatar.Fit(fs, text, short, width)
  fs:SetText(text)
  local wide = fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth() or fs:GetStringWidth()
  if (wide or 0) > width then fs:SetText(short) end
end

-- The name of a title's key, nil: none.
function Avatar.Title(key)
  local title = key and ns.Profile.TITLES[key]
  return title and title.name
end

function Avatar.Tooltip(owner, name, class)
  local who = Avatar.Of(name, class)
  if who.dummy then return end
  GameTooltip:SetOwner(owner, "ANCHOR_BOTTOMLEFT")
  GameTooltip:SetText(who.me and "You" or Style.PlayerName(Style.Short(name), who.class))
  local title = Avatar.Title(who.title)
  if title then GameTooltip:AddLine(title, C.amber[1], C.amber[2], C.amber[3]) end
  if who.level then GameTooltip:AddLine("Arcade level " .. (who.guess and "~" or "") .. who.level, C.text[1], C.text[2], C.text[3]) end
  for _, r in ipairs(not who.me and ns.App.stats and ns.App.stats:Opponents() or {}) do
    if r.name:lower() == name:lower() then
      GameTooltip:AddLine("You against each other: " .. r.w .. " won, " .. r.l .. " lost" .. (r.d > 0 and ", " .. r.d .. " drawn" or ""), C.dim[1], C.dim[2], C.dim[3])
    end
  end
  GameTooltip:Show()
end
