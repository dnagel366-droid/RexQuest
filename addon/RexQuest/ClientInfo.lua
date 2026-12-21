-- RexQuest fork, modified 2026-12-20 from Polestar 0.5.0.3; see LICENSE and FORK-NOTICE.txt.
-- What RexQuest Client knows of RexQuest's releases (docs/RECORDING.md,
-- "Client info"). The Client rewrites this file after each check for addon
-- updates:
--   RexQuestClientInfo = { latest = "<version>", released = <unix time>,
--     checked = <unix time>, releases = { "<newest>", ... } }
-- and Core/Update.lua reads it at login: the newest release, when it is
-- newer than this one, is told on the update card. The release ships it
-- empty (no Client: nothing known from here).
RexQuestClientInfo = nil
