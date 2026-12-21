-- RexQuest fork, modified 2026-12-20 from Polestar 0.5.0.3; see LICENSE and FORK-NOTICE.txt.
-- A quest mark on bag items a quest still needs, so a Murloc Eye is not
-- deleted or sold before the hand-in: a quest in your log (Q.ObjectivesForItem,
-- the index the item tooltip reads), an item a quest in your log handed you to
-- carry or use (Q.LogHandsOver: the Enchanted Moonstalker Cloak A Lost Master
-- hands over for Volcor, #5557), or one the running guide has ahead that you
-- have not accepted (Q.IsItemNeededAhead). It goes once the quest is handed in.
-- Abandoning a quest keeps it, as the quest is ahead in the guide again.
-- So does a guide that has gone past every step for a quest you never accepted:
-- nothing ahead needs the item, and the mark clears.
-- A red border is reserved for the same reviewed trophies as Cleanup.lua.
-- Four bag views (qol.questBagMarks, which hides only the marks: the sale,
-- delete and buyback guards ask Q.IsItemNeeded whatever it says), the way
-- Gear/Bags.lua draws its arrows: Core/BagSlots.lua owns the hooks and addon
-- registration. In the client's bags the mark is a texture on the item
-- button, top-right, kept here by button, nothing written into the button's
-- table; Baganator and BagSmith, as corner widgets; and EllesmereUI Bags,
-- as an item overlay painter, top-right on _textOverlay or the button.
--
--   Q.IsItemNeeded(itemID) -> bool          -- also used by the item guards
--   Q.IsObsoleteQuestItem(itemID) -> bool   -- a leftover suggestion only
--   Q.LeftoverQuests(itemID) -> list|nil    -- its quests and why each lets it go
--   Q.IsDeletableLeftover(itemID) -> bool   -- a leftover no quest in the log asks for
--   Q.BagMarkShown(itemID) -> bool          -- the quest icon shows on the item's slot
--   Q.RedrawBagMarks()                      -- repaint the shown bags now

local ADDON, ns = ...

local Q = ns.QuestDB
local Slots = ns.BagSlots
local type, tonumber = type, tonumber

local ICON = "Interface/GossipFrame/ActiveQuestIcon"
local SIZE = 16
local BORDER = "Interface\\Buttons\\UI-ActionButton-Border"
local BORDER_SCALE = 1.9

-- Bag visuals only (none while RexQuest is hidden); guards still ask Q.IsItemNeeded.
local function isOn()
	return Q.IsRunning() and ns.Get("qol.questBagMarks") and not ns.Hidden() and true or false
end

-- Whether a quest in the log, or one ahead in the running guide, still asks
-- for item `itemID`, or a quest in the log handed it over (Q.LogHandsOver: no
-- objective counts an item a quest gives you to deliver, #5557). Needs only the
-- quest database: the marks' setting does not turn off the other guards that
-- ask this.
function Q.IsItemNeeded(itemID)
	if not Q.IsRunning() then return false end
	return Q.ObjectivesForItem(itemID) ~= nil or Q.LogHandsOver(itemID) or Q.IsItemNeededAhead(itemID)
end

function Q.BagMarkShown(itemID)
	return itemID ~= nil and isOn() and Q.IsItemNeeded(itemID) or false
end

-- 5.2: Only reviewed single-purpose trophy/objective pairs. Unknown stays protected.
local trophies={
 [182]=6,[3631]=34,[1006]=88,[3614]=126,[3637]=166,[3633]=169,[1931]=176,
 [3632]=180,[3514]=228,[2561]=256,[2713]=271,[3639]=304,[3627]=314,
 [3640]=378,[3630]=386,[2926]=391,[3635]=398,[3634]=424,[3621]=425,
 [3623]=442,[3625]=474,[4551]=680,[4515]=684,[4841]=776,[4905]=790,
 [4869]=806,[5022]=850,[5023]=851,[5025]=852,[5067]=876,[5221]=932
}
function Q.CleanupProtected(id)
 local c=ns.CharState()
 return c.cleanupKeep and c.cleanupKeep[id] or false
end
local function cleared(root,log)
 local todo,seen={root},{}
 local function add(ids)
  for _,id in ipairs(ids or {}) do
   if not seen[id] then todo[#todo+1]=id end
  end
 end
 local i=1
 while i<=#todo do
  if #todo>64 then return false end
  local id=todo[i]
  i=i+1
  if not seen[id] then
   seen[id]=true
   local r=Q.QuestRecord(id)
   local f=Q.F
   if not r or not r[f.TITLE] or not r[f.ZONE] or r[f.ZONE]<=0 or r[f.SKILL] or r[f.HOLIDAY]
    or r[f.EVENTS] or r[f.EXCL] or r[f.DONE_BY] or log.IsOnQuest(id)~=false
    or log.IsQuestFlaggedCompleted(id)~=true or log.IsRepeatableQuest(id)~=false then return false end
   local q=Q.GetQuest(id)
   if not q or not q.title or q.title=="" then return false end
   add(q.pre) add(q.preAll) add(Q.FollowUps(id))
  end
 end
 return true
end
function Q.LeftoverQuests(id)
 local q=trophies[id]
 if not q or Q.CleanupProtected(id) or not Q.IsRunning() or not Q.IsEnabled() then return end
 local meta=Q._data and Q._data.meta
 if not meta or meta.schema~=2 or meta.quests~=6195 or #Q.QuestIds()~=meta.quests then return end
 local client=ns.QoL and ns.QoL.Client
 local marks=ns.QoL and ns.QoL.Marks
 local log=C_QuestLog
 if not (client and client.ItemClass and client.ItemClass(id)==12 and marks and marks.Protected
  and log and log.IsOnQuest and log.IsQuestFlaggedCompleted and log.IsRepeatableQuest) then return end
 if marks.Protected(id) or Q.IsItemNeeded(id) or ns.Engine.ItemGuides(id) then return end
 local refs=Q.ItemQuests(id)
 if not refs or #refs~=1 or refs[1]~=q or Q.StartedBy(id) or not Q.Asks(q,id) then return end
 local item=Q.ItemRecord(id)
 if not item or not item[1] or item[2]~=1 or not cleared(q,log) then return end
 return {{quest=q,why="done"}}
end
function Q.IsObsoleteQuestItem(itemID)
	return Q.LeftoverQuests(itemID) ~= nil
end

-- A leftover the bag-space button may delete (QoL/Space.lua): no quest in
-- the log asks for it any more, not even a grey one or a delivery item.
function Q.IsDeletableLeftover(itemID)
	return Q.ObjectivesForItem(itemID) == nil and not (Q.LogHandsOver and Q.LogHandsOver(itemID)) and Q.LeftoverQuests(itemID) ~= nil
end

local marks = setmetatable({}, { __mode = "k" }) -- item button -> texture
local borders = setmetatable({}, { __mode = "k" })

local function borderFor(button, cache, parent)
	local t = cache[button]
	if t then return t end
	t = (parent or button):CreateTexture(nil, "OVERLAY", nil, 2)
	local w, h = button:GetSize()
	t:SetSize((w and w > 0 and w or 37) * BORDER_SCALE, (h and h > 0 and h or 37) * BORDER_SCALE)
	t:SetPoint("CENTER", button, "CENTER")
	t:SetTexture(BORDER)
	t:SetVertexColor(1, 0.12, 0.12, 1)
	t:SetBlendMode("ADD")
	cache[button] = t
	return t
end

local function markFor(button)
	local t = marks[button]
	if t then return t end
	t = button:CreateTexture(nil, "OVERLAY", nil, 3)
	t:SetSize(SIZE, SIZE)
	t:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
	t:SetTexture(ICON)
	marks[button] = t
	return t
end

---------------------------------------------------------------------------
-- Bag addons (as Gear/Bags.lua draws its arrows there)
---------------------------------------------------------------------------

local function needed(link)
	local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
	return id and Q.IsItemNeeded(id) or false
end

-- Baganator and BagSmith place the quest icon and leftover border as corner widgets.
local WIDGET = "rexquest_quest_needed"
local RED_WIDGET = "rexquest_quest_leftover"
local widgetBorders = setmetatable({}, { __mode = "k" })

local function showNeeded(details)
	return isOn() and needed(type(details) == "table" and details.itemLink or nil)
end

local function makeNeeded(button)
	local t = button:CreateTexture(nil, "OVERLAY")
	t:SetSize(SIZE, SIZE)
	t:SetTexture(ICON)
	return t
end

local function showLeftover(details)
	return isOn() and type(details) == "table" and Q.IsObsoleteQuestItem(details.itemID) or false
end

local function makeLeftover(button)
	local frame = CreateFrame("Frame")
	frame:SetParent(button)
	frame:SetSize(1, 1)
	borderFor(button, widgetBorders, frame)
	return frame
end

-- EllesmereUI Bags replaces the client's bag frames and runs the painters
-- through Core/BagSlots.lua on every slot it paints. The mark sits on the
-- button's _textOverlay, top-right.
local eMarks = setmetatable({}, { __mode = "k" }) -- item button -> texture
local eBorders = setmetatable({}, { __mode = "k" })

local function ellesmereMark(button)
	local t = eMarks[button]
	if t then return t end
	local host = button._textOverlay or button
	t = host:CreateTexture(nil, "OVERLAY", nil, 3)
	t:SetSize(SIZE, SIZE)
	t:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, 0)
	t:SetTexture(ICON)
	eMarks[button] = t
	return t
end

local function paintBagSlot(button, view, itemID, link)
	local id = isOn() and itemID
	local icons = view == "ellesmere" and eMarks or marks
	local edges = view == "ellesmere" and eBorders or borders
	if id and Q.IsItemNeeded(id) then
		local mark = view == "ellesmere" and ellesmereMark(button) or markFor(button)
		mark:Show()
	elseif icons[button] then
		icons[button]:Hide()
	end
	if id and Q.IsObsoleteQuestItem(id) then
		borderFor(button, edges):Show()
	elseif edges[button] then
		edges[button]:Hide()
	end
end

if Slots then
	Slots.Painter("quest-marks", paintBagSlot)
	Slots.Widget("quest-marks", WIDGET, ns.L["RexQuest quest items"], showNeeded, makeNeeded, "top_right")
	-- The leftover's full-slot border shares top-left with the upgrade arrow: a quest-class item is never a gear upgrade.
	Slots.Widget("quest-marks", RED_WIDGET, ns.L["RexQuest quest leftovers"], showLeftover, makeLeftover, "top_left")
end

local tooltipOn = false
local LEFTOVER_LINES = 5 -- at most this many of a leftover's quests are named
local WHY = {
	done = ns.L["Done"],
	grey = ns.L["Grey"],
	dropped = ns.L["Not in your log"],
	other = ns.L["Not for you"],
}
local function onItemTooltip(tt, _, itemID)
	local list = isOn() and Q.LeftoverQuests(itemID)
	if not list then return end
	local L = ns.L
	local allDone, inLog = true, false
	for i = 1, #list do
		if list[i].why ~= "done" then allDone = false end
		if list[i].why == "grey" and C_QuestLog.IsOnQuest(list[i].quest) then inLog = true end
	end
	if allDone then
		ns.Hooks.AddLine(tt, L["Related quests completed (likely safe to delete)"])
	elseif inLog then
		ns.Hooks.AddLine(tt, L["Its quest is grey: abandon it, then this is likely safe to delete"])
	else
		ns.Hooks.AddLine(tt, L["No quest needs this any more (likely safe to delete)"])
	end
	-- The quests it was for, "[12] <Quest>:" in its difficulty colour, the reason ("Done") under it (#4945:
	-- no quest line is a double line).
	if not Q.TooltipQuestName then return end
	local dim = Q.Color("textDim")
	for i = 1, math.min(#list, LEFTOVER_LINES) do
		local name, c = Q.TooltipQuestName(list[i].quest)
		ns.Hooks.AddLine(tt, name .. ":", nil, c.r, c.g, c.b)
		ns.Hooks.AddLine(tt, "  " .. WHY[list[i].why], nil, dim.r, dim.g, dim.b)
	end
end

local function refreshTooltip()
	local H = ns.Hooks
	if not (H and H.ItemLines) then return end
	local on = isOn()
	if on == tooltipOn then return end
	tooltipOn = on
	H.ItemLines("quest-leftovers", on and onItemTooltip or nil)
end

-- Repaints the shown bags now.
function Q.RedrawBagMarks()
	refreshTooltip()
	if Slots then Slots.Redraw("quest-marks") end
end

ns.On("QUESTDB_UPDATED", Q.RedrawBagMarks)
ns.On("QUESTDB_STARTED", Q.RedrawBagMarks)
-- The item index the leftover border reads (Q.ItemQuests) is built over a few frames: in, the bags show it.
ns.On("QUESTDB_ITEM_QUESTS", Q.RedrawBagMarks)
ns.On("STEP_CHANGED", Q.RedrawBagMarks)
ns.On("GUIDE_CHANGED", Q.RedrawBagMarks)
ns.On("SETTING_CHANGED", function(path)
	if path == "qol.questBagMarks" or path == "qol.questDB" or path == "qol" or path == "" then Q.RedrawBagMarks() end
end)
ns.On("REXQUEST_HIDDEN", Q.RedrawBagMarks)


