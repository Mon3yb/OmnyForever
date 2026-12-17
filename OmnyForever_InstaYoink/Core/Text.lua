-- InstaYoink: the words the Module Tab and /yoink debug use (pure).
local _, ns = ...

local Text = {}
ns.Text = Text

local MODIFIERS = { SHIFT = "Shift", CTRL = "Ctrl", ALT = "Alt", NONE = "no key" }

-- The auto-loot modifier (GetModifiedClick("AUTOLOOTTOGGLE"): "SHIFT", ...)
-- by its key's name; the game's default, Shift, when not readable.
function Text.Modifier(key)
  if key == nil then return MODIFIERS.SHIFT end
  return MODIFIERS[key] or tostring(key)
end

-- The status line on when a loot window is Yoinked, by the auto-loot
-- setting (true, false, nil: not readable) and the modifier's name.
function Text.AutoLoot(on, modifier)
  if on == true then
    return "Auto-loot is on: every loot window is Yoinked. Hold " .. modifier .. " while looting to open it as usual."
  elseif on == false then
    return "Auto-loot is off: hold " .. modifier .. " while looting to Yoink, else the loot window opens as usual."
  end
  return "Auto-loot setting not readable: InstaYoink follows " .. modifier .. " as if auto-loot were off."
end

-- "Auctionator: detected" / "DustBuster: not loaded".
function Text.Detected(name, loaded)
  return name .. ": " .. (loaded and "detected" or "not loaded")
end

local REASONS = {
  bop = "BoP", always = "taken (always yoink)", master = "master loot", full = "bags full", locked = "locked (roll)",
}

-- Why a slot was Left Behind (Rules.LeftBehind, Pass "stuck"), "taken" for
-- none; "always": taken only because it is on the Always Yoink list.
function Text.Reason(reason)
  if reason == nil then return "taken" end
  if reason == "stuck" then return "still there after " .. ns.Pass.MAX_TRIES .. " tries" end
  return REASONS[reason] or tostring(reason)
end
