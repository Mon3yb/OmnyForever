-- Omny Forever: shared flat dark UI building blocks (no templates, no
-- libraries). Winter look: a cool, bluish dark base, snow-white text; each
-- Module brings its own accent (OmnyForever.NewStyle).
local Core = OmnyForever

local WHITE = "Interface\\Buttons\\WHITE8X8"

-- Shared base colours; `accent` is the Omny Forever ice blue (#8CD3F5).
local BASE = {
  bg = { 0.063, 0.075, 0.094, 0.97 },
  panel = { 0.090, 0.106, 0.133, 1 },
  button = { 0.090, 0.106, 0.133, 1 },
  title = { 0.106, 0.125, 0.157, 1 },
  line = { 0.153, 0.180, 0.220, 1 },
  track = { 0.208, 0.235, 0.275, 1 }, -- a switch that is off
  text = { 0.937, 0.957, 0.980 },
  dim = { 0.541, 0.580, 0.631 },
  faint = { 0.361, 0.392, 0.443 },
  accent = { 0.549, 0.827, 0.961 },
}

-- Item quality colours (0 = poor … 5 = legendary), independent of client APIs.
local QUALITY = {
  [0] = { 0.616, 0.616, 0.616 }, [1] = { 1, 1, 1 }, [2] = { 0.118, 1, 0 },
  [3] = { 0, 0.439, 0.867 }, [4] = { 0.639, 0.208, 0.933 }, [5] = { 1, 0.502, 0 },
}

local COIN = { g = "|cffffd100", s = "|cffc7c7cf", c = "|cffeda55f" }

-- Where a scroll bar's thumb sits (pure): a list of `total` lines showing
-- `visible` of them from line `first` (0-based), on a bar `length` long.
-- Returns the thumb's offset from the top and its length (at least minLen,
-- default 12), or nil when everything fits (no bar).
function Core.ScrollThumb(first, visible, total, length, minLen)
  if total <= visible then return nil end
  local size = math.max(minLen or 12, math.floor(length * visible / total + 0.5))
  local range = total - visible
  first = math.max(0, math.min(first, range))
  return math.floor((length - size) * first / range + 0.5), size
end

-- The reverse (pure): the first line shown when the thumb (`size` long) is
-- dragged so that its top is `offset` below the top of the bar.
function Core.ScrollLine(offset, size, visible, total, length)
  local travel, range = length - size, total - visible
  if travel <= 0 or range <= 0 then return 0 end
  return math.floor(math.max(0, math.min(1, offset / travel)) * range + 0.5)
end

-- A Style: COLOR = BASE with `overrides` (a Module's accent, extra colours)
-- on top, and the building blocks drawn in those colours.
function Core.NewStyle(overrides)
  local C = {}
  for k, v in pairs(BASE) do C[k] = v end
  for k, v in pairs(overrides or {}) do C[k] = v end

  local Style = { COLOR = C, QUALITY = QUALITY }

  function Style.Rect(frame, color, layer)
    local t = frame:CreateTexture(nil, layer or "ARTWORK")
    t:SetTexture(WHITE)
    t:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
    return t
  end

  function Style.Fill(frame, color, layer)
    local t = Style.Rect(frame, color, layer or "BACKGROUND")
    t:SetAllPoints()
    return t
  end

  -- 1px border; returns a setter to recolour it.
  function Style.Border(frame, color, layer)
    local lines = {}
    for i = 1, 4 do lines[i] = Style.Rect(frame, color, layer or "BORDER") end
    local top, bottom, left, right = lines[1], lines[2], lines[3], lines[4]
    top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(1)
    bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT"); bottom:SetHeight(1)
    left:SetPoint("TOPLEFT"); left:SetPoint("BOTTOMLEFT"); left:SetWidth(1)
    right:SetPoint("TOPRIGHT"); right:SetPoint("BOTTOMRIGHT"); right:SetWidth(1)
    return function(r, g, b, a)
      for _, l in ipairs(lines) do l:SetVertexColor(r, g, b, a or 1) end
    end
  end

  function Style.Text(frame, template, color, layer)
    local fs = frame:CreateFontString(nil, layer or "OVERLAY", template or "GameFontHighlight")
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    return fs
  end

  -- Faint accent wash while the mouse is over a button.
  function Style.Highlight(button, alpha)
    local hl = Style.Rect(button, { C.accent[1], C.accent[2], C.accent[3], alpha or 0.15 }, "HIGHLIGHT")
    hl:SetAllPoints()
  end

  -- In-page navigation. The accent marks the selected view while the
  -- text stays light even for modules with saturated accents.
  function Style.ViewButton(parent, text, width, height)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontNormalSmall", C.dim)
    b.label:SetPoint("CENTER", 0, 1)
    b.label:SetText(text)
    b.mark = Style.Rect(b, C.accent)
    b.mark:SetPoint("BOTTOMLEFT")
    b.mark:SetPoint("BOTTOMRIGHT")
    b.mark:SetHeight(2)
    local fill = Style.Fill(b, { C.accent[1], C.accent[2], C.accent[3], 0.12 })
    function b:SetActive(active)
      local color = active and C.text or C.dim
      self.label:SetTextColor(color[1], color[2], color[3])
      self.mark:SetShown(active)
      fill:SetShown(active)
    end
    b:SetActive(false)
    return b
  end

  -- Flat button with a centred label; onClick(button) on click.
  function Style.Button(parent, label, width, height, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    Style.Fill(b, C.button)
    Style.Border(b, C.line)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.text)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnClick", onClick)
    return b
  end

  -- Pill switch with a label to its right. onChange(isOn) is called on click.
  function Style.Switch(parent, label, onChange)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(30, 16)
    local track = Style.Fill(b, C.track, "ARTWORK")
    local knob = Style.Rect(b, { 0.7, 0.7, 0.7, 1 }, "OVERLAY")
    knob:SetSize(12, 12)
    local text = Style.Text(b, "GameFontHighlightSmall", C.dim)
    text:SetPoint("LEFT", b, "RIGHT", 7, 0)
    text:SetText(label)
    b.label = text
    function b:SetOn(on)
      self.on = on
      knob:ClearAllPoints()
      if on then
        track:SetVertexColor(C.accent[1], C.accent[2], C.accent[3], 1)
        knob:SetVertexColor(1, 1, 1, 1)
        knob:SetPoint("RIGHT", -2, 0)
        text:SetTextColor(C.text[1], C.text[2], C.text[3])
      else
        track:SetVertexColor(C.track[1], C.track[2], C.track[3], 1)
        knob:SetVertexColor(0.67, 0.67, 0.67, 1)
        knob:SetPoint("LEFT", 2, 0)
        text:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
      end
    end
    b:SetScript("OnClick", function(self)
      self:SetOn(not self.on)
      onChange(self.on)
    end)
    b:SetHitRectInsets(0, -180, -3, -3) -- the label is clickable too
    b:SetOn(false)
    return b
  end

  -- Flat tick box (a filled accent square when ticked). onChange(isTicked)
  -- is called on click; box:SetTicked(on) sets it without calling it.
  function Style.Check(parent, onChange)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    Style.Fill(b, C.panel)
    Style.Border(b, C.track)
    Style.Highlight(b, 0.25)
    local mark = Style.Rect(b, C.accent, "OVERLAY")
    mark:SetPoint("TOPLEFT", 4, -4)
    mark:SetPoint("BOTTOMRIGHT", -4, 4)
    function b:SetTicked(on)
      self.ticked = on
      mark:SetShown(on)
    end
    b:SetScript("OnClick", function(self)
      self:SetTicked(not self.ticked)
      onChange(self.ticked)
    end)
    b:SetTicked(false)
    return b
  end

  -- Square item icon with the default border cropped, on a 1px frame.
  function Style.Icon(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    Style.Fill(holder, C.line)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    holder.icon = icon
    return holder
  end

  -- A thin scroll bar: a track with a thumb in the accent showing which part
  -- of a list is on screen (Core.ScrollThumb). width x length; place it with
  -- SetPoint. bar:SetView(first, visible, total) moves the thumb and hides
  -- the bar when everything fits. seek(first) (optional) makes it draggable:
  -- called with the line to show first while the thumb is dragged, or when
  -- the track is clicked (the thumb jumps there). Without it the bar only
  -- shows, and the list scrolls by the mouse wheel.
  function Style.ScrollBar(parent, width, length, seek)
    local bar = CreateFrame("Frame", nil, parent)
    local now -- the view last set: { first, offset, size (of the thumb), visible, total, length }
    bar:SetSize(width, length)
    Style.Fill(bar, C.line)
    local thumb = Style.Rect(bar, C.accent, "ARTWORK")
    bar.thumb = thumb
    function bar.SetView(self, first, visible, total, newLength)
      if newLength and newLength ~= length then
        length = newLength
        self:SetSize(width, length)
      end
      local offset, size = Core.ScrollThumb(first, visible, total, length)
      now = offset and { first = first, offset = offset, size = size, visible = visible, total = total, length = length }
      if not offset then self:Hide() return end
      thumb:ClearAllPoints()
      thumb:SetPoint("TOPLEFT", 0, -offset)
      thumb:SetSize(width, size)
      self:Show()
    end
    if seek then
      local hovered, dragging = false, false
      local function paint()
        local color = (hovered or dragging) and C.text or C.accent
        thumb:SetVertexColor(color[1], color[2], color[3], color[4] or 1)
      end
      local function cursor()
        return bar:GetTop() - select(2, GetCursorPosition()) / bar:GetEffectiveScale()
      end
      local function stop(self)
        self:SetScript("OnUpdate", nil)
        dragging = false
        paint()
      end
      bar:EnableMouse(true)
      bar:SetHitRectInsets(-4, -6, 0, 0) -- easier to grab than it is wide
      bar:SetFrameLevel((parent:GetFrameLevel() or 0) + Style.LIFT) -- above the rows it stands beside
      -- The bar reaches out of its list, where the wheel finds nothing else: it
      -- scrolls as its parent does, or by a tenth of what is on screen.
      bar:EnableMouseWheel(true)
      bar:SetScript("OnMouseWheel", function(_, delta)
        local wheel = parent:GetScript("OnMouseWheel")
        if wheel then return wheel(parent, delta) end
        if not now then return end
        local step = math.max(1, math.floor(now.visible / 10 + 0.5))
        seek(math.max(0, math.min(now.first - delta * step, now.total - now.visible)))
      end)
      bar:SetScript("OnEnter", function() hovered = true; paint() end)
      bar:SetScript("OnLeave", function() hovered = false; paint() end)
      bar:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or not now then return end
        local v, at = now, cursor() -- the view as grabbed: it must not change under the drag
        local grab = at >= v.offset and at <= v.offset + v.size and at - v.offset or v.size / 2
        local last
        local function move()
          local line = Core.ScrollLine(cursor() - grab, v.size, v.visible, v.total, v.length)
          if line ~= last then last = line; seek(line) end
        end
        dragging = true
        paint()
        self:SetScript("OnUpdate", function()
          -- Let go where the client did not tell (e.g. Alt-Tab during the drag).
          if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stop(self) end
          move()
        end)
        move()
      end)
      bar:SetScript("OnMouseUp", function(self, button)
        if button == "LeftButton" then stop(self) end
      end)
      bar:SetScript("OnHide", function(self) hovered = false; stop(self) end)
    end
    bar:Hide()
    return bar
  end

  -- Condition controls shared by BetaCarrot and SnackBar.
  local SEGMENTS = { { "ignore", "Ignore", 46 }, { "is", "Is", 26 }, { "isnot", "Is not", 46 } }
  function Style.ConditionSegments(row, xOffset, onChange)
    local seg = CreateFrame("Frame", nil, row)
    seg:SetPoint("TOPLEFT", xOffset, -8)
    seg:SetSize(2, 22)
    Style.Fill(seg, C.line)
    local x = 1
    row.segments = {}
    for _, def in ipairs(SEGMENTS) do
      local state, label, w = def[1], def[2], def[3]
      local b = CreateFrame("Button", nil, seg)
      b:SetSize(w, 20)
      b:SetPoint("TOPLEFT", x, -1)
      b.fill = Style.Fill(b, C.button)
      Style.Highlight(b, 0.12)
      b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
      b.label:SetPoint("CENTER")
      b.label:SetText(label)
      b:SetScript("OnClick", function() onChange(state) end)
      row.segments[state] = b
      x = x + w + 1
    end
    seg:SetWidth(x)
    row.segmentFrame = seg
  end

  function Style.PaintSegments(row, state)
    for s, b in pairs(row.segments) do
      local fill, text = C.button, C.dim
      if s == state then
        fill = (s == "ignore" and C.ignored) or (s == "isnot" and C.negated) or C.accent
        text = s == "is" and C.onAccent or { 1, 1, 1 }
      end
      b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
      b.label:SetTextColor(text[1], text[2], text[3])
    end
  end

  -- Toggle options (Instance Type, Gathering) ---------------------------------------

  function Style.ConditionOption(holder, onClick)
    local b = CreateFrame("Button", nil, holder)
    b:SetHeight(22)
    b.fill = Style.Fill(b, C.button)
    b.setBorder = Style.Border(b, C.line)
    Style.Highlight(b, 0.10)
    b.tick = CreateFrame("Frame", nil, b)
    b.tick:SetSize(12, 12)
    b.tick:SetPoint("LEFT", 6, 0)
    Style.Fill(b.tick, C.panel)
    Style.Border(b.tick, C.track)
    b.mark = Style.Rect(b.tick, C.accent, "OVERLAY")
    b.mark:SetPoint("TOPLEFT", 3, -3)
    b.mark:SetPoint("BOTTOMRIGHT", -3, 3)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint("LEFT", b.tick, "RIGHT", 6, 0)
    b:SetScript("OnClick", onClick)
    return b
  end

  function Style.PaintOption(b, on)
    local fill = on and C.picked or C.button
    b.fill:SetVertexColor(fill[1], fill[2], fill[3], 1)
    local line = on and C.accent or C.line
    b.setBorder(line[1], line[2], line[3], 1)
    b.mark:SetShown(on)
    local text = on and C.text or C.dim
    b.label:SetTextColor(text[1], text[2], text[3])
  end

  -- Page chrome (docs/UI-Overhaul.md: 16 margin, 12 between groups, 8 in a
  -- group, 4 between a text and its explanation) ---------------------------
  Style.PAD, Style.GROUP_GAP, Style.GAP, Style.NOTE_GAP, Style.ROW_H = 16, 12, 8, 4, 32
  -- How many frame levels a scroll bar stands above its parent. The rows beside
  -- one and what is in them reach 4 at most. It must stay far below 20: a
  -- Module's popups lie 20 above their page, and a list can be nested in it.
  Style.LIFT = 5

  -- The primary action: an ice-blue (accent) button with a dark label.
  function Style.PrimaryButton(parent, label, width, height, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, height)
    b.fill = Style.Fill(b, C.accent)
    local hl = Style.Rect(b, { 1, 1, 1, 0.25 }, "HIGHLIGHT")
    hl:SetAllPoints()
    b.label = Style.Text(b, "GameFontHighlight", { 0.063, 0.125, 0.173 })
    b.label:SetShadowOffset(0, 0)
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b:SetScript("OnClick", onClick)
    -- b:SetUsable(false): greyed out and unclickable.
    function b.SetUsable(self, on)
      if self.SetEnabled then self:SetEnabled(on) end
      local c = on and C.accent or C.track
      self.fill:SetVertexColor(c[1], c[2], c[3], 1)
    end
    return b
  end

  -- A section heading in small capitals ("MODULES").
  function Style.Heading(parent, text)
    local fs = Style.Text(parent, "GameFontNormalSmall", C.dim)
    fs:SetText((text or ""):upper())
    return fs
  end

  -- A page's own head: title (GameFontNormalLarge) and one line explaining
  -- it, from the page's top left (16, -16). Returns the frame holding both
  -- (head.title, head.text); its height is what the page below starts after.
  function Style.PageHeader(page, title, text)
    local head = CreateFrame("Frame", nil, page)
    head:SetPoint("TOPLEFT", Style.PAD, -Style.PAD)
    head:SetPoint("TOPRIGHT", -Style.PAD, -Style.PAD)
    head:SetHeight(text and 38 or 20)
    head.title = Style.Text(head, "GameFontNormalLarge", C.text)
    head.title:SetPoint("TOPLEFT")
    head.title:SetText(title or "")
    head.text = Style.Text(head, "GameFontHighlightSmall", C.dim)
    head.text:SetPoint("TOPLEFT", head.title, "BOTTOMLEFT", 0, -Style.NOTE_GAP)
    head.text:SetText(text or "")
    return head
  end

  -- A settings row, ROW_H high, width wide: label left (with an optional
  -- explanation below it), row.value on the right to put the control in
  -- (place controls with SetPoint("RIGHT", row.value)). row:SetHint(text)
  -- changes the explanation; row:SetDisabled(on, why) dims the label and
  -- says what the option needs.
  function Style.Row(parent, width, label, hint)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, Style.ROW_H)
    row.label = Style.Text(row, "GameFontHighlight", C.text)
    row.label:SetJustifyH("LEFT")
    row.hint = Style.Text(row, "GameFontHighlightSmall", C.dim)
    row.hint:SetJustifyH("LEFT")
    row.value = CreateFrame("Frame", nil, row)
    row.value:SetPoint("TOPRIGHT")
    row.value:SetPoint("BOTTOMRIGHT")
    row.value:SetWidth(1)
    local line = Style.Rect(row, C.line, "BORDER")
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT"); line:SetHeight(1)
    function row.SetHint(self, text)
      self.hintText = text
      self.label:ClearAllPoints()
      self.hint:ClearAllPoints()
      if text and text ~= "" then
        self.label:SetPoint("TOPLEFT", 0, -3)
        self.hint:SetPoint("TOPLEFT", self.label, "BOTTOMLEFT", 0, -Style.NOTE_GAP)
        self.hint:SetText(text)
        self.hint:Show()
      else
        self.label:SetPoint("LEFT", 0, 0)
        self.hint:Hide()
      end
    end
    function row.SetDisabled(self, on, why)
      local c = on and C.faint or C.text
      self.label:SetTextColor(c[1], c[2], c[3])
      if on and why then self.hint:SetText(why); self.hint:Show()
      else self:SetHint(self.hintText) end
    end
    row.label:SetText(label or "")
    row:SetHint(hint)
    return row
  end

  -- A sample area for a live preview: a dark wintry panel with a 1px frame
  -- and a faint caption at its top left ("Preview").
  function Style.Preview(parent, width, height, caption)
    local box = CreateFrame("Frame", nil, parent)
    box:SetSize(width, height)
    Style.Fill(box, { 0.094, 0.137, 0.188, 1 })
    local glow = Style.Rect(box, { 0.149, 0.239, 0.318, 0.6 }, "BORDER")
    glow:SetPoint("BOTTOMLEFT", 1, 1); glow:SetPoint("BOTTOMRIGHT", -1, 1)
    glow:SetHeight(math.floor(height / 2))
    Style.Border(box, C.line, "OVERLAY")
    box.caption = Style.Text(box, "GameFontDisableSmall", C.faint)
    box.caption:SetPoint("TOPLEFT", 8, -6)
    box.caption:SetText(caption or "Preview")
    return box
  end

  -- A window of its own: title bar (28 high) with the title and, if
  -- closable, a 28 x 28 close target; dragged by the title bar only.
  -- opts = { name, strata ("HIGH"), closable (true), onClose }. The body
  -- starts below the title bar (win.body).
  function Style.Window(width, height, title, opts)
    opts = opts or {}
    local win = CreateFrame("Frame", opts.name, UIParent)
    win:SetSize(width, height)
    win:SetFrameStrata(opts.strata or "HIGH")
    if win.SetToplevel then win:SetToplevel(true) end
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:EnableMouse(true)
    Style.Fill(win, { C.bg[1], C.bg[2], C.bg[3], 1 })
    Style.Border(win, C.line, "OVERLAY")
    local bar = CreateFrame("Frame", nil, win)
    bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1); bar:SetHeight(28)
    Style.Fill(bar, C.title)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:SetScript("OnDragStart", function() win:StartMoving() end)
    bar:SetScript("OnDragStop", function()
      win:StopMovingOrSizing()
      if win.SetUserPlaced then win:SetUserPlaced(false) end
      if opts.onMoved then opts.onMoved(win) end
    end)
    win.titleText = Style.Text(bar, "GameFontNormal", C.accent)
    win.titleText:SetPoint("LEFT", 10, 0)
    win.titleText:SetText(title or "")
    if opts.closable ~= false then
      win.close = Style.CloseButton(bar, function()
        win:Hide()
        if opts.onClose then opts.onClose(win) end
      end)
      win.close:SetPoint("RIGHT", 0, 0)
    end
    win.bar = bar
    win.body = CreateFrame("Frame", nil, win)
    win.body:SetPoint("TOPLEFT", 1, -29)
    win.body:SetPoint("BOTTOMRIGHT", -1, 1)
    win:Hide()
    return win
  end

  -- A 28 x 28 close target with a small x (accent while hovered).
  function Style.CloseButton(parent, onClick)
    local close = CreateFrame("Button", nil, parent)
    close:SetSize(28, 28)
    local x = Style.Text(close, "GameFontHighlight", C.dim)
    x:SetPoint("CENTER", 0, 1)
    x:SetText("x")
    close.x = x
    close:SetScript("OnEnter", function() x:SetTextColor(C.accent[1], C.accent[2], C.accent[3]) end)
    close:SetScript("OnLeave", function() x:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
    close:SetScript("OnClick", onClick)
    return close
  end

  -- A drop-down list over `owner` (a click anywhere else on owner closes
  -- it). menu:Open(anchor, items, width) shows it below anchor; an item is
  -- { heading = "LOOT" } or { text, accent, active, onClick }. menu:Close().
  function Style.Menu(owner)
    local menu = {}
    local catcher = CreateFrame("Button", nil, owner)
    catcher:SetAllPoints(owner)
    catcher:SetFrameLevel((owner:GetFrameLevel() or 0) + 60)
    catcher:SetScript("OnClick", function() menu:Close() end)
    catcher:Hide()
    local box = CreateFrame("Frame", nil, catcher)
    box:EnableMouse(true)
    Style.Fill(box, C.panel)
    Style.Border(box, C.line, "OVERLAY")
    local entries = {}
    menu.catcher, menu.box, menu.entries = catcher, box, entries

    local function entry(i)
      if entries[i] then return entries[i] end
      local e = CreateFrame("Button", nil, box)
      e.bg = Style.Fill(e, { 0.153, 0.2, 0.271, 1 })
      Style.Highlight(e, 0.1)
      e.mark = Style.Rect(e, C.accent, "ARTWORK")
      e.mark:SetSize(6, 6)
      e.mark:SetPoint("LEFT", 10, 0)
      e.text = Style.Text(e, "GameFontHighlightSmall", C.text)
      e.text:SetPoint("LEFT", 24, 0)
      e.text:SetJustifyH("LEFT")
      entries[i] = e
      return e
    end

    function menu.Open(self, anchor, items, width, alignRight)
      width = width or 180
      local y = 4
      for i, item in ipairs(items) do
        local e = entry(i)
        e:ClearAllPoints()
        e:SetPoint("TOPLEFT", 1, -y)
        e:SetPoint("TOPRIGHT", -1, -y)
        e.item = item
        if item.heading then
          e:SetHeight(20)
          e.text:SetText(item.heading:upper())
          e.text:SetTextColor(C.faint[1], C.faint[2], C.faint[3])
          e.text:ClearAllPoints(); e.text:SetPoint("BOTTOMLEFT", 10, 3)
          e.mark:Hide(); e.bg:Hide()
          e:SetScript("OnClick", nil)
          if e.EnableMouse then e:EnableMouse(false) end
          y = y + 20
        else
          e:SetHeight(24)
          local a = item.accent or C.accent
          e.mark:SetVertexColor(a[1], a[2], a[3], 1)
          e.mark:Show()
          e.bg:SetShown(item.active and true or false)
          e.text:SetText(item.text or "")
          local tc = item.active and C.text or { 0.765, 0.808, 0.855 }
          e.text:SetTextColor(tc[1], tc[2], tc[3])
          e.text:ClearAllPoints(); e.text:SetPoint("LEFT", 24, 0)
          if e.EnableMouse then e:EnableMouse(true) end
          e:SetScript("OnClick", function()
            menu:Close()
            if item.onClick then item.onClick() end
          end)
          y = y + 24
        end
        e:Show()
      end
      for i = #items + 1, #entries do entries[i]:Hide() end
      box:ClearAllPoints()
      box:SetPoint(alignRight and "TOPRIGHT" or "TOPLEFT", anchor,
        alignRight and "BOTTOMRIGHT" or "BOTTOMLEFT", 0, -2)
      box:SetSize(width, y + 4)
      catcher:Show()
      self.shown = true
    end

    function menu.Close(self)
      catcher:Hide()
      self.shown = false
    end

    function menu.IsShown(self) return self.shown and true or false end
    return menu
  end

  -- Money text with the g / s / c letters in coin colours ("1g 20s" ->
  -- "1|cffffd100g|r 20|cffc7c7cfs|r"). Only for plain money text: a coloured
  -- text would lose its colour after the first letter.
  function Style.Coins(text)
    return (text:gsub("(%d)([gsc])%f[%A]", function(digit, letter) return digit .. COIN[letter] .. letter .. "|r" end))
  end

  return Style
end

-- The Core's own Style (ice-blue accent).
Core.Style = Core.NewStyle()
