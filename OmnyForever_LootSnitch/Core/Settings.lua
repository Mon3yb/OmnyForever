-- LootSnitch: LootSnitchDB (per account). { enabled, point, relPoint, x, y }
-- (on/off and the Popup's place), what shows (joinPopup, sound, chat) and
-- `react`, the Reaction to each kind of change (Rules.Reaction). Junk and
-- missing fields get the default; a saved value is kept on updates. A new
-- account starts off (0.2.3). Pure.
local _, ns = ...

local Rules = ns.Rules

local Settings = {}
ns.Settings = Settings

Settings.DEFAULTS = {
  enabled = false, point = "TOP", relPoint = "TOP", x = 0, y = -160,
  joinPopup = true, sound = true, chat = true,
  react = {
    method = {
      masterlooter = "alarm", needbeforegreed = "alarm", freeforall = "alarm",
      roundrobin = "alarm", personal = "popup", group = "popup",
    },
    looter = "popup", thresholdUp = "alarm", thresholdDown = "popup",
  },
}

local POINTS = {
  TOP = true, BOTTOM = true, LEFT = true, RIGHT = true, CENTER = true,
  TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true,
}

local VALID = {}
for _, r in ipairs(Rules.REACTIONS) do VALID[r] = true end

local function reaction(value, default)
  if VALID[value] then return value end
  return default
end

-- The settings table, `db` with its junk or missing fields set to the default.
function Settings.Open(db)
  if type(db) ~= "table" then db = {} end
  local D = Settings.DEFAULTS
  for _, key in ipairs({ "enabled", "joinPopup", "sound", "chat" }) do
    if type(db[key]) ~= "boolean" then db[key] = D[key] end
  end
  if not POINTS[db.point] or not POINTS[db.relPoint] or type(db.x) ~= "number" or type(db.y) ~= "number" then
    db.point, db.relPoint, db.x, db.y = D.point, D.relPoint, D.x, D.y
  end
  if type(db.react) ~= "table" then db.react = {} end
  local r, DR = db.react, D.react
  if type(r.method) ~= "table" then r.method = {} end
  for _, key in ipairs(Rules.METHODS) do r.method[key] = reaction(r.method[key], DR.method[key]) end
  for _, key in ipairs({ "looter", "thresholdUp", "thresholdDown" }) do r[key] = reaction(r[key], DR[key]) end
  return db
end

-- Back to the default place (Reset position); everything else stays.
function Settings.ResetPlace(db)
  local D = Settings.DEFAULTS
  db.point, db.relPoint, db.x, db.y = D.point, D.relPoint, D.x, D.y
end
