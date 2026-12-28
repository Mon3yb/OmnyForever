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
-- With Own auto-loot on (`own`): InstaYoink loots, the game's setting
-- should be off (on: something turned it on again, it loots everything).
function Text.AutoLoot(on, modifier, own)
  if own == true then
    if on == true then
      return "The game's auto-loot is on again: it loots everything itself, also Never yoink items. Turn it off in "
        .. "the game's options (or Own auto-loot off and on)."
    end
    return "Own auto-loot: the game's auto-loot is off, InstaYoink loots every window by its rules. Holding "
      .. modifier .. " lets the game loot everything instead."
  end
  if on == true then
    return "Auto-loot is on: every loot window is Yoinked. Hold " .. modifier .. " while looting to open it as usual."
  elseif on == false then
    return "Auto-loot is off: hold " .. modifier .. " while looting to Yoink, else the loot window opens as usual."
  end
  return "Auto-loot setting not readable: InstaYoink follows " .. modifier .. " as if auto-loot were off."
end

-- What InstaYoink does right now, for the Hub's status, and whether that is
-- Yoinking at all: by Fast Loot, the auto-loot setting (true, false, nil:
-- not readable, taken as off) and the modifier's name.
function Text.State(fastLoot, autoLoot, modifier, own)
  if not fastLoot then return "Fast Loot is off", false end
  if own == true then return "Yoinking every loot window (own auto-loot)", true end
  if autoLoot == true then return "Yoinking every loot window", true end
  return "Yoinking while " .. modifier .. " is held", true
end

-- The tab's sub-tabs, left to right: their key and label.
Text.VIEWS = {
  { key = "loot", label = "Loot" }, { key = "feed", label = "Feed" }, { key = "look", label = "Feed look" },
  { key = "always", label = "Item lists" }, { key = "mail", label = "Boss mail" },
}

-- The key of the sub-tab `name` names; "loot" (the first) for anything else.
function Text.View(name)
  for _, view in ipairs(Text.VIEWS) do
    if view.key == name then return name end
  end
  return Text.VIEWS[1].key
end

-- "Auctionator: detected" / "DustBuster: not loaded".
function Text.Detected(name, loaded)
  return name .. ": " .. (loaded and "detected" or "not loaded")
end

local REASONS = {
  bop = "BoP", mail = "left for the mail", never = "never yoink", always = "taken (always yoink)", master = "master loot", full = "bags full", locked = "locked (roll)",
}

-- Why a slot was Left Behind (Rules.LeftBehind, Pass "stuck"), "taken" for
-- none; "always": taken only because it is on the Always Yoink list.
function Text.Reason(reason)
  if reason == nil then return "taken" end
  if reason == "stuck" then return "still there after " .. ns.Pass.MAX_TRIES .. " tries" end
  return REASONS[reason] or tostring(reason)
end
