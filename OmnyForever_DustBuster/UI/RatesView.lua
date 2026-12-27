-- DustBuster: the sub-tab Own Rates. A table: a line per Bucket the player
-- has disenchanted, a column per kind of Material (dust, essence, shard, and
-- crystal when some Bucket has one), each Material with its icon, its full
-- name, its share of the Disenchants and how many came each time.
local _, ns = ...

local Style, Table = ns.Style, ns.Table
local C = Style.COLOR

local View = {}
ns.RatesView = View

local PAD, TOP = 16, 48
local LINE_H, NAME_W = 54, 180
local PROGRESS_W = 130

local frame, list, empty, intro, headLine
local heads = {}
local size = { w = 0, h = 0 }
local kinds = {} -- the columns shown now

local function text(parent, template, color)
  local t = Style.Text(parent, template, color)
  t:SetWordWrap(false)
  t:SetJustifyH("LEFT")
  return t
end

local function name(id)
  return Table.MaterialName(id) or ("item " .. tostring(id))
end

local function percent(chance)
  return math.floor(chance * 100 + 0.5) .. "%"
end

local function columnW(w) return math.floor((w - NAME_W) / math.max(1, #kinds)) end

local function buildRow(parent)
  local r = CreateFrame("Frame", nil, parent)
  r.name = text(r, "GameFontHighlight")
  r.name:SetPoint("TOPLEFT", 4, -7)
  r.state = text(r, "GameFontDisableSmall", C.dim)
  r.state:SetPoint("TOPLEFT", 4, -23)
  r.track = Style.Rect(r, C.track, "ARTWORK")
  r.track:SetPoint("TOPLEFT", 4, -39)
  r.track:SetSize(PROGRESS_W, 4)
  r.progress = Style.Rect(r, C.accent, "OVERLAY")
  r.progress:SetPoint("TOPLEFT", 4, -39)
  r.line = Style.Rect(r, C.line)
  r.line:SetPoint("BOTTOMLEFT")
  r.line:SetPoint("BOTTOMRIGHT")
  r.line:SetHeight(1)
  r.cells = {}
  return r
end

local function cell(r, i)
  if r.cells[i] then return r.cells[i] end
  local f = CreateFrame("Frame", nil, r)
  f:SetHeight(LINE_H - 1)
  f.icon = Style.Icon(f, 30)
  f.icon:SetPoint("TOPLEFT", 0, -9)
  f.chance = text(f, "GameFontHighlight")
  f.chance:SetPoint("TOPLEFT", 37, -7)
  f.avg = text(f, "GameFontDisableSmall", C.dim)
  f.avg:SetPoint("LEFT", f.chance, "RIGHT", 6, 0)
  f.name = text(f, "GameFontHighlightSmall")
  f.name:SetPoint("TOPLEFT", 37, -23)
  f.other = text(f, "GameFontDisableSmall", C.dim)
  f.other:SetPoint("TOPLEFT", 37, -37)
  r.cells[i] = f
  return f
end

local function fillRow(r, item, w)
  local b, settings = item.b, ns.App.Settings()
  local ready = b.n >= settings.sampleSize
  r.name:SetText(Table.BucketName(b.key))
  local surprising = {}
  for _, id in ipairs(b.surprising) do surprising[id] = true end
  if #b.surprising > 0 then
    r.state:SetText("|cffff8040table may be wrong|r, " .. b.n .. " seen")
  elseif ready then
    r.state:SetText((settings.useOwn and "|cffbf73ffused|r, " or "ready, ") .. b.n .. " seen")
  else
    r.state:SetText(b.n .. " of " .. settings.sampleSize .. " needed")
  end
  r.progress:SetSize(math.max(1, PROGRESS_W * math.min(1, b.n / settings.sampleSize)), 4)
  local cells, cw = ns.Rates.Cells(b), columnW(w)
  for i, kind in ipairs(kinds) do
    local f, materials = cell(r, i), cells[kind] or {}
    local m = materials[1]
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", NAME_W + (i - 1) * cw, 0)
    f:SetWidth(cw)
    f.icon:SetShown(m ~= nil)
    f.chance:SetText(m and percent(m.chance) or "")
    f.avg:SetText(m and (m.avg and ((m.avg == math.floor(m.avg) and "%d" or "%.1f"):format(m.avg) .. " each time") or "not seen yet") or "")
    f.name:SetWidth(cw - 41)
    f.other:SetWidth(cw - 41)
    f.name:SetText(m and name(m.id) or "|cff6d7684never|r")
    f:SetAlpha(m and m.chance == 0 and 0.45 or 1)
    if m then f.icon.icon:SetTexture(ns.Game.Icon(m.id) or "Interface\\Icons\\INV_Misc_QuestionMark") end
    local others = {}
    for j = 2, #materials do
      local o = materials[j]
      others[#others + 1] = (surprising[o.id] and "|cffff8040" or "|cff8a94a1") .. percent(o.chance) .. " " .. name(o.id) .. "|r"
    end
    f.other:SetText(table.concat(others, ", "))
    f:Show()
  end
  for i = #kinds + 1, #r.cells do r.cells[i]:Hide() end
end

function View.Refresh()
  if not frame or not frame:IsShown() then return end
  local buckets, items, has = ns.Rates.Buckets(ns.App.RateIndex()), {}, {}
  for i, b in ipairs(buckets) do
    items[i] = { kind = "row", b = b }
    for kind in pairs(ns.Rates.Cells(b)) do has[kind] = true end
  end
  kinds = {}
  for _, kind in ipairs(Table.KINDS) do
    if kind ~= "Crystal" or has[kind] then kinds[#kinds + 1] = kind end
  end
  local w = size.w - 2 * PAD
  local cw = columnW(w - ns.List.BAR_ROOM)
  for i, h in ipairs(heads) do
    h:SetShown(#buckets > 0 and (i == 1 or kinds[i - 1] ~= nil))
    h:SetText(i == 1 and "Kind of item" or kinds[i - 1] or "")
    h:SetPoint("TOPLEFT", PAD + (i == 1 and 4 or NAME_W + (i - 2) * cw), -TOP - 26)
  end
  local settings = ns.App.Settings()
  intro:SetText("What your own Disenchants gave. From " .. settings.sampleSize .. " of a kind on, "
    .. (settings.useOwn and "it replaces the Default Table in the Verdict." or "it can replace the Default Table (Settings)."))
  intro:SetWidth(w)
  headLine:SetShown(#buckets > 0)
  headLine:SetSize(w - ns.List.BAR_ROOM, 1)
  empty:SetShown(#buckets == 0)
  list:Place(PAD, TOP + 45, w, size.h - TOP - 45 - 10)
  list:Set(items)
end

function View.Resize(w, h)
  size.w, size.h = w, h
  View.Refresh()
end

function View.Build(parent)
  frame = parent
  intro = text(frame, "GameFontHighlightSmall", C.dim)
  intro:SetPoint("TOPLEFT", PAD, -TOP - 2)
  for i = 1, #Table.KINDS + 1 do heads[i] = text(frame, "GameFontDisableSmall", C.dim) end
  headLine = Style.Rect(frame, C.line)
  headLine:SetPoint("TOPLEFT", PAD, -TOP - 44)
  list = ns.List.New(frame, LINE_H, { row = { build = buildRow, fill = fillRow } })
  empty = Style.Text(frame, "GameFontDisable", C.dim)
  empty:SetPoint("TOP", 0, -TOP - 70)
  empty:SetText("No Disenchants yet: Own Rates come from your own Disenchants.")
end
