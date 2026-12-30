-- BetaCarrot: the Conditions sub-view of the Module Tab. Above: a PRESET /
-- PRESET, CHANGED / OWN SITUATION tag, the rule text and "Reset to Preset"
-- (only while changed). Below: the Core's Conditions editor (OmnyForever
-- UI/Conditions.lua), the same as SnackBar's. Every click goes through
-- Settings and takes effect at once (UI.Edited re-evaluates).
local _, ns = ...

local UI = ns.UI

local Style = UI.Style
local C = Style.COLOR

local BAR_H = 30

local view -- the sub-view's frame
local key  -- the Situation shown

local function db() return ns.App.db end

local editor = OmnyForever.NewConditionsEditor(Style, {
  model = ns.Conditions,
  setState = function(block, state) ns.Settings.SetBlockState(db(), key, block, state) end,
  toggle = function(block, value) ns.Settings.ToggleValue(db(), key, block, value) end,
  edited = function() UI.Edited() end,
  openPlaces = function() UI.OpenZonePicker(key) end,
  closePlaces = function() UI.CloseZonePicker() end,
})

local function textWidth(fs, text)
  local w = fs:GetStringWidth()
  if type(w) ~= "number" or w <= 0 then w = #(text or "") * 6 end
  return math.ceil(w)
end

local function createBar()
  local bar = CreateFrame("Frame", nil, view)
  bar:SetPoint("TOPLEFT")
  bar.tag = CreateFrame("Frame", nil, bar)
  bar.tag:SetPoint("LEFT", 0, 2)
  bar.tag:SetHeight(18)
  bar.tag.setBorder = Style.Border(bar.tag, C.line)
  bar.tag.text = Style.Text(bar.tag, "GameFontDisableSmall", C.dim)
  bar.tag.text:SetPoint("CENTER")
  bar.explain = Style.Text(bar, "GameFontDisableSmall", C.faint)
  bar.explain:SetPoint("LEFT", bar.tag, "RIGHT", 10, 0)
  bar.explain:SetText("All Conditions must hold. Several values: one of them is enough.")
  bar.reset = Style.Button(bar, "Reset to Preset", 100, 18, function()
    ns.Settings.ResetConditions(db(), key)
    UI.CloseZonePicker()
    UI.Edited()
  end)
  bar.reset:SetPoint("RIGHT", -8, 2)
  bar.reset:SetScript("OnEnter", function(self)
    local situation = db().situations[key]
    local preset = situation and situation.preset and ns.Situations.PRESETS[situation.preset]
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("Reset to Preset")
    GameTooltip:AddLine("Puts back the Conditions of the " .. (preset and preset.name or "")
      .. " Preset. The name and the gear stay.", 1, 1, 1, true)
    GameTooltip:Show()
  end)
  bar.reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
  view.bar = bar
end

-- Builds the sub-view into `frame`; called once by UI.BuildTab.
function UI.BuildConditions(frame, w, h)
  view = frame
  createBar()
  editor.Build(view)
  editor.view:SetPoint("TOPLEFT", 0, -BAR_H)
  UI.conditions, UI.conditionsEditor = editor.rows, editor -- for tests/smoke.lua
  UI.ResizeConditions(w, h)
end

-- Lays the sub-view out `w` wide and `h` high; UI.RefreshConditions follows.
function UI.ResizeConditions(w, h)
  view.bar:SetSize(w, BAR_H)
  editor.Resize(w, h - BAR_H)
end

local function setTag(text, changed)
  local tag = view.bar.tag
  tag.text:SetText(text)
  tag:SetWidth(textWidth(tag.text, text) + 12)
  local line, color = changed and C.changed or C.line, changed and C.accentSoft or C.dim
  tag.setBorder(line[1], line[2], line[3], 1)
  tag.text:SetTextColor(color[1], color[2], color[3])
end

function UI.RefreshConditions(situationKey)
  key = situationKey
  local situation = db().situations[key]
  view.bar:SetShown(situation ~= nil)
  editor.view:SetShown(situation ~= nil)
  if not situation then return end
  local changed = ns.Settings.IsPresetChanged(db(), key)
  if situation.preset then setTag(changed and "PRESET, CHANGED" or "PRESET", changed) else setTag("OWN SITUATION") end
  view.bar.reset:SetShown(changed)
  editor.Refresh(key, situation.conditions)
end
