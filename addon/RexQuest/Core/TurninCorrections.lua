-- RexQuest fork: GPL-3.0-only. New code for faction-specific turn-in locations.
local ADDON, ns = ...
local C, L = ns.Compat, ns.L
local T = {}
ns.TurninCorrections = T

-- Horde: player observation, 2026-12-20.
-- Alliance: quest/NPC identifiers and position from public references; not
-- yet verified in-game by the RexQuest tester. See FORK-NOTICE.txt.
local seeds = {
    Horde = {
        [100363] = { npc = 256386, name = "Dokimi", map = 1413, x = 50.50, y = 29.13 },
    },
    Alliance = {
        [100362] = { npc = 256390, name = "Marcy Baker", map = 1433, x = 9.70, y = 70.90 },
    },
}

local function positive(v)
    return type(v) == "number" and v > 0 and v < math.huge and v == math.floor(v)
end

local function valid(r)
    return type(r) == "table" and positive(r.npc) and positive(r.map)
        and type(r.name) == "string" and r.name ~= ""
        and type(r.x) == "number" and r.x >= 0 and r.x <= 100
        and type(r.y) == "number" and r.y >= 0 and r.y <= 100
        and not (r.x == 0 and r.y == 0)
end

local function records(faction, create)
    local db = ns.DB()
    if type(db.turninCorrections) ~= "table" then
        if not create then return nil end
        db.turninCorrections = {}
    end
    if type(db.turninCorrections[faction]) ~= "table" then
        if not create then return nil end
        db.turninCorrections[faction] = {}
    end
    return db.turninCorrections[faction]
end

function T.Get(q)
    local f = C.GetPlayerFaction()
    if not seeds[f] or not positive(q) then return nil end
    local localRows = records(f)
    local r = localRows and localRows[q]
    if not valid(r) then r = seeds[f][q] end
    if not valid(r) then return nil end
    return { npc = r.npc, name = r.name, map = r.map, x = r.x, y = r.y, zone = C.MapName(r.map) }
end

function T.CanCapture(goal)
    return goal and goal.t == "turnin" and positive(goal.quest)
        and goal.status ~= "done" and goal.status ~= "skipped"
        and not (goal.map and goal.x and goal.y)
        and ns.RoutePlan.Ender(goal.quest) == nil
        and #ns.Handins.Ready(goal.quest) > 0
end

local function refresh()
    if ns.Handins and ns.Handins.Refresh then ns.Handins.Refresh(true) end
    if ns.Free and ns.Free.Plan then ns.Free.Plan(true) end
end

function T.Capture(q)
    if not positive(q) or not ns.Handins or #ns.Handins.Ready(q) == 0 then
        ns.Print(L["This quest is not ready to hand in."]); return false
    end
    local f = C.GetPlayerFaction()
    if not seeds[f] then ns.Print(L["Your faction could not be determined."]); return false end
    -- Only a real, friendly creature target, not a player or game object.
    local guid = C.Readable(UnitGUID and UnitGUID("target"))
    local npc = type(guid) == "string" and guid:match("^Creature%-") and C.GetNpcID("target")
    local name = C.Readable(UnitName and UnitName("target"))
    if not positive(npc) or type(name) ~= "string" or name == ""
        or C.Readable(UnitCanAttack and UnitCanAttack("player", "target")) then
        ns.Print(L["Target the friendly quest NPC and stand next to them."]); return false
    end
    if CheckInteractDistance and C.Readable(CheckInteractDistance("target", 3)) == false then
        ns.Print(L["Stand closer to the quest NPC before recording."]); return false
    end
    local map, x, y = C.GetPlayerMapPosition()
    local r = { npc = npc, name = name, map = map, x = x, y = y, title = C.GetQuestTitle(q) }
    if not valid(r) then ns.Print(L["Your position could not be determined."]); return false end
    r.x, r.y = math.floor(x * 100 + 0.5) / 100, math.floor(y * 100 + 0.5) / 100
    records(f, true)[q] = r
    ns.Print(L["Saved turn-in location: %s (%d), %.2f, %.2f."]:format(name, q, r.x, r.y))
    refresh()
    return true
end

local function clean(s)
    return tostring(s or ""):gsub("[\t\r\n]", " ")
end

function T.Export()
    local lines = { "RexQuest turn-in locations v1", "faction\tquest_id\tnpc_id\tnpc_name\tmap_id\tx\ty\tquest_title" }
    for _, f in ipairs({ "Alliance", "Horde" }) do
        local rows = records(f) or {}
        local ids = {}
        for q, r in pairs(rows) do if positive(q) and valid(r) then ids[#ids+1] = q end end
        table.sort(ids)
        for _, q in ipairs(ids) do
            local r = rows[q]
            lines[#lines+1] = table.concat({ f, q, r.npc, clean(r.name), r.map,
                ("%.2f"):format(r.x), ("%.2f"):format(r.y), clean(r.title) }, "\t")
        end
    end
    if #lines == 2 then ns.Print(L["No recorded turn-in locations yet."]); return end
    ns.Fire("SHOW_COPY", L["Export turn-in locations"], table.concat(lines, "\n"))
end

ns.RegisterCommand("exportorte", T.Export, L["Export turn-in locations"])
ns.RegisterCommand("abgabeort", function(rest) T.Capture(tonumber(rest)) end, L["Record a quest turn-in location: quest ID"])
ns.RegisterCommand("abgabeortreset", function(rest)
    local q, f = tonumber(rest), C.GetPlayerFaction()
    local rows = seeds[f] and records(f)
    if rows and positive(q) and rows[q] then
        rows[q] = nil
        ns.Print(L["Recorded turn-in location removed."])
        refresh()
    else
        ns.Print(L["No recorded turn-in location for this quest."])
    end
end, L["Remove a recorded turn-in location: quest ID"])
