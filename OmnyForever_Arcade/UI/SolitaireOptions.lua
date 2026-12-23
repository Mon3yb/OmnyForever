-- Arcade: the Solitaire options, for the drawer of the Solitaire window and the tab's
-- Settings: SolitaireOptions.Build(parent, width) makes a frame of a known height, as often
-- as needed; it lays itself out anew in SetWidth. A change shows in all of them at once.
local _, ns = ...

local Style, Book = ns.Style, ns.Book
local C = Style.COLOR

local Options = { HEIGHT = 128 }
ns.SolitaireOptions = Options

local FACES = { { "classic", "Classic" }, { "four", "Four colours" }, { "darkmoon", "Darkmoon" } }
local SWITCHES = {
  { "solvable", "Only solvable deals (Klondike)" },
  { "safe", "Move safe cards home automatically" },
  { "clock", "Show moves and time" },
}
local built = {}

function Options.Refresh()
  for _, f in ipairs(built) do f:Refresh() end
end

local function set(key, value)
  Book.SetOption(key, value)
  Options.Refresh()
  ns.SolitaireWindow.OptionsChanged()
end

function Options.Build(parent, width)
  local f = CreateFrame("Frame", nil, parent)
  local heading = Style.Heading(f, "Card faces")
  heading:SetPoint("TOPLEFT", 0, 0)
  local faces, switches = {}, {}
  for i, def in ipairs(FACES) do
    local b = CreateFrame("Button", nil, f)
    b.fill = Style.Fill(b, C.button)
    b.border = Style.Border(b, C.line)
    Style.Highlight(b)
    b.label = Style.Text(b, "GameFontHighlightSmall", C.dim)
    b.label:SetPoint("CENTER")
    b.label:SetText(def[2])
    b:SetScript("OnClick", function() set("faces", def[1]) end)
    faces[i] = b
  end
  for i, def in ipairs(SWITCHES) do
    local sw = Style.Switch(f, def[2], function(on) set(def[1], on) end)
    sw:SetPoint("TOPLEFT", 0, -56 - (i - 1) * 24)
    switches[def[1]] = sw
  end

  local function layout(w)
    local each = math.floor((w - 4 * (#FACES - 1)) / #FACES)
    for i, b in ipairs(faces) do
      b:SetSize(each, 24)
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT", (i - 1) * (each + 4), -18)
    end
  end
  function f.SetWidth(self, w)
    self:SetSize(w, Options.HEIGHT)
    layout(w)
  end
  function f.Refresh()
    for i, b in ipairs(faces) do
      local on = Book.Option("faces") == FACES[i][1]
      local edge, text = on and C.accent or C.line, on and C.text or C.dim
      b.border(edge[1], edge[2], edge[3], 1)
      b.fill:SetVertexColor(on and 0.21 or C.button[1], on and 0.16 or C.button[2], on and 0.32 or C.button[3], 1)
      b.label:SetTextColor(text[1], text[2], text[3])
    end
    for key, sw in pairs(switches) do sw:SetOn(Book.Option(key)) end
  end
  f:SetWidth(width)
  f:SetScript("OnShow", f.Refresh)
  f:Refresh()
  built[#built + 1] = f
  return f
end
