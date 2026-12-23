-- SnackBar: the game's Send Mail page. It fills in the receiver and puts items
-- from the bags into the mail; it never sends: that is the player's click on
-- the game's own Send button. Items go by the cursor, never by "using" them:
-- with the mail closed that would eat or drink them.
local _, ns = ...

local Mailbox = {}
ns.Mailbox = Mailbox

local SUBJECT = "SnackBar"
local WAIT, TRIES = 0.1, 40 -- a split stack takes a moment to land in its bag slot
local BAGS = { 0, 1, 2, 3, 4, 5 }
local busy = false

local function readable(v, kind) return not ns.Game.IsSecret(v) and type(v) == kind end

-- Whether the Send Mail page is on screen.
function Mailbox.IsOpen()
  return type(SendMailFrame) == "table" and SendMailFrame:IsVisible() == true and type(SendMailNameEditBox) == "table"
    and type(ClickSendMailItemButton) == "function" and type(GetSendMailItem) == "function"
end

-- Whether the page is a reply: the game sends it as one to the mail it
-- answers, whoever is in the To: box by then.
function Mailbox.IsReply() return SendMailFrame.sendMode == "reply" end

function Mailbox.IsBusy() return busy end

-- Who is in the To: box, "" for nobody.
function Mailbox.Receiver()
  local text = SendMailNameEditBox:GetText()
  return readable(text, "string") and text:match("^%s*(.-)%s*$") or ""
end

local function places() return readable(ATTACHMENTS_MAX_SEND, "number") and ATTACHMENTS_MAX_SEND or 12 end

-- What is in the mail: item ID -> count, how many items, the free places.
function Mailbox.Attached()
  local counts, items, free = {}, 0, {}
  for i = 1, places() do
    local ok, _, itemID, _, count = pcall(GetSendMailItem, i)
    if ok and readable(itemID, "number") then
      count = readable(count, "number") and count or 1
      counts[itemID], items = (counts[itemID] or 0) + count, items + count
    else free[#free + 1] = i end
  end
  return counts, items, free
end

local function slotInfo(bag, slot)
  local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
  if ok and type(info) == "table" and readable(info.itemID, "number") and readable(info.stackCount, "number") then return info end
end

local function slotCount(bag)
  local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
  return ok and readable(n, "number") and n or 0
end

-- The stacks in the bags that can be mailed: { bag, slot, itemID, count }.
-- Locked ones are in the mail already or on the move.
function Mailbox.Stacks()
  local stacks = {}
  for _, bag in ipairs(BAGS) do
    for slot = 1, slotCount(bag) do
      local info = slotInfo(bag, slot)
      if info and not info.isLocked and not info.isBound then
        stacks[#stacks + 1] = { bag = bag, slot = slot, itemID = info.itemID, count = info.stackCount }
      end
    end
  end
  return stacks
end

-- An empty slot of a bag that takes any item. Not the fifth: a reagent bag
-- there takes only reagents, and says family 0 all the same.
local function emptySlot()
  for bag = 0, 4 do
    local ok, free, family = pcall(C_Container.GetContainerNumFreeSlots, bag)
    if ok and readable(free, "number") and free > 0 and (family == nil or family == 0) then
      for slot = 1, slotCount(bag) do
        local okID, id = pcall(C_Container.GetContainerItemID, bag, slot)
        if okID and id == nil then return bag, slot end
      end
    end
  end
end

local function cursorFull() return type(CursorHasItem) == "function" and CursorHasItem() == true end
Mailbox.CursorFull = cursorFull

-- Puts the stack into the mail when it still is what was picked. Into the
-- first place free now: the player may have put something in since, and an
-- item let go on a taken place would push that one out. `used` holds the
-- places of this Fill, in case the client is slow to show them as taken.
local function attach(bag, slot, itemID, count, used)
  local info = slotInfo(bag, slot)
  if not info or info.isLocked or info.itemID ~= itemID or info.stackCount ~= count then return end
  local _, _, free = Mailbox.Attached()
  local place
  for _, i in ipairs(free) do if not used[i] then place = i break end end
  if not place then return end
  used[place] = true
  pcall(C_Container.PickupContainerItem, bag, slot)
  if cursorFull() then pcall(ClickSendMailItemButton, place) end
  if cursorFull() then ClearCursor() end
end

-- Fills the mail to `name` with the picks (Mail.Pick). One after the other, as
-- splitting a stack takes time; stops when the page closes or the receiver
-- changes. Calls done(items put in, problem = "closed", "full" (no free bag
-- slot to split a stack) or nil).
function Mailbox.Fill(name, picks, done)
  busy = true
  local _, before = Mailbox.Attached()
  SendMailNameEditBox:SetText(name)
  pcall(SendMailNameEditBox.SetCursorPosition, SendMailNameEditBox, 0) -- a long name shows from its start
  if type(SendMailSubjectEditBox) == "table" and SendMailSubjectEditBox:GetText() == "" then SendMailSubjectEditBox:SetText(SUBJECT) end
  local problem
  local used = {}
  local function ready() return Mailbox.IsOpen() and Mailbox.Receiver() == name end
  local function finish()
    ns.Game.After(WAIT * 3, function()
      busy = false
      if not Mailbox.IsOpen() then return done(0, "closed") end
      local _, now = Mailbox.Attached()
      done(now - before, problem)
    end)
  end
  local step
  function step(i)
    local pick = picks[i]
    if not pick then return finish() end
    if not ready() then problem = "closed" return finish() end
    local s = pick.stack
    if not pick.split then
      attach(s.bag, s.slot, s.itemID, s.count, used)
      return step(i + 1)
    end
    local bag, slot = emptySlot()
    if not bag then problem = "full" return step(i + 1) end
    local info = slotInfo(s.bag, s.slot)
    if not info or info.isLocked or info.itemID ~= s.itemID or info.stackCount ~= s.count or cursorFull() then return step(i + 1) end
    pcall(C_Container.SplitContainerItem, s.bag, s.slot, pick.amount)
    if cursorFull() then pcall(C_Container.PickupContainerItem, bag, slot) end
    if cursorFull() then ClearCursor() end
    local tries = 0
    local function landed()
      if not ready() then problem = "closed" return finish() end
      local now = slotInfo(bag, slot)
      if now and now.itemID == s.itemID and now.stackCount == pick.amount and not now.isLocked then
        attach(bag, slot, s.itemID, pick.amount, used)
        return step(i + 1)
      end
      tries = tries + 1
      if tries >= TRIES then return step(i + 1) end
      ns.Game.After(WAIT, landed)
    end
    ns.Game.After(WAIT, landed)
  end
  step(1)
end
