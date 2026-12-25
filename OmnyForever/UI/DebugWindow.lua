-- Omny Forever: the Debug Window. Every Module's debug command (/omny debug,
-- /gd debug, /snack debug, ...) shows its lines here instead of in chat, as
-- one text that is selected when it opens: Ctrl+C copies it whole, ready to
-- paste into a bug report. Chat gets one line saying so. Built the first
-- time it opens; Escape or Close hides it, Refresh runs the command again.
local Core = OmnyForever
local Style = Core.Style
local C = Style.COLOR

local WIDTH, HEIGHT = 760, 480
local FOOT_H, PAD, INSET, BAR_W = 44, 12, 10, 4
local TITLE_H = 29 -- Style.Window's title bar and its border

local window, scroll, edit, bar, titleText, factsText
local shownText = ""
local rerun -- runs the last command again
-- Frames during which the cursor does not scroll the text: selecting it all
-- puts the cursor at its end, and the window would open at the last line.
local hold = 0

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
  hold = 2
  edit:SetFocus()
  edit:HighlightText()
end

-- The title bar: the logo, the command's name in the accent and the header's
-- facts (versions, client, time) dim behind it.
local function fillTitle()
  local logo = window.bar:CreateTexture(nil, "ARTWORK")
  logo:SetSize(18, 18)
  logo:SetPoint("LEFT", PAD, 0)
  logo:SetTexture(Core.ICON)
  logo:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  titleText = window.titleText
  titleText:ClearAllPoints()
  titleText:SetPoint("LEFT", logo, "RIGHT", 8, 0)
  factsText = Style.Text(window.bar, "GameFontDisableSmall", C.dim)
  factsText:SetPoint("LEFT", titleText, "RIGHT", 10, 0)
  factsText:SetPoint("RIGHT", window.close, "LEFT", -8, 0)
  factsText:SetJustifyH("LEFT")
  factsText:SetWordWrap(false)
end

-- The footer: what to do on the left, the buttons on the right. The hint ends
-- where the buttons start, so it never runs under them.
local function createFooter()
  local foot = CreateFrame("Frame", nil, window)
  foot:SetPoint("BOTTOMLEFT", 1, 1); foot:SetPoint("BOTTOMRIGHT", -1, 1); foot:SetHeight(FOOT_H)
  Style.Fill(foot, C.title)
  local rule = Style.Rect(foot, C.line, "BORDER")
  rule:SetPoint("TOPLEFT"); rule:SetPoint("TOPRIGHT"); rule:SetHeight(1)

  local close = Style.Button(foot, "Close", 80, 24, function() window:Hide() end)
  close:SetPoint("RIGHT", -PAD, 0)
  local again = Style.Button(foot, "Refresh", 80, 24, function() if rerun then rerun() end end)
  again:SetPoint("RIGHT", close, "LEFT", -8, 0)
  local all = Style.PrimaryButton(foot, "Select all", 96, 24, selectAll)
  all:SetPoint("RIGHT", again, "LEFT", -8, 0)

  local hint = Style.Text(foot, "GameFontHighlightSmall", C.dim)
  hint:SetPoint("LEFT", PAD, 0)
  hint:SetPoint("RIGHT", all, "LEFT", -PAD, 0)
  hint:SetJustifyH("LEFT")
  hint:SetWordWrap(false)
  local key = { C.text[1] * 255, C.text[2] * 255, C.text[3] * 255 }
  hint:SetText(string.format("|cff%02x%02x%02xCtrl+C|r copies the selected text (Cmd+C on a Mac)", key[1], key[2], key[3]))
end

local function createWindow()
  window = Style.Window(WIDTH, HEIGHT, "", { name = "OmnyForeverDebugWindow", strata = "DIALOG" })
  window:SetPoint("CENTER")
  tinsert(UISpecialFrames, "OmnyForeverDebugWindow") -- Escape closes it
  fillTitle()
  createFooter()

  local box = CreateFrame("Frame", nil, window)
  box:SetPoint("TOPLEFT", PAD, -(TITLE_H + PAD))
  box:SetPoint("BOTTOMRIGHT", -PAD, FOOT_H + PAD)
  Style.Fill(box, C.panel)
  Style.Border(box, C.line)

  scroll = CreateFrame("ScrollFrame", nil, box)
  scroll:SetPoint("TOPLEFT", INSET, -INSET)
  scroll:SetPoint("BOTTOMRIGHT", -(BAR_W + 2 * INSET), INSET)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(self, delta)
    scrollTo(num(self:GetVerticalScroll()) - delta * 3 * 14)
  end)
  scroll:SetScript("OnScrollRangeChanged", updateBar)

  edit = CreateFrame("EditBox", nil, scroll)
  edit:SetMultiLine(true)
  edit:SetAutoFocus(false)
  edit:SetMaxLetters(0) -- no limit
  edit:SetFontObject(GameFontHighlightSmall)
  edit:SetTextColor(C.text[1], C.text[2], C.text[3])
  edit:SetWidth(WIDTH - 2 * PAD - BAR_W - 3 * INSET)
  -- No SetSpacing: the client draws the selection without it, so it drifts
  -- away from the text line by line (seen in game).
  -- The selection in the accent instead of the game's grey; looks only, so a
  -- client without it still shows the window.
  pcall(function() edit:SetHighlightColor(C.accent[1], C.accent[2], C.accent[3], 0.22) end)
  scroll:SetScrollChild(edit)
  -- Read-only: typing puts the text back (selected, so a copy still works).
  edit:SetScript("OnTextChanged", function(self, userInput)
    if userInput then hold = 2; self:SetText(shownText); self:HighlightText() end
  end)
  edit:SetScript("OnEscapePressed", function() window:Hide() end)
  -- Keep the cursor in view while selecting with the keyboard.
  edit:SetScript("OnCursorChanged", function(_, _, y, _, height)
    if hold > 0 then return end
    local top, h, view, current = -num(y), num(height), num(scroll:GetHeight()), num(scroll:GetVerticalScroll())
    if top < current then scrollTo(top)
    elseif top + h > current + view then scrollTo(top + h - view) end
  end)
  window:SetScript("OnUpdate", function() if hold > 0 then hold = hold - 1 end end)
  -- A click in the empty part of the box selects everything again.
  box:EnableMouse(true)
  box:SetScript("OnMouseDown", selectAll)

  bar = Style.ScrollBar(box, BAR_W, HEIGHT - TITLE_H - FOOT_H - 2 * PAD - 2 * INSET, function(offset)
    scrollTo(offset)
    selectAll() -- the click took the focus from the text: Ctrl+C must still copy it
  end)
  bar:SetPoint("TOPRIGHT", -INSET, -INSET)
end

-- Shows text (lines joined by newlines) under the title, selected, from its
-- first line; facts (optional) stand dim behind the title.
function Core.ShowDebugWindow(title, text, again, facts)
  if not window then createWindow() end
  shownText = text
  rerun = again
  titleText:SetText(title)
  factsText:SetText(facts or "")
  hold = 2
  edit:SetText(text)
  window:Show()
  window:Raise()
  edit:SetCursorPosition(0)
  selectAll()
  scrollTo(0)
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
    local header = Core.DebugHeader(headerInfo(title, addOn))
    local text = header .. "\n" .. table.concat(lines, "\n")
    local facts = header:sub(#title + #" debug, " + 1)
    local ok, err = pcall(Core.ShowDebugWindow, title .. " debug", text, run, facts)
    if ok then
      Print(string.format("debug - %d lines in the Debug Window (Ctrl+C copies them).", #lines))
    else
      Print("debug (the Debug Window failed: " .. tostring(err) .. ")")
      for _, line in ipairs(lines) do DEFAULT_CHAT_FRAME:AddMessage(line) end
    end
  end
  run()
end
