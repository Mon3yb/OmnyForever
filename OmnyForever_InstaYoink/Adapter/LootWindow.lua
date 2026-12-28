-- InstaYoink: hides the game's default loot window while a Yoink runs and
-- shows it again. Only Blizzard's LootFrame is handled (no XLoot, ElvUI).
--
-- How: LootFrame is moved under a hidden frame (its parent changes, nothing
-- else): the game still opens, fills and closes it as always, it just cannot
-- be seen. Show puts it back under its own parent. Hide does nothing when
-- the window is already on screen (moving a visible LootFrame under a hidden
-- frame would run its OnHide, which closes the loot).
local _, ns = ...

local LootWindow = {}
ns.LootWindow = LootWindow

local hider -- the hidden frame LootFrame waits under
local saved -- { parent, strata, level } while hidden by InstaYoink

local function frame()
  local f = _G.LootFrame
  if type(f) == "table" and type(f.SetParent) == "function" then return f end
end

local function try(f, method, ...)
  if type(f[method]) ~= "function" then return false end
  return pcall(f[method], f, ...)
end

-- Whether InstaYoink hides the loot window now.
function LootWindow.Hidden() return saved ~= nil end

-- Hides the loot window for a Yoink; whether it did.
function LootWindow.Hide()
  local f = frame()
  if not f or saved then return false end
  local okVisible, visible = try(f, "IsVisible")
  if okVisible and visible then return false end
  if not hider then
    local ok, made = pcall(CreateFrame, "Frame", nil, UIParent)
    if not ok or not made then return false end
    hider = made
    hider:Hide()
  end
  local okParent, parent = try(f, "GetParent")
  local _, strata = try(f, "GetFrameStrata")
  local _, level = try(f, "GetFrameLevel")
  if not try(f, "SetParent", hider) then return false end
  saved = { parent = okParent and parent or UIParent, strata = strata, level = level }
  return true
end

-- Puts the loot window back where it belongs (shown if the game has it
-- open). Safe to call any time, also when nothing is hidden.
function LootWindow.Show()
  local f = frame()
  local was = saved
  saved = nil
  if not f or not was then return end
  if not try(f, "SetParent", was.parent or UIParent) then try(f, "SetParent", UIParent) end
  if type(was.strata) == "string" then try(f, "SetFrameStrata", was.strata) end
  if type(was.level) == "number" then try(f, "SetFrameLevel", was.level) end
end

-- The loot is closed, but the loot window is still on screen: hides it;
-- whether it had to.
function LootWindow.Dismiss()
  local f = frame()
  if not f or saved then return false end
  local ok, visible = try(f, "IsVisible")
  if not ok or not visible then return false end
  if not (type(HideUIPanel) == "function" and pcall(HideUIPanel, f)) then try(f, "Hide") end
  return true
end
