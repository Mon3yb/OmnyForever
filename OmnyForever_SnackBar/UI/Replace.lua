-- SnackBar: the Replace popup. A click on a weapon Snack (stone, oil,
-- poison ...) when every weapon it fits already has a temporary enchant
-- opens it: one row per weapon with the enchant on it and its time left, a
-- Replace button for each (the button itself applies the Snack to that
-- weapon: a secure click, as the game wants), and Cancel.
--
-- The popup holds secure buttons: it can't be shown or hidden in combat. It
-- closes when combat starts; in combat a click that would ask says so in
-- chat instead (Main.lua).
local _, ns = ...

local Style = ns.Style
local C = Style.COLOR

local Replace = {}
ns.Replace = Replace

local W, ROW_H, TITLE_H = 320, 26, 24
local frame, icon, itemText
local rows = {}
local shownItem -- the itemID the popup asks about

local function setColor(fs, color) fs:SetTextColor(color[1], color[2], color[3]) end

-- Position: kept in SnackBarDB.replacePosition (UIParent units), else above
-- the middle of the screen.
local DEFAULT = { point = "CENTER", relPoint = "CENTER", x = 0, y = 120 }
local FULL_H = TITLE_H + 30 + 2 * ROW_H + 34 -- with both weapon rows

local function position()
  return ns.App.store and ns.App.store:ReplacePosition() or DEFAULT
end

local function place()
  local p = position()
  frame:ClearAllPoints()
  frame:SetPoint(p.point, UIParent, p.relPoint, p.x, p.y)
end

local function savePosition()
  local point, _, relPoint, x, y = frame:GetPoint(1)
  if point and ns.App.store then ns.App.store:SetReplacePosition(point, relPoint, x, y) end
end

-- The text of one weapon row: "Main hand: Sharpened +8, 23 min left".
local function rowText(slot)
  local name = ns.Weapons.SLOT_NAMES[slot] or ("slot " .. slot)
  local state = shownItem and ns.App.Weapon(shownItem)
  local e = state and state.enchants[slot]
  if not e then return name .. ": no enchant" end
  local enchant = ns.Weapons.EnchantName(e.id, ns.Game.WeaponEnchantText(slot, ns.Weapons.IsOurName))
  local left = e.remaining and (ns.Format.LongTime(e.remaining) .. " left") or "time unknown"
  return name .. ": " .. enchant .. ", " .. left
end

local function refresh()
  for _, row in ipairs(rows) do
    if row:IsShown() and row.slot then row.text:SetText(rowText(row.slot)) end
  end
end

local function newRow(i)
  local row = CreateFrame("Frame", nil, frame)
  row:SetSize(W - 16, ROW_H - 4)
  row:SetPoint("TOPLEFT", 8, -(TITLE_H + 30 + (i - 1) * ROW_H))
  row.text = Style.Text(row, "GameFontHighlightSmall", C.text)
  row.text:SetPoint("LEFT", 2, 0)
  row.text:SetWidth(W - 16 - 84)
  row.text:SetJustifyH("LEFT")
  -- The secure button that applies the Snack to this row's weapon.
  local ok, b = pcall(CreateFrame, "Button", "OmnyForeverSnackBarReplace" .. i, row, "SecureActionButtonTemplate")
  if not ok or not b then b = CreateFrame("Button", "OmnyForeverSnackBarReplace" .. i, row) end
  b:RegisterForClicks("AnyUp", "AnyDown")
  b:SetSize(76, 20)
  b:SetPoint("RIGHT", 0, 0)
  Style.Fill(b, C.button)
  Style.Border(b, C.accent)
  Style.Highlight(b)
  b.label = Style.Text(b, "GameFontHighlightSmall", C.text)
  b.label:SetPoint("CENTER")
  b.label:SetText("Replace")
  -- Before the secure use: the game asks its own question during it. Both
  -- only on the phase the use runs on (Game.IsActionPhase): closing the popup
  -- on the press would hide the button before a use on the release.
  b:SetScript("PreClick", function(self, _, down)
    ns.Bar.PickSlot(self, shownItem)
    if not ns.Game.IsActionPhase(down) then return end
    if frame:IsShown() then ns.App.ReplaceConfirmed(shownItem, row.slot) end
  end)
  b:SetScript("PostClick", function(self, _, down)
    ns.Bar.UnpickSlot(self, shownItem)
    if not ns.Game.IsActionPhase(down) then return end
    if frame:IsShown() and not ns.Game.InCombat() then frame:Hide() end
  end)
  row.button = b
  rows[i] = row
  return row
end

function Replace.Create()
  if frame then return end
  frame = CreateFrame("Frame", "OmnyForeverSnackBarReplacePopup", UIParent)
  frame:SetFrameStrata("DIALOG")
  frame:SetSize(W, FULL_H)
  place()
  frame:SetMovable(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  Style.Fill(frame, C.bg)
  Style.Border(frame, C.line)
  local title = Style.Rect(frame, C.title, "BORDER")
  title:SetPoint("TOPLEFT", 1, -1)
  title:SetPoint("TOPRIGHT", -1, -1)
  title:SetHeight(TITLE_H - 1)
  local heading = Style.Text(frame, "GameFontNormal", C.accent)
  heading:SetPoint("TOPLEFT", 10, -6)
  heading:SetText("Replace a weapon enchant?")
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) if not ns.Game.InCombat() then self:StartMoving() end end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    self:SetUserPlaced(false) -- SnackBarDB keeps the position
    savePosition()
  end)
  icon = Style.Icon(frame, 20)
  icon:SetPoint("TOPLEFT", 10, -(TITLE_H + 6))
  itemText = Style.Text(frame, "GameFontHighlight", C.text)
  itemText:SetPoint("LEFT", icon, "RIGHT", 8, 0)
  itemText:SetWidth(W - 50)
  itemText:SetJustifyH("LEFT")
  for i = 1, 2 do newRow(i) end
  local cancel = Style.Button(frame, "Cancel", 76, 20, function() Replace.Hide() end)
  cancel:SetPoint("BOTTOMRIGHT", -8, 8)
  local note = Style.Text(frame, "GameFontDisableSmall", C.faint)
  note:SetPoint("BOTTOMLEFT", 10, 12)
  note:SetText("The time left is lost.")
  local waited = 0
  frame:SetScript("OnUpdate", function(_, elapsed)
    waited = waited + elapsed
    if waited < 0.5 then return end
    waited = 0
    refresh()
  end)
  frame:Hide()
end

-- Opens the popup for weapon Snack itemID: one row per weapon it fits.
-- False (nothing shown) in combat or when no weapon fits.
function Replace.Open(itemID)
  if not frame or ns.Game.InCombat() then return false end
  local state = ns.App.Weapon(itemID)
  if not state or #state.eligible == 0 then return false end
  shownItem = itemID
  local item = ns.App.Item(itemID)
  icon.icon:SetTexture(item.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  itemText:SetText((item.name or ("item " .. itemID)) .. " on:")
  for i, row in ipairs(rows) do
    local slot = state.eligible[i]
    row.slot = slot
    if slot then
      row.button:SetAttribute("type", "item")
      row.button:SetAttribute("item", "item:" .. itemID)
      row.button:SetAttribute("target-slot", slot)
      row:Show()
    else
      row.button:SetAttribute("type", nil)
      row.button:SetAttribute("item", nil)
      row.button:SetAttribute("target-slot", nil)
      row:Hide()
    end
  end
  frame:SetHeight(TITLE_H + 30 + #state.eligible * ROW_H + 34)
  place()
  refresh()
  frame:Show()
  return true
end

-- Closes it (not in combat: PLAYER_REGEN_DISABLED closes it just before).
function Replace.Hide()
  if frame and frame:IsShown() and not ns.Game.InCombat() then frame:Hide() end
end

function Replace.IsShown() return frame ~= nil and frame:IsShown() end

-- The rows' texts (for /snack debug and the tests).
function Replace.Lines()
  local lines = {}
  for _, row in ipairs(rows) do
    if row:IsShown() and row.slot then lines[#lines + 1] = rowText(row.slot) end
  end
  return lines
end

-- Edit layout (OmnyForever.RegisterAnchor) ---------------------------------------------
-- The popup's place in the Core's layout editor, apart from the Bar. Its
-- size is the popup with both weapon rows; the editor draws its stand-in,
-- the popup itself does not open (no weapon, no secure button is touched).
-- It holds secure buttons: in combat (it is closed then) a new place is
-- only saved and taken when it opens next.
Replace.ANCHOR = "SnackBar.Replace"

function Replace.AnchorSize() return W, FULL_H end

function Replace.AnchorRead() return ns.App.store and ns.App.store:ReplacePosition() or nil end

function Replace.AnchorDefault()
  return { point = DEFAULT.point, relPoint = DEFAULT.relPoint, x = DEFAULT.x, y = DEFAULT.y }
end

-- Saves position p (UIParent units; nil: the default place) and moves the popup there.
function Replace.AnchorSave(p)
  if ns.App.store then
    if p then ns.App.store:SetReplacePosition(p.point, p.relPoint or p.point, p.x or 0, p.y or 0)
    else ns.App.store:SetReplacePosition(nil) end
  end
  if frame and not ns.Game.InCombat() then place() end
end

if OmnyForever and OmnyForever.RegisterAnchor then
  OmnyForever.RegisterAnchor(Replace.ANCHOR, {
    module = "SnackBar",
    label = "Replace popup",
    accent = { C.accent[1], C.accent[2], C.accent[3] },
    size = Replace.AnchorSize,
    read = Replace.AnchorRead,
    default = Replace.AnchorDefault,
    save = Replace.AnchorSave,
  })
end
