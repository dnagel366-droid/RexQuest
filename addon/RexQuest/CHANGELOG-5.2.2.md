# RexQuest 0.1.0-beta.5.2.2 RC
- New flight tickets between known flight masters: capture the exact offer and
  fare from the WoW flight map during an explicitly started journey, verify
  the player's actual boarding and landing, and record the time when the
  journey reaches its goal.
- Two consistent completed journeys on the same directional ticket authorize
  it for this character. Implausible durations, unknown endpoints and
  inconsistent measurements are excluded. The learned ticket is not a claim
  that a new physical flight-path segment exists.
- Automatically consider confirmed tickets in normal time/cost planning:
  only known flight masters, live map fares preferred, last measured fare as
  fallback. Existing known ship/zeppelin and flight legs retain learning.
  A newly learned ticket remains a separate ticket when assembling flights.
- No arbitrary new boat, Zeppelin, portal or walking geometry is inferred.
  New tickets are local per character, not distributed to other players;
  party exchange of already known leg measurements remains optional.
- No changes to quest progress, guides, original data files or license notices.
  Public publication remains pending the release-status checklist in
  RELEASE-STATUS-5.2.1.md. In-game verification still required.
