# StatsButBetter for Turbo

Opening the plugin takes a fresh snapshot. Keep the solo campaign board open while browsing.
Turbo must supply a signed-in main player, ready local scores and a unique set of maps
named 001 through 200. These checks do not authenticate custom maps. VR rows use
Turbo's VR_ prefix. The snapshot refreshes every five seconds while visible and clears
on close, racing, sign-out or a failed read. The plugin does not keep a disk cache.

## What the numbers mean

- Campaign and VR use Turbo's ScoreMgr.Campaign_GetMapRecord and DataMgr.Maps.
  They summarize existing local PBs, including those earned before installation.
  No PB means no valid time returned. It does not prove a track was never attempted.
- The four TMObjective times give the highest tier matched by each PB, counting
  equality. These are inferred thresholds, not a claim about unlocked achievements.
  Closest compares recorded PBs to the selected target. Incomplete or non-monotonic regular tiers are excluded from medal counts.
- Career shows only explicitly listed achievement counts and raw distance counters.
  Missing names appear as dashes. Units and coverage depend on Turbo. No lifetime
  reset, finish or playtime figures are inferred. There are no since-install counters.
- Only the live player handle used by Turbo is compared inside the scan. No profile file,
  replay, login, network, telemetry, log or persistent storage access. Clicking a track
  copies its map UID to the clipboard.

## Profile research

[GBX.NET CGameUserProfile](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Engines/Game/CGameUserProfile.chunkl)
marks 0x031CC004 v1 (context, game-mode seconds, play seconds) and 0x031CC006 v1
(map record, PB) for TMT. Contexts may overlap. The plugin opens no profile file. The medal summary
in 0x031CC00A is tagged TM2020. The separate
[CGamePlayerScore](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Engines/Game/CGamePlayerScore.chunkl)
reset and finish fields are not established as Turbo data.

## Verification

Run `node tests/turbo.cjs` from StatsButBetter. This test translates a subset of
the source into JavaScript with mock game objects. It cannot compile AngelScript,
verify runtime score readiness, check the installed Turbo API, or test actual window rendering.
On a Turbo Openplanet installation, check the plugin menu before and after entering
the solo board, compare PBs and tiers to known tracks, change filters, enter a race
and reopen the window afterward. Check that the Career counters populate.

## Full-board breakdown

Breakdown uses the same live local PB snapshot without search filters. Campaign,
four environments and five numbered series overlap. Do not sum those rows. VR
is separate. The sum includes one valid PB per played map, not driving time.
Gold or better includes Trackmaster. The closest Trackmaster is the smallest
positive PB minus the selected target. Equal times count as meeting the target.
The [Turbo track list](https://www.trackmania.wiki/wiki/List_of_TrackMania_Turbo_tracks)
provides the 40-map color boundaries. Check #040 and #041 on opposite sides and
confirm a known PB and the corresponding environment and campaign totals.
The [VR update](https://store.steampowered.com/oldnews/?appgroupname=Trackmania+Turbo&appids=375900&enddate=1483257600&feed=steam_community_announcements)
announces 40 tracks. The menu API may not expose all of them.
[Turbo Medal Center](https://github.com/dequubi/Turbo_Super_Solo) distinguishes
platforms and has corrected Super times.

## Super Trackmaster reference

The PC plugin embeds the 2026-12-27 UTC snapshot of [Trackmania Turbo Center,
Medal Times](https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=193237318).
The tab has one STM row per ten-track block, shared across platforms. It has
no separate PC selector. The snapshot uses the full three decimal places.
Campaign compares PBs with these reference times. It does not query awarded
Super medals. Regular and VR times still use Turbo's map objectives.

To verify a new snapshot, read the public tab by gid 193237318 and by name
Medal Times. Select the 20 rows labelled STM, columns C through L. Check
each number from the heading two nonempty rows above, in order from 001 to
200. Each series has ten Canyon, Valley, Lagoon and Stadium tracks in turn.
Parse minutes, seconds and three fractional digits as integer milliseconds.
Verify each time is positive and faster than the corresponding Trackmaster
entry. Set 086 to 43018 ms for PC and compare all 200 entries with the
packaged array. The regression test pins
the SHA-256 digest of comma-separated integers without spaces or newline.

Openplanet Turbo 1.29.20's bundled STM Times reads superauthortime in
SuperSoloCampaign.xml. Its tooltip and the previous plugin agreed on 002.
Those values can omit the final millisecond digit. Do not add a tolerance or
round the PB to compensate.

| Track | Old reference | Turbo Center |
| --- | ---: | ---: |
| 002 | 34.940 | 34.943 |
| 026 | 21.260 | 21.268 |
| 058 | 36.260 | 36.267 |
| 163 | 41.480 | 41.487 |

[Turbo Medal Center's table](https://github.com/dequubi/Turbo_Super_Solo/blob/eeca0be23c196c823b7a8bd74633e9f33bb94d46/src/js/trackinfo.json)
matches all 200 targets after the PC correction for 086. This secondary
source also cites the spreadsheet.

- [Bug List](https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=1029174926)
  describes thousandth truncation on consoles, an exception on 086 and
  separate award or UI issues including 148. For 086, the sheet's 43.111
  matches the console value. The [published run](https://www.youtube.com/watch?v=ZBUmRZl36Po)
  and [PC correction](https://github.com/dequubi/Turbo_Super_Solo/issues/3)
  both give 43.018, the only platform override in the plugin.
- [127, cell I105](https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=193237318&range=I105)
  now gives 46.802, matching the [published STM run](https://www.youtube.com/watch?v=wkql-wPFpAY).

Run node tests/super-targets.cjs for all mappings, exact boundaries, target
selection, sorting and incomplete-table fallback. Live check on the solo board
via Plugins > StatsButBetter. Confirm the reference label, check PB minus STM
on the four tracks, toggle to RTM without changing the PB, refresh and verify
Breakdown. The closest view lists positive gaps first, ties and faster runs
by narrowest margin next, then missing records. Counts within 100, 500 and
1000 ms overlap. Campaign and Breakdown share the selected target until
reload. VR uses regular times only.

## Synthetic isolation experiment

Run `node tests/context-fixture.cjs`. It constructs a hypothetical uncompressed
stream with known framing and a guarded dummy payload. Only one allowlisted v1
context and one v1 PB with fresh inline IDs are accepted. The fixture strings
are invented. The test reads no files and has no runtime plugin integration.
It rejects malformed framing, duplicates, unknown target versions, external ID
references, unknown labels, compression and truncation. Only pass/fail is printed.

[Chunk framing](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Engines/MwFoundations/CMwNod.cs)
permits skipping a length-delimited payload by seeking when the next boundary
is trusted. It does not justify scanning for byte patterns. GBX.NET's
[body reader](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Serialization/GbxBodyReader.cs)
can decompress a whole body, and its
[ID reader](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Serialization/GbxReader.cs)
can depend on previously defined names. Neither is suitable for arbitrary real
profiles under this isolation requirement. A real reader would first need
independent proof of the container layout, class/version, trusted offsets, ID
scope and public context names. Do not feed profiles to this experiment.

## Turbo API verification

The official [score manager](https://turbo.openplanet.dev/Game/CGameScoreAndLeaderBoardManagerScript)
defines the Loaded enum and the campaign map record query. The [map info](https://turbo.openplanet.dev/Game/CGameCtnChallengeInfo)
defines NameForUi as a wide string and exposes the four objective times.
[Achievement stat](https://turbo.openplanet.dev/Game/CGameAchievementScriptStat)
values are unsigned. The [playtime search](https://turbo.openplanet.dev/search?q=PlayTime)
lists TotalPlayTime on the player profile, without a per-map breakdown.
[Race](https://turbo.openplanet.dev/TrackMania/CTrackManiaRace) and
[ghost](https://turbo.openplanet.dev/Game/CGameCtnGhost) respawns are scoped to
their objects. No cumulative per-map meaning is established.

## Previous split release on Turbo 1.29.20

The installed Turbo compiler rejected Draw::GetWidth and Draw::GetHeight.
The Display equivalents compiled and the plugin opened through Plugins.
Campaign, VR, Career, Breakdown and sorting were tested on the live board.
Campaign margins compare each valid PB with its Trackmaster target. A margin
of zero means a tie. Under 100 ms is strict. Breakdown shows the narrowest
earned margin when every valid recorded PB in that row meets Trackmaster.

CurrentProfile was null both in the main menu and on the solo board.
The legacy GameStats lookup was removed. A temporary in-game check of the
ManiaPlanet script play counter returned zero. No profile access ships.

[GBX.NET ChallengesStats](https://github.com/BigBang1112/gbx-net/blob/master/Src/GBX.NET/Engines/Game/CGamePlayerProfileChunk_ChallengesStats.chunkl)
marks 0x03148001 v2 as TMT and MP4. The checkout's TM2 reader maps record
integers to solo, online and editing times, resets and finishes. The public
schema leaves those integers unnamed and the Turbo binding exposes only a count.
Do not transfer TM2 offsets or its whole-file scanning strategy to Turbo.
A count alone cannot establish historical per-map time or units.

## Local format check

The separate, read-only inspection identified v6 user profiles by class ID.
The LZO offset index traverses compression instructions and skips literal
ranges by length. The reader checked framed chunks and numeric time fields
only, without expanding a whole body or extracting names or player IDs.
The map records section ended exactly after the v1 title/map references and
PB integers. No separate challenge-statistics chunk was present. Unknown
opaque data and script state were left alone. Never add overlapping contexts
or merge saves based on filenames. Run node tests/lzo-fixture.cjs for a
synthetic example with no filesystem access.
