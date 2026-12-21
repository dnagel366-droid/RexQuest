-- RexQuest fork, modified 2026-12-20 from Polestar 0.5.0.3; see LICENSE and FORK-NOTICE.txt.
-- Lookup settings, on the Discovery options page's Lookup tab
-- (docs/ARCHITECTURE.md, "Options registry"; the rows are the settings'
-- addon's, RexQuest_Options/Lookup/Options.lua). lookup.enabled switches the
-- whole module off: search entities, tooltip lines, Alt-click guides, the
-- mount spotter and commands.

local ADDON, ns = ...

ns.RegisterDefaults("lookup", {
	enabled = true,
	tooltip = true,
	altClick = true,
	ctrlAltClick = false,
	mounts = true,
})
