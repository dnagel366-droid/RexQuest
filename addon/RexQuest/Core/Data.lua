-- RexQuest fork, modified 2026-12-20 from Polestar 0.5.0.3; see LICENSE and FORK-NOTICE.txt.
-- RexQuest.Data: load-on-demand data packs (RexQuest_Codex and friends).
-- Contract: docs/ARCHITECTURE.md, "Core services: Data, Hooks, Search".
--
--   Data.Pack(name) -> loaded, reason|nil
--     Loads the pack once per session through C_AddOns.LoadAddOn. Never in
--     combat (returns false, "combat"; a later call out of combat tries
--     again). Any other failure is final for the session; reason is
--     LoadAddOn's second return in lower case ("missing", "disabled",
--     "interface_version", "dep_missing", ...), "unavailable" without the
--     API, "error" when the load itself raised.
--   Data.Info(name) -> { loaded, reason, memoryKB }
--     memoryKB from UpdateAddOnMemoryUsage/GetAddOnMemoryUsage (nil when the
--     client hides it).
--   Data.CheckInstall() -> missing, stale, retired, regions, folded
--     The release zip's folders beside RexQuest: names of the required ones
--     (RexQuest_Guides, RexQuest_Codex, RexQuest_FreeMode, RexQuest_Options, the player's faction part) that are
--     not installed, and "name version" for every RexQuest_* folder in the
--     AddOns list, loaded or not, whose TOC version differs from RexQuest's
--     (RexQuest_Recorder and RexQuest_Arcade, released on their own, left out;
--     a folder or a RexQuest without a version is unknown, never a mismatch).
--     retired: the locale codes whose old folders, RexQuest_Guides_<locale>
--     or RexQuest_Names_<locale> (before 0.3.0; the language folder
--     RexQuest_<locale> replaced both), are still installed. RexQuest never
--     loads them.
--     regions: how many of 0.4.2's walking-map region folders
--     (RexQuest_Nav_R<map>_<row>_<col>) are still installed; their maps are
--     inside RexQuest_Nav_EK and RexQuest_Nav_Kalimdor since 0.4.2.1, and
--     nothing loads them.
--     folded: the names of the folders folded into others (#3507 in 0.4.3 and
--     RexQuest_GroupFinder: RexQuest_Looks, RexQuest_SkinAPI, RexQuest_TabStyles,
--     RexQuest_Experimental, RexQuest_GroupFinder, our RexQuest_Skin_* and
--     RexQuest_Layout_Atlas, the RexQuest_Guides_<race> parts) still installed;
--     nothing loads them.
--     At login a non-empty result prints one line saying to reinstall: a
--     player who copied only some folders, or an old zip over a new one,
--     finds out; the old folders get a line of their own saying to delete
--     them.
--   Data.Folded(name) -> bool
--     `name` is one of those folded folders (Theme's skin list and the
--     guide packs' scan leave them out).
--   Data.Installed(name) -> bool
--     The folder is in the AddOns folder, loaded or not, turned off or not
--     (true without the client's API to ask).
--   Data.InstallLine() -> string|nil
--     A mixed install (stale non-empty) in one English line for the report
--     (UI/Report.lua).

local ADDON, ns = ...

local Data = {}
ns.Data = Data

local type, pcall, tostring = type, pcall, tostring
local lower = string.lower

local state = {} -- name -> { loaded = bool, reason = string|nil }

local readable = ns.Compat.Readable

local function alreadyLoaded(name)
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
	if not isLoaded then return false end
	local ok, loading, loaded = pcall(isLoaded, name)
	if not ok then return false end
	if loaded == nil then loaded = loading end
	return readable(loaded) == true
end

function Data.Pack(name)
	if type(name) ~= "string" or name == "" then return false, "missing" end
	local s = state[name]
	if s then
		if s.loaded then return true end
		if s.reason ~= "combat" then return false, s.reason end
	end
	if alreadyLoaded(name) then
		state[name] = { loaded = true }
		return true
	end
	if InCombatLockdown and InCombatLockdown() then
		state[name] = { loaded = false, reason = "combat" }
		return false, "combat"
	end
	local load = C_AddOns and C_AddOns.LoadAddOn
	if not load then
		state[name] = { loaded = false, reason = "unavailable" }
		return false, "unavailable"
	end
	local ok, loaded, reason = ns.LoadNoted(load, name)
	if not ok then
		ns.Debug("Data.Pack:", name, tostring(loaded))
		state[name] = { loaded = false, reason = "error" }
		return false, "error"
	end
	loaded = readable(loaded)
	if loaded then
		state[name] = { loaded = true }
		return true
	end
	reason = readable(reason)
	reason = type(reason) == "string" and reason ~= "" and lower(reason) or "unknown"
	state[name] = { loaded = false, reason = reason }
	return false, reason
end

function Data.Info(name)
	local s = state[name]
	local info = { loaded = (s and s.loaded) or alreadyLoaded(name), reason = s and s.reason or nil }
	if info.loaded and UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
		local ok = pcall(UpdateAddOnMemoryUsage)
		if ok then
			local got, kb = pcall(GetAddOnMemoryUsage, name)
			kb = got and readable(kb) or nil
			if type(kb) == "number" then info.memoryKB = kb end
		end
	end
	return info
end

-- Folders the release zip puts beside RexQuest. The first four must be
-- there (RexQuest_FreeMode, the quest-log modes, and RexQuest_Options load on demand but are part
-- of every release); our skins and layouts (RexQuest_Skins: a player on none
-- of them never loads it), the ground trail (RexQuest_GroundTrail: without it the
-- trail can't be turned on, and says so), the walking routes (RexQuest_Nav),
-- the Language setting's early copy (RexQuest_Language: without it what
-- loads with the files stays in the client's language), quest and item
-- packs and the language folder of the client's language (Names.PackName(),
-- none in English) are optional (the arrow falls back to straight lines, the
-- interface, names and guide texts to English; a
-- source install may not build the packs), but when present they must be the
-- same version.
local COMPANIONS = { "RexQuest_Guides", "RexQuest_Codex", "RexQuest_FreeMode", "RexQuest_GroundTrail", "RexQuest_Options", "RexQuest_Skins", "RexQuest_Nav", "RexQuest_Language", "RexQuest_QuestDB", "RexQuest_ItemDB" }
local REQUIRED = { RexQuest_Guides = true, RexQuest_Codex = true, RexQuest_FreeMode = true, RexQuest_Options = true }

-- The folders folded into others (#3507 in 0.4.3, and RexQuest_GroupFinder):
-- the game's looks, the Skin API's checks, the tab styles, the experimental
-- guides and the group finder into RexQuest; the race parts into their
-- faction's RexQuest_Guides_Alliance and _Horde; our skins and the Atlas
-- layout into RexQuest_Skins. RexQuest never loads them; one still installed
-- gets a line saying to delete it.
local FOLDED = {}
for _, name in ipairs({ "RexQuest_Looks", "RexQuest_SkinAPI", "RexQuest_TabStyles", "RexQuest_Experimental", "RexQuest_Layout_Atlas", "RexQuest_GroupFinder" }) do FOLDED[name] = true end
for _, skin in ipairs({ "Vellum", "Lumen", "Beacon", "Aurora", "Hairline", "Umbra", "Waymark", "Lanterns", "Sheen", "Atlas" }) do FOLDED["RexQuest_Skin_" .. skin] = true end
for _, race in ipairs({ "Human", "Orc", "Dwarf", "NightElf", "Scourge", "Tauren", "Gnome", "Troll", "Skyborne" }) do FOLDED["RexQuest_Guides_" .. race] = true end

-- Is `name` one of the folders folded into others?
function Data.Folded(name)
	return FOLDED[name] == true
end

local function installed(name)
	local A = C_AddOns
	if not A then return true end
	if alreadyLoaded(name) then return true end
	if A.DoesAddOnExist then
		local ok, exists = pcall(A.DoesAddOnExist, name)
		if ok then return readable(exists) == true end
	end
	if not A.GetAddOnInfo then return true end
	local ok, _, _, _, _, reason = pcall(A.GetAddOnInfo, name)
	return ok and readable(reason) ~= "MISSING"
end
Data.Installed = installed

local function versionOf(name)
	local get = C_AddOns and C_AddOns.GetAddOnMetadata
	if not get then return nil end
	local ok, v = pcall(get, name, "Version")
	v = ok and readable(v) or nil
	return type(v) == "string" and v ~= "" and v or nil
end

-- A version RexQuest can compare: a TOC without one, or a source checkout's
-- "dev", is unknown.
local function known(v)
	return type(v) == "string" and v ~= "" and v ~= "dev"
end

-- One folder of ours: not installed (and required) goes to missing; a known
-- version other than RexQuest's to stale as "name version". Each folder once.
local function check(name, s)
	if s.seen[name] then return end
	s.seen[name] = true
	if not installed(name) then
		if REQUIRED[name] then s.missing[#s.missing + 1] = name end
	else
		local v = versionOf(name)
		if known(v) and known(s.mine) and v ~= s.mine then s.stale[#s.stale + 1] = name .. " " .. v end
	end
end

-- Every client language's folder before 0.3.0 had two: its guide texts and
-- its names. RexQuest_<locale> holds both now.
local LOCALES = { "deDE", "esES", "esMX", "frFR", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }

local function retiredLocales()
	local out = {}
	if not (C_AddOns and (C_AddOns.DoesAddOnExist or C_AddOns.GetAddOnInfo)) then return out end
	for _, l in ipairs(LOCALES) do
		if installed("RexQuest_Guides_" .. l) or installed("RexQuest_Names_" .. l) then out[#out + 1] = l end
	end
	return out
end

-- Not ours to compare: the Recorder and RexQuest Arcade ship and update on
-- their own (Arcade lives in its own repository with its own version numbers),
-- and so does a skin or layout addon (RexQuest_Skin_*, RexQuest_Layout_*,
-- docs/SKINS-API.md: the repository's example and any skin or layout named
-- after it).
local SEPARATE = { RexQuest_Recorder = true, RexQuest_Arcade = true }

-- Every other RexQuest_* folder in the AddOns list, loaded or not: the other
-- faction's part, the other languages, the walking maps' continents.
-- Community addons are never named RexQuest_* (pack.json refuses the prefix)
-- but a skin or a layout may be; the old language folders, 0.4.2's
-- walking-map regions (RexQuest_Nav_R<map>_<row>_<col>, inside the continent
-- folders since 0.4.2.1) and the folders 0.4.3 folded (FOLDED) have a line of
-- their own. -> the names, the number of region folders, the folded ones.
local function listed()
	local out, regions, folded = {}, 0, {}
	local A = C_AddOns or {}
	local count, info = A.GetNumAddOns or GetNumAddOns, A.GetAddOnInfo or GetAddOnInfo
	if not (count and info) then return out, regions, folded end
	local ok, n = pcall(count)
	n = ok and readable(n) or nil
	if type(n) ~= "number" then return out, regions, folded end
	local retired = {}
	for _, l in ipairs(LOCALES) do
		retired["RexQuest_Guides_" .. l], retired["RexQuest_Names_" .. l] = true, true
	end
	for i = 1, n do
		local got, name = pcall(info, i)
		name = got and readable(name) or nil
		if type(name) ~= "string" then
		elseif name:find("^RexQuest_Nav_R%d+_%d+_%d+$") then
			regions = regions + 1
		elseif FOLDED[name] then
			folded[#folded + 1] = name
		elseif name:find("^RexQuest_") and not name:find("^RexQuest_Skin_") and not name:find("^RexQuest_Layout_") and not SEPARATE[name] and not retired[name] then
			out[#out + 1] = name
		end
	end
	table.sort(folded)
	return out, regions, folded
end

function Data.CheckInstall()
	local s = { missing = {}, stale = {}, seen = {}, mine = ns.version }
	for _, name in ipairs(COMPANIONS) do check(name, s) end
	-- The language folder of the client's language (our guides' texts and
	-- the game's names, Core/Names.lua and Core/GuideTexts.lua load it): never
	-- missing either.
	local language = ns.Names and ns.Names.PackName()
	if language then check(language, s) end
	-- Our guide pack's part for the player's faction (format 8; Core/Guides.lua
	-- loads it): every release has it, and without it the player has no
	-- leveling guides.
	local faction = ns.Compat.GetPlayerFaction and ns.Compat.GetPlayerFaction()
	if faction and installed("RexQuest_Guides") then
		local part = "RexQuest_Guides_" .. faction
		if installed(part) then
			check(part, s)
		else
			s.seen[part] = true
			s.missing[#s.missing + 1] = part
		end
	end
	local others, regions, folded = listed()
	for _, name in ipairs(others) do check(name, s) end
	return s.missing, s.stale, retiredLocales(), regions, folded
end

-- A mixed install in one English line for the report (UI/Report.lua), or nil
-- when every folder is RexQuest's version: "mixed: RexQuest 0.3.5,
-- RexQuest_Guides 0.3.4".
function Data.InstallLine()
	local _, stale = Data.CheckInstall()
	if #stale == 0 then return nil end
	return "mixed: RexQuest " .. tostring(ns.version) .. ", " .. table.concat(stale, ", ")
end

ns.OnLogin(function()
	local missing, stale, retired, regions, folded = Data.CheckInstall()
	if #retired > 0 then
		ns.Print(string.format(ns.L["RexQuest no longer uses the old folders RexQuest_Guides_<language> and RexQuest_Names_<language> (%s): RexQuest_<language> holds both now. Close the game and delete them from Interface/AddOns."],
			table.concat(retired, ", ")))
	end
	if regions > 0 then
		ns.Print(string.format(ns.L["RexQuest no longer uses its %d walking map folders named RexQuest_Nav_R (RexQuest_Nav_R0_6_6 and the like): RexQuest_Nav_EK and RexQuest_Nav_Kalimdor hold those maps now. Close the game and delete the RexQuest_Nav_R folders from Interface/AddOns."], regions))
	end
	if #folded > 0 then
		ns.Print(string.format(ns.L["RexQuest no longer uses these folders (%s): they are now inside RexQuest, RexQuest_Guides_Alliance, RexQuest_Guides_Horde and RexQuest_Skins. Close the game and delete them from Interface/AddOns."],
			table.concat(folded, ", ")))
	end
	if #missing == 0 and #stale == 0 then return end
	local list = { "RexQuest " .. tostring(ns.version) }
	for _, v in ipairs(stale) do list[#list + 1] = v end
	if #missing > 0 then list[#list + 1] = string.format(ns.L["%s not installed"], table.concat(missing, ", ")) end
	ns.Print(string.format(ns.L["Your install is mixed or incomplete (%s). Close the game, delete every RexQuest folder in Interface/AddOns and install RexQuest again: with the RexQuest Client, the CurseForge app, or the latest zip from GitHub Releases (not \"Source code\")."],
		table.concat(list, ", ")))
end)
