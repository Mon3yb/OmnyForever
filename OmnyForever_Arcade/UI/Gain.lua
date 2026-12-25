-- Arcade: what a result card says besides its words: the faces of who played, and what the result has brought.
--   local f = Gain.Faces(card)     f:Pair(left, right) a name on each side of the title; f:Row(names) in a row by
--                                  place, y below the card's top edge; f:Hide()
--   local g = Gain.New(card)       g:Set(gain, width) (App.GainOf; nil: nothing) returns how high it is; the caller places
--                                  g.frame. One dim line "+30 XP"; with a new level the bar, too, and a gold icon
--                                  only when it was earned just now.
local _, ns = ...

local Style, Avatar = ns.Style, ns.Avatar
local C = Style.COLOR
local floor = math.floor

local Gain = { FACE = 44, SMALL = 32 }
ns.Gain = Gain

-- Faces ------------------------------------------------------------------------------------------------

function Gain.Faces(card)
  local f = { list = {} }
  local function face(i, size, name)
    f.list[i] = f.list[i] or Avatar.New(card, size)
    f.list[i]:SetIconSize(size)
    f.list[i]:SetPlayer(name)
    f.list[i]:ClearAllPoints()
    f.list[i]:Show()
    return f.list[i]
  end
  function f:Hide(from) for i = from or 1, #self.list do self.list[i]:Hide() end end
  function f:Pair(left, right)
    face(1, Gain.FACE, left):SetPoint("TOPLEFT", 16, -16)
    face(2, Gain.FACE, right):SetPoint("TOPRIGHT", -16, -16)
    self:Hide(3)
  end
  function f:Row(names, y)
    local gap = 12
    local x = -(#names * (Gain.SMALL + gap) - gap) / 2
    for i, name in ipairs(names) do
      face(i, Gain.SMALL, name):SetPoint("TOPLEFT", card, "TOP", floor(x + (i - 1) * (Gain.SMALL + gap)), -y)
    end
    self:Hide(#names + 1)
  end
  return f
end

-- What it has brought ---------------------------------------------------------------------------------------

local BAR_H, FEAT_H = 5, 40

function Gain.New(parent)
  local frame = CreateFrame("Frame", nil, parent)
  local g = { frame = frame, feats = {} }
  g.line = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  g.line:SetPoint("TOP")
  g.level = Style.Text(frame, "GameFontHighlight", C.accent)
  g.level:SetPoint("TOPLEFT")
  g.xp = Style.Text(frame, "GameFontHighlightSmall", C.text)
  g.xp:SetPoint("TOPRIGHT", 0, -1)
  g.track = Style.Rect(frame, C.track, "BORDER")
  g.track:SetPoint("TOPLEFT", 0, -18)
  g.track:SetPoint("TOPRIGHT", 0, -18)
  g.track:SetHeight(BAR_H)
  g.fill = Style.Rect(frame, C.accent, "ARTWORK")
  g.fill:SetPoint("TOPLEFT", 0, -18)
  g.fill:SetHeight(BAR_H)
  g.hint = Style.Text(frame, "GameFontHighlightSmall", C.dim)
  g.hint:SetPoint("TOPLEFT", 0, -28)
  g.hint:SetJustifyH("LEFT")
  frame:Hide()

  local function newFeat(i)
    local box = CreateFrame("Frame", nil, frame)
    box:SetHeight(FEAT_H - 4)
    Style.Fill(box, C.panel)
    box.icon = Avatar.New(box, 28)
    box.icon:SetPoint("LEFT", 4, 0)
    box.name = Style.Text(box, "GameFontHighlight", C.amber)
    box.name:SetPoint("TOPLEFT", 40, -4)
    box.text = Style.Text(box, "GameFontHighlightSmall", C.dim)
    box.text:SetPoint("TOPLEFT", 40, -20)
    box.text:SetText("New: a gold icon and a title")
    g.feats[i] = box
    return box
  end

  function g:Set(gain, width)
    frame:SetShown(gain ~= nil)
    if not gain then return 0 end
    frame:SetWidth(width)
    local up = gain.up == true
    self.line:SetShown(not up)
    for _, part in ipairs({ self.level, self.xp, self.track, self.fill, self.hint }) do part:SetShown(up) end
    local xp = gain.early and "No XP: given up too early" or "+" .. gain.xp .. " XP"
    self.line:SetText(xp)
    local y = 14
    if up then
      self.level:SetText("Level " .. gain.level)
      self.xp:SetText(xp)
      self.fill:SetWidth(math.max(1, floor(width * gain.have / gain.need)))
      self.hint:SetText(gain.frame and "Opens the " .. gain.frame .. " frame." or gain.need - gain.have .. " XP to level " .. gain.level + 1 .. ".")
      y = 40
    end
    for i, feat in ipairs(gain.feats) do
      local box = self.feats[i] or newFeat(i)
      box:ClearAllPoints()
      box:SetPoint("TOPLEFT", 0, -y - 6)
      box:SetWidth(width)
      box.icon:Set({ icon = "f_" .. feat.key })
      box.name:SetText(feat.name)
      box:Show()
      y = y + FEAT_H
    end
    for i = #gain.feats + 1, #self.feats do self.feats[i]:Hide() end
    frame:SetHeight(y)
    return y
  end
  return g
end
