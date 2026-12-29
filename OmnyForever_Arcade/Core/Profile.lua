-- Arcade: how a player shows himself: { look, icon, title, frame, hideLevel }, all of it out of the lists here, for
-- others get only their keys and never see a text or a path somebody else has written. What others say, what
-- is known of whom, who still has to hear of mine, and what a result has brought. Pure: the client is injected.
--
-- Everybody has a murloc (Murloc.lua), the one of their name until they dress it. It is their icon wherever they stand, unless
-- they have chosen another one of the list; at the table of Crazy Murlocs it is always the murloc.
--
-- Kept in db.profile = { look (its text), icon, title, frame, hideLevel, feats = { [key] = true } (once
-- earned, always earned) }
-- and db.faces = { [name in small letters] = { name, level (nil: hidden), pro, at } }, the FACES heard last.
-- The text of a profile, as it stands in STA (Others.lua): "icon.title.frame", with ".h" when the level is hidden.
-- The icon is "m-" and the text of the look; or the key of another icon, with "-" and the look behind it when it was dressed. A client
-- from before 0.14 does not know such a key and shows the class.
-- The message PRO|level|icon|title|frame has the same, so a popup need not wait for the scores ("-": none, hidden).
local _, ns = ...

local Level, Murloc, Protocol = ns.Level, ns.Murloc, ns.Protocol
local max, min = math.max, math.min

local Profile = {}
Profile.__index = Profile
ns.Profile = Profile

Profile.FACES = 100
Profile.AGAIN = 600 -- seconds before the same player hears the same once more
Profile.PATIENCE = 60 -- so long one waits for a sign of a player, and for the end of a game
Profile.FRESH = 600 -- scores count more than what somebody says, unless they are so much older

-- Icons ------------------------------------------------------------------------------------------------
-- { key, group (arcade, class, client, feat), name, and one of: art (a name of UI/Art.lua), class, file (a
-- name under Interface\Icons) }. Add at the end of a group: a client without a key shows the class.

Profile.GROUPS = { "arcade", "class", "client", "feat" }
Profile.ICONS = {}
local function icon(group, key, name, kind, value)
  local def = { key = key, group = group, name = name, [kind] = value }
  Profile.ICONS[#Profile.ICONS + 1], Profile.ICONS[key] = def, def
  return def
end

for _, i in ipairs({ { "murlocs", "Murloc" }, { "hockey", "Hockey chicken" }, { "boom", "Boomtown bomb" }, { "shove", "Shove Off dwarf" },
  { "tictactoe", "Three in a row" }, { "cards", "Class Duel swords" }, { "solitaire", "Darkmoon eye" }, { "demon", "Racing Demon" }, { "spider", "Spider" },
  { "daily", "Sun of the Daily" } }) do icon("arcade", "a_" .. i[1], i[2], "art", "Poster_" .. i[1]) end
for _, i in ipairs({ { "sheep", "Sheep" }, { "fear", "Around and around" }, { "sap", "Sap" }, { "fire", "Fire" } }) do
  icon("arcade", "a_" .. i[1], i[2], "art", "Card_" .. i[1])
end
for _, class in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do icon("class", "c_" .. class, class:sub(1, 1) .. class:sub(2):lower(), "class", class) end
-- All of these are in the data of the Forever client 1.60.1.
for _, i in ipairs({ { "shield", "INV_Shield_06" }, { "sword", "INV_Sword_04" }, { "hammer", "INV_Hammer_05" }, { "bow", "INV_Weapon_Bow_07" },
  { "blue", "INV_Potion_76" }, { "red", "INV_Potion_54" }, { "sapphire", "INV_Misc_Gem_Sapphire_02" }, { "ruby", "INV_Misc_Gem_Ruby_02" },
  { "amethyst", "INV_Misc_Gem_Amethyst_02" }, { "emerald", "INV_Misc_Gem_Emerald_02" }, { "book", "INV_Misc_Book_09" }, { "key", "INV_Misc_Key_03" },
  { "heart", "INV_ValentinesCard01" }, { "fish", "INV_Misc_Fish_02" }, { "mushroom", "INV_Mushroom_11" }, { "moon", "Spell_Arcane_StarFire" },
  { "bell", "INV_Misc_Bell_01" }, { "dice", "INV_Misc_Dice_02" }, { "letter", "INV_Letter_15" }, { "beer", "INV_Drink_08" }, { "coin", "INV_Misc_Coin_01" },
  { "orb", "INV_Misc_Orb_05" }, { "watch", "INV_Misc_PocketWatch_01" }, { "gear", "INV_Misc_Gear_01" }, { "dragon", "INV_Misc_Head_Dragon_01" },
  { "wolf", "Ability_Hunter_Pet_Wolf" }, { "owl", "Ability_Hunter_Pet_Owl" }, { "tiger", "Ability_Mount_JungleTiger" } }) do
  icon("client", "i_" .. i[1], nil, "file", i[2])
end
local FEAT_ART = { allround = "Icon_star", lava = "Poster_shove", fuse = "Poster_boom", farmer = "Poster_hockey", five = "Icon_five", cat = "Icon_cat",
  king = "Poster_murlocs", sheep = "Card_sheep", tamer = "Poster_demon", hands = "Icon_hourglass", legs = "Poster_spider", par = "Icon_golf", sport = "Icon_beer" }
for _, feat in ipairs(Level.FEATS) do icon("feat", "f_" .. feat.key, feat.name, "art", FEAT_ART[feat.key]).feat = feat end

-- Titles -----------------------------------------------------------------------------------------------
-- { key, name, feat (earned with it) }.
Profile.TITLES = { { key = "more", name = "One More Round" }, { key = "snacks", name = "Here for the Snacks" }, { key = "owl", name = "Night Owl" },
  { key = "sore", name = "Sore Loser" }, { key = "warm", name = "Just Warming Up" }, { key = "luck", name = "Beginner's Luck" }, { key = "lag", name = "Blames the Lag" } }
for _, feat in ipairs(Level.FEATS) do Profile.TITLES[#Profile.TITLES + 1] = { key = "f_" .. feat.key, name = feat.name, feat = feat } end
for _, title in ipairs(Profile.TITLES) do Profile.TITLES[title.key] = title end

-- Reading ------------------------------------------------------------------------------------------------

-- An icon's key and the text of a look out of what a profile says of them; each nil when it is none this version knows.
local function readIcon(text)
  local key, look = text:match("^(.-)%-(%a%a%a%a%a%a)$")
  look = look and Murloc.Text(Murloc.Read(look))
  if key == "m" then return "m-" .. look, look end
  key = key or text
  return Profile.ICONS[key] and key or nil, look
end

-- { icon, look, title, frame, hidden } out of the text of a profile, nil when it is none. A key this version does not know
-- is left out: a later one may have more of them.
function Profile.Read(text)
  if type(text) ~= "string" or #text > 60 then return nil end
  local key, title, frame, rest = text:match("^([%w_%-]+)%.([%w_%-]+)%.(%d%d?)(.*)$")
  if not key or rest ~= "" and rest:sub(1, 1) ~= "." then return nil end
  local icon, look = readIcon(key)
  return { icon = icon, look = look, title = Profile.TITLES[title] and title or nil, frame = min(tonumber(frame), #Level.FRAMES),
    hidden = rest:sub(1, 2) == ".h" or nil }
end

local function textOf(p)
  return string.format("%s.%s.%d%s", p.icon or "-", p.title or "-", p.frame or 0, p.hidden and ".h" or "")
end

-- The player's own ---------------------------------------------------------------------------------------

-- opts: db (OmnyArcadeDB), me (my name), class (my token), scores() (mine, Others.Mine without the profile), others (ns.Others),
-- now() (seconds), time() (the server's), share() (whether others may have it), playing() (a game runs: nothing goes out), here(name)
-- (they are known to be there), send(name, key, make) (a quiet whisper; make() gives the text when it goes out).
function Profile.New(opts)
  local self = setmetatable({ db = opts.db, me = opts.me, class = opts.class, scores = opts.scores, others = opts.others, now = opts.now, time = opts.time,
    share = opts.share, playing = opts.playing, here = opts.here, out = opts.send, owed = {}, sent = {} }, Profile)
  local p = type(self.db.profile) == "table" and self.db.profile or {}
  if type(p.feats) ~= "table" then p.feats = {} end
  self.db.profile = p
  self:Update()
  self:_clean()
  local faces = type(self.db.faces) == "table" and self.db.faces or {}
  for key, f in pairs(faces) do
    if type(f) ~= "table" or type(f.name) ~= "string" or type(f.at) ~= "number" or not Profile.Read(f.pro) or type(f.level or 1) ~= "number" then faces[key] = nil end
  end
  self.db.faces = faces
  return self
end

-- Reckons my level and feats anew: after every result, and before the page shows them.
-- Returns { total, level, have, need, feats }.
function Profile:Update()
  local scores = self.scores()
  local total = Level.Total(scores)
  local level, have, need = Level.Of(total)
  for key in pairs(Level.Feats(scores)) do self.db.profile.feats[key] = true end
  self.mine = { total = total, level = level, have = have, need = need, feats = self.db.profile.feats, scores = scores }
  return self.mine
end

local function open(self, def) return def ~= nil and (not def.feat or self.mine.feats[def.feat.key] == true) end

-- Whether I may take an icon, a part of the murloc, a title, a frame (a number).
function Profile:HasIcon(key) return type(key) == "string" and open(self, Profile.ICONS[key]) end
function Profile:HasPart(slot, id)
  local feat = Murloc.Part(slot, id).feat
  return Murloc.Has(slot, id) and (not feat or self.mine.feats[feat] == true)
end
function Profile:HasTitle(key) return type(key) == "string" and open(self, Profile.TITLES[key]) end
function Profile:HasFrame(n) return Level.FRAMES[n] ~= nil and Level.FRAMES[n].level <= self.mine.level end

function Profile:_clean()
  local p = self.db.profile
  local look = Murloc.Read(p.look)
  for _, slot in ipairs(look and Murloc.SLOTS or {}) do
    if not self:HasPart(slot.id, look[slot.id]) then look[slot.id] = Murloc.PARTS[slot.id][1].id end
  end
  p.look = look and Murloc.Text(look) or nil -- none: the one of my name
  if not self:HasIcon(p.icon) then p.icon = nil end -- none: my murloc
  if not self:HasTitle(p.title) then p.title = nil end
  if not self:HasFrame(p.frame) then p.frame = nil end -- none: the best there is
  p.hideLevel = p.hideLevel == true or nil
end

-- Changes one of icon (nil: my murloc), title, frame, hideLevel (nil: as at first). false: not open to me.
function Profile:Set(what, value)
  local p = self.db.profile
  local old = p[what]
  p[what] = value
  self:_clean()
  if value and p[what] ~= value then
    p[what] = old
    return false
  end
  return true
end

-- My murloc: a look of Murloc.lua, mine to change.
function Profile:Look() return Murloc.Read(self.db.profile.look) or Murloc.For(self.me) end

-- Dresses it, in as much of look as is open to me: a part that is not stays as it was. It is my icon again. false: nothing has changed.
function Profile:Wear(look)
  local p, new = self.db.profile, Murloc.With(look)
  local old = self:Look()
  for _, slot in ipairs(Murloc.SLOTS) do if not self:HasPart(slot.id, new[slot.id]) then new[slot.id] = old[slot.id] end end
  if Murloc.Same(old, new) and not p.icon then return false end
  p.look, p.icon = Murloc.Text(new), nil
  return true
end

-- A look at random out of what is open to me.
function Profile:Surprise(random)
  local function any(list) return list[math.floor(random() * #list) + 1].id end
  local look = { color = any(Murloc.COLORS) }
  for _, slot in ipairs(Murloc.SLOTS) do
    local open = {}
    for _, part in ipairs(Murloc.PARTS[slot.id]) do if self:HasPart(slot.id, part.id) then open[#open + 1] = part end end
    look[slot.id] = any(open)
  end
  return look
end

-- The look of anybody: mine, what somebody has said, or the one of the name.
function Profile:LookOf(name)
  if name:lower() == self.me:lower() then return self:Look() end
  return Murloc.Read(self:Of(name).look) or Murloc.For(name)
end

-- Mine as others see it: { name, me, class, icon, look, title, frame, level }.
function Profile:Own()
  local p = self.db.profile
  local look = Murloc.Text(self:Look())
  return { me = true, name = self.me, class = self.class, icon = p.icon or "m-" .. look, look = look, title = p.title,
    frame = p.frame or (Level.Frame(self.mine.level)), level = not p.hideLevel and self.mine.level or nil }
end

-- With another icon the look goes along once I have dressed it: else everybody knows it by my name.
local function said(self, own)
  if self.db.profile.icon and self.db.profile.look then own.icon = own.icon .. "-" .. own.look end
  return own
end

-- The text of it for STA.
function Profile:Text()
  local own = said(self, self:Own())
  own.hidden = not own.level
  return textOf(own)
end

function Profile:_message()
  if not self.share() then return nil end
  local own = said(self, self:Own())
  return Protocol.Encode("PRO", own.level or "-", own.icon, own.title or "-", own.frame)
end

-- Others --------------------------------------------------------------------------------------------------

-- What is known of a player: { name, me, class, icon, look, title, frame, level }; icon nil: only the class is known. guess: the level
-- of somebody who has said nothing about it (0.6.0), reckoned from the scores. class: what the caller knows of it.
function Profile:Of(name, class)
  if name:lower() == self.me:lower() then return self:Own() end
  local face, e = self.db.faces[name:lower()], self.others:Get(name)
  if e and e.rev <= 0 then e = nil end
  local out = { name = name, class = class or e and e.class, frame = 0 }
  if not face and not e then return out end
  local text = e and e.pro
  if face and (not text or face.at >= e.at) then text = face.pro end
  local p = text and Profile.Read(text)
  -- Their scores decide, unless they are much older than what they have said since.
  if e and (not face or e.at >= face.at - Profile.FRESH) then out.level = Level.Of(Level.Total(e)) else out.level = face.level end
  if not p then
    out.guess = out.level and true or nil
    return out
  end
  out.icon, out.look, out.title = p.icon, p.look, p.title
  out.frame = out.level and min(p.frame, (Level.Frame(out.level))) or p.frame
  if p.hidden then out.level = nil end
  return out
end

-- A PRO of somebody. true when it says something new.
function Profile:Hear(name, f)
  local level = f[1] ~= "-" and (f[1]:match("^%d+$") and #f[1] <= 4 and tonumber(f[1]) or 0) or nil
  if level and (level < 1 or level > Level.MAX) then return false end
  local text = string.format("%s.%s.%s%s", f[2], f[3], f[4], level and "" or ".h")
  if not f[4]:match("^%d%d?$") or not Profile.Read(text) then return false end
  local faces, key = self.db.faces, name:lower()
  local old = faces[key]
  faces[key] = { name = name, level = level, pro = text, at = self.time() }
  if not old then
    local count, oldest = 0, nil
    for k, face in pairs(faces) do
      count = count + 1
      if k ~= key and (not oldest or face.at < faces[oldest].at) then oldest = k end
    end
    if count > Profile.FACES then faces[oldest] = nil end
  end
  return not old or old.pro ~= text or old.level ~= level
end

-- name ought to know my profile: it goes out as soon as they are there and no game runs, when they do not have it.
function Profile:Owe(name)
  if name:lower() ~= self.me:lower() then self.owed[name:lower()] = { name = name, at = self.now() } end
end

-- Whether name has had it as it is now, or is not to have it at all.
function Profile:Told(name)
  local text, sent = self:_message(), self.sent[name:lower()]
  return not text or sent ~= nil and sent.text == text
end

-- Call it often.
function Profile:Tick()
  if not next(self.owed) or self.playing() then return end
  local now, text = self.now(), self:_message()
  for key, o in pairs(self.owed) do
    local sent = self.sent[key]
    if not text or sent and sent.text == text and now - sent.at < Profile.AGAIN then self.owed[key] = nil
    elseif self.here(o.name) then
      self.owed[key], self.sent[key] = nil, { text = text, at = now }
      self.out(o.name, "PRO", function() return self:_message() end)
    elseif now - o.at > Profile.PATIENCE then self.owed[key] = nil end
  end
end

-- What a result (it stands in the scores by now) has brought: { xp, total, level, have, need, up (a new level), frame (the
-- name of one opened with it), feats (earned just now, in their order) }.
function Profile:Gain()
  local before, had = self.mine, {}
  for key in pairs(self.db.profile.feats) do had[key] = true end
  local now = self:Update()
  local gain = { xp = max(0, now.total - before.total), total = now.total, level = now.level, have = now.have, need = now.need, up = now.level > before.level or nil, feats = {} }
  local best = Level.Frame(now.level)
  if best > Level.Frame(before.level) then gain.frame = Level.FRAMES[best].name end
  for _, feat in ipairs(Level.FEATS) do if now.feats[feat.key] and not had[feat.key] then gain.feats[#gain.feats + 1] = feat end end
  return gain
end
