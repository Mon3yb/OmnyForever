local H = require("harness")

print("Scroll bar")

local function thumb(...) local Core = H.loadCore(); return Core.ScrollThumb(...) end

H.test("everything fits: no thumb (the bar hides)", function()
  H.eq(thumb(0, 7, 7, 400), nil)
  H.eq(thumb(0, 7, 3, 400), nil)
end)

H.test("the thumb's length is the part shown, at the top first and at the bottom last", function()
  H.eq({ thumb(0, 7, 10, 400) }, { 0, 280 })
  H.eq({ thumb(3, 7, 10, 400) }, { 120, 280 })
end)

H.test("a long list keeps a thumb big enough to see", function()
  H.eq({ thumb(0, 2, 200, 60, 12) }, { 0, 12 })
  H.eq({ thumb(198, 2, 200, 60, 12) }, { 48, 12 })
end)

H.test("an offset past the end is drawn at the end", function()
  H.eq({ thumb(9, 7, 10, 400) }, { 120, 280 })
end)

H.test("dragging the thumb is the reverse: its place says the first line, kept inside the list", function()
  local Core = H.loadCore()
  for first = 0, 13 do
    local offset, size = Core.ScrollThumb(first, 7, 20, 400)
    H.eq(Core.ScrollLine(offset, size, 7, 20, 400), first)
  end
  H.eq(Core.ScrollLine(-50, 280, 7, 10, 400), 0)
  H.eq(Core.ScrollLine(999, 280, 7, 10, 400), 3)
  H.eq(Core.ScrollLine(5, 12, 2, 200, 12), 0) -- a bar with no room to drag
end)

-- Frames that keep their level as the client does: a child starts one above its parent and moves with it.
local function leveled(fn)
  local saved = _G.CreateFrame
  _G.CreateFrame = function(_, _, parent)
    local f = { level = parent and parent.level + 1 or 1, kids = {} }
    function f:GetFrameLevel() return self.level end
    function f:SetFrameLevel(to)
      local by = to - self.level
      self.level = to
      for _, kid in ipairs(self.kids) do kid:SetFrameLevel(kid.level + by) end
    end
    if parent then parent.kids[#parent.kids + 1] = f end
    return setmetatable(f, { __index = function(_, key)
      if key == "CreateTexture" then return function() return setmetatable({}, { __index = function() return function() end end }) end end
      return function() end
    end })
  end
  local ok, err = pcall(fn)
  _G.CreateFrame = saved
  if not ok then error(err, 0) end
end

local POPUP = 20 -- a Module's popup above its page

H.test("a draggable bar stays below a popup of its page, however deep its list is nested", function()
  local Style = H.loadCore().NewStyle()
  leveled(function()
    local page = CreateFrame("Frame")
    local popup = CreateFrame("Frame", nil, page)
    popup:SetFrameLevel(page:GetFrameLevel() + POPUP)
    local parent = page
    for depth = 0, 10 do
      local bar = Style.ScrollBar(parent, 3, 100, function() end)
      assert(bar:GetFrameLevel() < popup:GetFrameLevel(), "above the popup at depth " .. depth)
      parent = CreateFrame("Frame", nil, parent)
    end
  end)
end)

H.test("a draggable bar stands above a row, its box, and a button and its icon in there", function()
  local Style = H.loadCore().NewStyle()
  leveled(function()
    local list = CreateFrame("Frame")
    local bar = Style.ScrollBar(list, 3, 100, function() end)
    local inner = list
    for _ = 1, 4 do inner = CreateFrame("Frame", nil, inner) end
    assert(bar:GetFrameLevel() > inner:GetFrameLevel(), "below what is in a row")
  end)
end)
