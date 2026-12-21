-- RexQuest fork: GPL-3.0-only. The entry planner uses the existing quest
-- engine, free mode and hand-in guide. It never abandons a quest.
local ADDON, ns = ...
local S = {}
ns.SmartStart = S

-- Wait for a choice instead of silently assigning a level route to an
-- established character with no saved guide. Low-level starts stay as before.
function S.ShouldOffer()
    local state = ns.CharState()
    return not state.smartStartSeen and (tonumber(state.welcomeSeen) or 0) == 0
end

function S.QuestChain(rec)
    return type(rec) == "table" and ((rec.pre and #rec.pre > 0) or (rec.preAny and #rec.preAny > 0)
        or rec.parent ~= nil) and true or false
end

-- Preserve the ordinary free-mode order inside each priority band, as well
-- as a deliberate player pin. Unknown or grouped work remains available.
function S.PrioritizeRows(rows, pin, level)
    local bins = { {}, {}, {}, {}, {}, {} }
    for _, r in ipairs(rows) do
        local k
        if r.quest == pin then k = 1
        elseif r.ready and r.place and not r.later then k = 2
        elseif not r.place or r.later then k = 6
        elseif r.hard then k = 5
        elseif r.qlvl and ns.Compat.IsQuestTrivial(r.qlvl, level) and not r.smartChain then k = 4
        else k = 3 end
        bins[k][#bins[k] + 1] = r
    end
    local out = {}
    for _, bin in ipairs(bins) do
        for _, r in ipairs(bin) do out[#out + 1] = r end
    end
    return out
end

local function guideProgress(g, player, held)
    local G, C = ns.Guides, ns.Compat
    local seen, matched, completed, total = {}, 0, 0, 0
    local steps = G.ReadSteps(g, { "quest" }) or {}
    for _, step in ipairs(steps) do
        if G.Matches(step.only, player) then
            for _, goal in ipairs(step.goals or {}) do
                local q = goal.quest
                if type(q) == "number" and not seen[q] and G.Matches(goal.only, player) then
                    seen[q], total = true, total + 1
                    if held[q] then matched = matched + 1
                    elseif C.IsQuestCompleted(q) then completed = completed + 1 end
                end
            end
        end
    end
    return { id = g.id, title = g.title, held = matched, done = completed, total = total }
end

-- The suggestions already respect faction, class, level, current zone,
-- available packs and travel. Rerank a small shortlist by live quest overlap.
function S.Suggest(player, held)
    local G = ns.Guides
    local best
    for i, id in ipairs(G.Suggestions() or {}) do
        if i > 6 then break end
        local g = G.Get(id)
        if g then
            local r = guideProgress(g, player, held)
            if r.total == 0 or r.done < r.total then
                if not best or r.held > best.held
                    or (r.held == best.held and r.held > 0 and r.done > best.done) then
                    best = r
                end
            end
        end
    end
    return best
end

function S.Snapshot()
    local C = ns.Compat
    local player = C.GetPlayerInfo() or {}
    local level = C.GetPlayerLevel() or player.level or 1
    local ready, held = {}, {}
    for _, q in ipairs(ns.Handins.Ready()) do ready[q] = true end
    local codex = ns.Codex
    if codex and codex.IsLoaded and not codex.IsLoaded() and codex.Load then codex.Load() end
    local s = { level = level, faction = player.faction, zone = C.GetZoneText(),
        total = 0, ready = 0, open = 0, grey = 0, suitable = 0, hard = 0, unknown = 0, chains = 0 }
    for _, q in ipairs(C.GetLogQuests() or {}) do
        if not held[q] then
            held[q] = true
            s.total = s.total + 1
            if ready[q] then
                s.ready = s.ready + 1
            else
                s.open = s.open + 1
                local rec = codex and codex.IsLoaded and codex.IsLoaded() and codex.Quest(q)
                local ql = C.GetQuestLevel(q) or (rec and rec.level)
                if S.QuestChain(rec) then s.chains = s.chains + 1 end
                if not ql or ql <= 0 then s.unknown = s.unknown + 1
                elseif C.IsQuestTrivial(ql, level) then s.grey = s.grey + 1
                elseif ql > level + 3 then s.hard = s.hard + 1
                else s.suitable = s.suitable + 1 end
            end
        end
    end
    s.suggestion = S.Suggest(player, held)
    return s
end

function S.Choose(mode, suggestion)
    local state, E = ns.CharState(), ns.Engine
    local old = state.smartStartPriority
    local ok
    if mode == "none" then
        state.smartStartNoAuto = true
        state.smartStartSeen = true
        return true
    elseif mode == "log" or mode == "free" then
        state.smartStartPriority = mode == "log" or nil
        local wasOpen = ns.Free.IsOn()
        ok = ns.Free.Start()
        if ok and wasOpen and ns.Free.Plan then ns.Free.Plan(true) end
    elseif mode == "handins" then
        ok = ns.Handins.Start()
    elseif mode == "level" and suggestion and suggestion.id then
        ok = E.OpenTab(suggestion.id, true, true)
    end
    if not ok then
        state.smartStartPriority = old
        return nil
    end
    state.smartStartNoAuto = nil
    state.smartStartSeen = true
    ns.Fire("SHOW_FRAME")
    return true
end
