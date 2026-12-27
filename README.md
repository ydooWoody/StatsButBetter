# StatsButBetter

Openplanet statistics for TrackMania² and Trackmania Turbo. Download the package for your game from [Releases](https://github.com/ydooWoody/StatsButBetter/releases/latest).

| Game | Package | Install folder |
| --- | --- | --- |
| TrackMania² / ManiaPlanet 4 | StatsButBetter.op | %USERPROFILE%\Openplanet4\Plugins |
| Trackmania Turbo | StatsButBetter-Turbo.op | %USERPROFILE%\OpenplanetTurbo\Plugins |

Close the game, copy the matching file into its folder, then restart. Keep only one copy of the plugin in each profile.

The TM2 build reads the active saved profile for per-map history. Filter records by title pack, environment or activity, and compare driving time, editing time, resets and finishes. It also corrects long playtime totals in the game statistics screen.

The Turbo build compares campaign PBs with in-game regular Trackmaster (RTM) times or an offline snapshot of [Turbo Center’s STM times](https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=193237318). Track 086 uses the PC target of 43.018. Turbo’s awarded Super medals may differ. Choose Closest first to see the smallest gaps you still need to close. Breakdown groups results by environment and series. VR uses regular targets. Career shows local achievement counters.

## Packaging

slopMarket reads the TM2 manifest version from the release tag and the Turbo version from the release title. For example, use tag `v1.4.0` and title `StatsButBetter for TM2 1.4.0 and Turbo 1.1.0`. From the checkout, run `pwsh -File build.ps1` to build both packages in `releases/local-check`. Each archive contains only that game's scripts and root manifest. The build uses a fixed file order, LF endings and fixed timestamps.

Run the following checks with Node.js and a ZIP-capable tar (such as Windows tar).

```powershell
node tests/tm2.cjs
node tests/turbo.cjs
node tests/super-targets.cjs
node tests/context-fixture.cjs
node tests/lzo-fixture.cjs
node tests/packages.cjs
```

The automated tests use synthetic data and check the package contents. Before publishing, verify the Statistics screen and Map History in a TM2 title in ManiaPlanet 4, and Campaign, VR, Career and Breakdown in Turbo. Attach both packages to the stable release.
