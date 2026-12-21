-- Omny Forever: the Debug Window. Every Module's debug command (/omny debug,
-- /gd debug, /snack debug, ...) shows its lines here instead of in chat, as
-- one text that is selected when it opens: Ctrl+C copies it whole, ready to
-- paste into a bug report. Chat gets one line saying so. Built the first
-- time it opens; Escape or Close hides it, Refresh runs the command again.
local Core = OmnyForever
local Style = Core.Style
local C = Style.COLOR

local WIDTH, HEIGHT = 720, 440
local TITLE_H, FOOT_H, PAD, BAR_W = 32, 40, 10, 4

local window, scroll, edit, bar, titleText
local shownText = ""
local rerun -- runs the last command again

local function num(v) return tonumber(v) or 0 end

local function updateBar()
  local range, view = num(scroll:GetVerticalScrollRange()), num(scroll:GetHeight())
  bar:SetView(num(scroll:GetVerticalScroll()), view, view + range)
end

local function scrollTo(offset)
  local range = num(scroll:GetVerticalScrollRange())
  scroll:SetVerticalScroll(math.max(0, math.min(offset, range)))
  updateBar()
end

local function selectAll()
  edit:SetFocus()
  edit:HighlightText()
end

local function createWindow()
  window = CreateFrame("Frame", "OmnyForeverDebugWindow", UIParent)
  window:SetSize(WIDTH, HEIGHT)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetToplevel(true)
  window:SetMovable(true)
  window:SetClampedToScreen(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart", window.StartMoving)
  window:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetUserPlaced(false)
  end)
  window:Hide()
  tinsert(UISpecialFrames, "OmnyForeverDebugWindow") -- Escape closes it
  Style.Fill(window, { C.bg[1], C.bg[2], C.bg[3], 1 })
  Style.Border(window, C.line, "OVERLAY")

  local title = CreateFrame("Frame", nil, window)
  title:SetPoint("TOPLEFT"); title:SetPoint("TOPRIGHT"); title:SetHeight(TITLE_H)
  Style.Fill(title, C.title)
  titleText = Style.Text(title, "GameFontNormal", C.accent)
  titleText:SetPoint("LEFT", 12, 0)
  local close = CreateFrame("Button", nil, title)
  close:SetSize(24, 24)
  close:SetPoint("RIGHT", -6, 0)
  local x = Style.Text(close, "GameFontHighlight", C.dim)
  x:SetPoint("CENTER")
  x:SetText("x")
  close:SetScript("OnEnter", function() x:SetTextColor(C.accent[1], C.accent[2], C.accent[3]) end)
  close:SetScript("OnLeave", function() x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
  close:SetScript("OnClick", function() window:Hide() end)

  local box = CreateFrame("Frame", nil, window)
  box:SetPoint("TOPLEFT", PAD, -(TITLE_H + PAD))
  box:SetPoint("BOTTOMRIGHT", -PAD, FOOT_H)
  Style.Fill(box, C.panel)
  Style.Border(box, C.line)

  scroll = CreateFrame("ScrollFrame", nil, box)
  scroll:SetPoint("TOPLEFT", 6, -6)
  scroll:SetPoint("BOTTOMRIGHT", -(BAR_W + 10), 6)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    scrollTo(num(self:GetVerticalScroll()) - delta * 3 * 14)
  end)
  scroll:SetScript("OnScrollRangeChanged", updateBar)

  edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(0) -- no limit
  edit:SetFontObject(ChatFontNormal)
  edit:SetWidth(WIDTH - 2 * PAD - BAR_W - 22)
  edit:SetTextInsets(2, 2, 2, 2)
  scroll:SetScrollChild(edit)
  -- Read-only: typing puts the text back (selected, so a copy still works).
  edit:SetScript("OnTextChanged", function(self, userInput)
    if userInput then self:SetText(shownText); self:HighlightText() end
  end)
  edit:SetScript("OnEscapePressed", function() window:Hide() end)
  -- Keep the cursor in view while selecting with the keyboard.
  edit:SetScript("OnCursorChanged", function(_, _, y, _, height)
    local top, h, view, current = -num(y), num(height), num(scroll:GetHeight()), num(scroll:GetVerticalScroll())
    if top < current then scrollTo(top)
    elseif top + h > current + view then scrollTo(top + h - view) end
  end)
  -- A click in the empty part of the box selects everything again.
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", selectAll)

  bar = Style.ScrollBar(box, BAR_W, HEIGHT - TITLE_H - FOOT_H - 2 * PAD - 12)
  bar:SetPoint("TOPRIGHT", -6, -6)

  local hint = Style.Text(window, "GameFontHighlightSmall", C.dim)
  hint:SetPoint("BOTTOMLEFT", PAD + 2, 14)
  hint:SetText("Everything is selected: Ctrl+C copies it (Cmd+C on a Mac), then paste it where you report.")

  local closeButton = Style.Button(window, "Close", 80, 22, function() window:Hide() end)
  closeButton:SetPoint("BOTTOMRIGHT", -PAD, 9)
  local again = Style.Button(window, "Refresh", 80, 22, function() if rerun then rerun() end end)
  again:SetPoint("RIGHT", closeButton, "LEFT", -6, 0)
  local all = Style.Button(window, "Select all", 90, 22, selectAll)
  all:SetPoint("RIGHT", again, "LEFT", -6, 0)
end

-- Shows text (lines joined by newlines) under the title, selected.
function Core.ShowDebugWindow(title, text, again)
  if not window then createWindow() end
  shownText = text
  rerun = again
  titleText:SetText(title)
  edit:SetText(text)
  window:Show()
  window:Raise()
  edit:SetCursorPosition(0)
  scrollTo(0)
  selectAll()
end

-- The header's facts from the client: the AddOn's version and the Core's
-- (both read from their TOC, so no Module needs a number of its own here),
-- the client build.
local function headerInfo(title, addOn)
  local info = { title = title }
  local getMeta = C_AddOns and C_AddOns.GetAddOnMetadata
  local function version(name)
    if not (getMeta and name) then return nil end
    local ok, v = pcall(getMeta, name, "Version")
    if ok and type(v) == "string" then return v end
  end
  info.version = version(addOn)
  if addOn ~= "OmnyForever" then info.core = version("OmnyForever") end
  if GetBuildInfo then
    local version, build, _, interface = GetBuildInfo()
    info.build = tostring(version) .. "." .. tostring(build)
    info.interface = interface and tostring(interface)
  end
  local ok, now = pcall(date, "%Y-%m-%d %H:%M:%S")
  if ok and type(now) == "string" then info.time = now end
  return info
end

-- A Module's debug command: runs fill(print, ...) with a print that
-- collects lines (see Logic/Debug.lua) and shows them in the Debug Window,
-- with a header line (title, the AddOn's version, the client). Print (the
-- Module's chat Printer) says in chat that the window opened. If the window
-- can't be shown, the lines go to chat as before.
--   title  the Module's name, e.g. "GoldDigger"
--   addOn  its AddOn folder, e.g. "OmnyForever_GoldDigger" (for the version)
function Core.Debug(title, addOn, Print, fill, ...)
  local args, n = { ... }, select("#", ...)
  local function run()
    local lines = Core.DebugLines(fill, unpack(args, 1, n))
    local text = Core.DebugHeader(headerInfo(title, addOn)) .. "\n" .. table.concat(lines, "\n")
    local ok, err = pcall(Core.ShowDebugWindow, title .. " debug", text, run)
    if ok then
      Print(string.format("debug - %d lines in the Debug Window (Ctrl+C copies them).", #lines))
    else
      Print("debug (the Debug Window failed: " .. tostring(err) .. ")")
      for _, line in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage(line) end
    end
  end
  run()
end
