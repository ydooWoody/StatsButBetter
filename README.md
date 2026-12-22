# StatsButBetter

Openplanet statistics for TrackMania² and Trackmania Turbo. Download the package for your game from [Releases](https://github.com/ydooWoody/StatsButBetter/releases/latest).

| Game | Package | Install folder |
| --- | --- | --- |
| TrackMania² / ManiaPlanet 4 | StatsButBetter.op | %USERPROFILE%\Openplanet4\Plugins |
| Trackmania Turbo | StatsButBetter-Turbo.op | %USERPROFILE%\OpenplanetTurbo\Plugins |

Close the game, copy the matching file into its folder, then restart. Keep only one copy of the plugin in each profile.

The TM2 build reads the active saved profile for per-map history. Filter records by title pack, environment or activity, and compare driving time, editing time, resets and finishes. It also corrects long playtime totals in the game statistics screen.

The Turbo build shows campaign personal bests, targets and achievement counters.

## Packaging

The two games have independent versions. To build a package, ZIP the contents of TM2 or Turbo with info.toml at the archive root and use the corresponding .op filename above. Attach both packages to each stable release.
