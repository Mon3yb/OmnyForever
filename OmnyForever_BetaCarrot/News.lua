-- BetaCarrot's news for the What's New window, newest first (the format is in
-- the Core's Logic/News.lua). Every new version gets an entry: tests/news.lua.
if not OmnyForever.RegisterNews then return end -- a Core from before What's New

OmnyForever.RegisterNews("BetaCarrot", "INV_Misc_Food_54", {
  { "3.2.1",
    { "Your gear is safe", "YardSale never sells an item that a Situation or your Baseline uses, and tells you which one." },
  },
  { "3.2.0",
    { "Gear by talents", "New Condition Talents: a Situation for your Primary or your Secondary talents, so "
      .. "switching them switches your gear." },
    { "Group and Resting", "Two more Conditions: Solo, Party or Raid, and whether you are in an inn or a city." },
    { "One editor", "BetaCarrot and SnackBar now share the same Conditions and the same editor. Point at a name to read "
      .. "what it means." },
  },
}, {})
