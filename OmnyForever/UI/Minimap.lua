-- Omny Forever: the Minimap Button (no external libraries). Click toggles the
-- Hub, drag moves it around the minimap (angle in OmnyForeverDB.minimap).
-- Tooltip: "Omny Forever", one section per Loaded Module that registered a
-- tooltip, the click hint.
local _, ns = ...

local Core = OmnyForever
local C = Core.Style.COLOR

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local RADIUS = 80
local button

local function place()
  local angle = math.rad(OmnyForeverDB.minimap.angle)
  button:ClearAllPoints()
  button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)
end

local function onDragUpdate()
  local mx, my = Minimap:GetCenter()
  local cx, cy = GetCursorPosition()
  local scale = Minimap:GetEffectiveScale()
  OmnyForeverDB.minimap.angle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
  place()
end

-- The Minimap always owns the button. The editor works in screen units
-- while the persisted value remains an angle, even with a scaled minimap.
local function mapGeometry()
  local x, y = Minimap:GetCenter()
  local scale = Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale()
  return (x or 0) * scale, (y or 0) * scale, scale
end

local function atAngle(angle)
  local x, y, scale = mapGeometry()
  local r = RADIUS * scale
  return { point = "CENTER", relPoint = "BOTTOMLEFT",
    x = x + r * math.cos(math.rad(angle)), y = y + r * math.sin(math.rad(angle)) }
end

local function angleOf(p)
  local x, y = mapGeometry()
  return math.deg(math.atan2(p.y - y, p.x - x))
end

Core.RegisterAnchor("Core.Minimap", {
  module = "Core", label = "Minimap button", accent = C.accent,
  size = function()
    local _, _, scale = mapGeometry()
    return 31 * scale, 31 * scale
  end,
  read = function() return atAngle(OmnyForeverDB.minimap.angle) end,
  default = function() return atAngle(225) end,
  project = function(p) return atAngle(angleOf(p)) end,
  nudge = function(p, dx, dy) return atAngle(angleOf(p) + dx + dy) end,
  save = function(p)
    OmnyForeverDB.minimap.angle = angleOf(p) % 360
    place()
  end,
})

local function showTooltip(self)
  GameTooltip:SetOwner(self, "ANCHOR_LEFT")
  GameTooltip:AddLine("Omny Forever", C.accent[1], C.accent[2], C.accent[3])
  for _, m in ipairs(Core.Modules()) do
    if m.tooltip then
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(m.name, m.accent[1], m.accent[2], m.accent[3])
      m.tooltip(GameTooltip)
    end
  end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine("Click: Hub    Right-click: Edit layout    Drag: move", C.dim[1], C.dim[2], C.dim[3])
  GameTooltip:Show()
end

function MinimapButton.Init()
  button = CreateFrame("Button", "OmnyForeverMinimapButton", Minimap)
  button:SetSize(31, 31)
  button:SetFrameStrata("MEDIUM")
  button:SetFrameLevel(8)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:RegisterForDrag("LeftButton")
  button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

  local background = button:CreateTexture(nil, "BACKGROUND")
  background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  background:SetSize(20, 20)
  background:SetPoint("TOPLEFT", 7, -5)

  local icon = button:CreateTexture(nil, "ARTWORK")
  icon:SetTexture(Core.ICON)
  icon:SetSize(17, 17)
  icon:SetPoint("TOPLEFT", 7, -6)

  local border = button:CreateTexture(nil, "OVERLAY")
  border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  border:SetSize(53, 53)
  border:SetPoint("TOPLEFT")

  button:SetScript("OnClick", function(_, key)
    if key == "RightButton" then Core.OpenEditor() else Core.ToggleHub() end
  end)
  button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", onDragUpdate) end)
  button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  button:SetScript("OnEnter", showTooltip)
  button:SetScript("OnLeave", function() GameTooltip:Hide() end)
  place()
end
