-- GoldDigger: the page Settings: four cards. What each does is said under it.
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local SettingsView = {}
ns.SettingsView = SettingsView

local PAD, GAP, IN = 16, 14, 14
local HEAD_H, OPTION_H = 38, 52
local frame
local cards, options = {}, {}

local function onOff(get, set)
  return function(row)
    local b = Style.Switch(row, "", function(on) set(on) end)
    b:SetHitRectInsets(-6, -6, -6, -6)
    b:SetPoint("TOPRIGHT", -IN, 0)
    row.refresh = function() b:SetOn(get()) end
    row.control = b
  end
end

local function stepper(value, step)
  return function(row)
    local set = Style.Stepper(row, 56, step)
    set:SetPoint("TOPRIGHT", -IN, 2)
    row.refresh = function() set.value:SetText(value()) end
    row.control = set
  end
end

local function button(label, width, click)
  return function(row)
    local b = Style.Button(row, label, width, 22, click)
    b:SetPoint("TOPRIGHT", -IN, 2)
    row.control = b
  end
end

-- Read when the page is built: ns.App does not exist while this file loads.
local function cardList()
  local App = ns.App
  return {
    { title = "Start and stop by itself", options = {
      { key = "loot", label = "At first loot", hint = "Your first loot starts a Session.", make = onOff(App.Auto, App.SetAuto) },
      { key = "dungeon", label = "On dungeon entry", hint = "Entering a dungeon starts one. It goes on through deaths and resets.",
        make = onOff(App.AutoDungeon, App.SetAutoDungeon) },
      { key = "idle", label = "Stop after", hint = "Without loot. With On dungeon entry never inside one. Sessions you start yourself stay.",
        make = stepper(function() return App.AutoIdle() .. " min" end, App.StepAutoIdle) },
    } },
    { title = "Dungeon reset", options = {
      { key = "reset", label = "Auto reset instance", hint = "Leaving a dungeon alive resets it. For playing alone; in a group switch it on in the Session window.",
        make = onOff(App.ResetAlone, App.SetResetAlone) },
      { key = "delay", label = "Countdown", hint = "Time to press Keep or to walk back in.",
        make = stepper(function() return App.ResetDelay() .. " s" end, App.StepResetDelay) },
    } },
    { title = "Session", options = {
      { key = "compact", label = "Compact", hint = "One line instead of the window. A right-click on it switches, too.",
        make = onOff(App.Compact, function(on) if on ~= App.Compact() then App.ToggleCompact() end end) },
      { key = "away", label = "Say Away in chat", hint = "A line when the clock stops because you are AFK, and when it goes on.",
        make = onOff(App.AwayChat, App.SetAwayChat) },
      { key = "left", label = "Count loot left in a boss", hint = "What InstaYoink leaves in a dungeon boss counts as looted: the game mails it. Only when you are alone.",
        make = onOff(App.CountLeft, App.SetCountLeft) },
    } },
    { title = "Prices", options = {
      { key = "reprice", label = "Saved Sessions", hint = "Values every item again at today's auction and vendor prices.",
        make = button("Reprice all", 90, function() ns.Tab.AskRepriceAll() end) },
      { key = "luck", label = "Luck begins at", hint = "A single item worth this much stays in the Haul, but does not count to what a farm usually pays.",
        make = stepper(function() return App.Luck() .. "g" end, App.StepLuck) },
      { key = "exceptions", label = "Item exceptions", hint = "Right-click an item in Sessions or Stock to ignore it or to always use its vendor price.",
        make = button("Show", 90, function() ns.ExceptionList.Open() end) },
    } },
  }
end

local function buildCard(def)
  local card = Style.Card(frame)
  Style.Line(card, "GameFontNormal", C.accent, IN, 12):SetText(def.title)
  card.options = {}
  for i, o in ipairs(def.options) do
    local row = CreateFrame("Frame", nil, card)
    row:SetPoint("TOPLEFT", 0, -HEAD_H - (i - 1) * OPTION_H)
    row:SetPoint("TOPRIGHT", 0, -HEAD_H - (i - 1) * OPTION_H)
    row:SetHeight(OPTION_H)
    row.label = Style.Line(row, "GameFontHighlight", C.text, IN, 1)
    row.label:SetText(o.label)
    row.hint = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.hint:SetPoint("TOPLEFT", IN, -18)
    row.hint:SetJustifyH("LEFT")
    row.hint:SetText(o.hint)
    o.make(row)
    card.options[i], options[o.key] = row, row
  end
  return card
end

function SettingsView.Refresh()
  for _, row in pairs(options) do
    if row.refresh then row.refresh() end
  end
  local n = #ns.App.Exceptions()
  options.exceptions.label:SetText("Item exceptions" .. (n > 0 and Style.Tinted(C.dim, "  " .. n .. (n == 1 and " item" or " items")) or ""))
  options.reprice.control:SetAlpha(#ns.App.Saved() > 0 and 1 or 0.4)
end

function SettingsView.Reflow() end -- its Layout is all

function SettingsView.Layout(w, _, top)
  local cardW = math.min(520, math.floor((w - 2 * PAD - GAP) / 2))
  local y = top + 12
  for i = 1, #cards, 2 do
    local height = 0
    for k = i, math.min(i + 1, #cards) do height = math.max(height, HEAD_H + #cards[k].options * OPTION_H + 6) end
    for k = i, math.min(i + 1, #cards) do
      local card = cards[k]
      card:ClearAllPoints()
      card:SetPoint("TOPLEFT", PAD + (k - i) * (cardW + GAP), -y)
      card:SetSize(cardW, height)
      for _, row in ipairs(card.options) do row.hint:SetWidth(cardW - 2 * IN - 40) end
    end
    y = y + height + GAP
  end
end

function SettingsView.Build(parent)
  frame, cards, options = parent, {}, {}
  for i, def in ipairs(cardList()) do cards[i] = buildCard(def) end
  frame.options = options
end
