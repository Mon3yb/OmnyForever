-- LootWatch: LootWatchDB (per account). The same name and fields as the
-- stand-alone LootWatch 0.1.x: { enabled, point, relPoint, x, y } (the Popup's
-- place). Junk is replaced by the default. Pure.
local _, ns = ...

local Settings = {}
ns.Settings = Settings

Settings.DEFAULTS = { enabled = true, point = "TOP", relPoint = "TOP", x = 0, y = -160 }

local POINTS = {
  TOP = true, BOTTOM = true, LEFT = true, RIGHT = true, CENTER = true,
  TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true,
}

-- The settings table, `db` with its junk fields set to the default.
function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  local D = Settings.DEFAULTS
  if type(db.enabled) ~= "boolean" then db.enabled = D.enabled end
  if not POINTS[db.point] or not POINTS[db.relPoint] or type(db.x) ~= "number" or type(db.y) ~= "number" then
    db.point, db.relPoint, db.x, db.y = D.point, D.relPoint, D.x, D.y
  end
  return db
end

-- Back to the default place (Reset position); `enabled` stays.
function Settings.ResetPlace(db)
  local D = Settings.DEFAULTS
  db.point, db.relPoint, db.x, db.y = D.point, D.relPoint, D.x, D.y
end
