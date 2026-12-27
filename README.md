# StatsButBetter

One **StatsButBetter.op** supports TrackMania² on ManiaPlanet 4 and Trackmania Turbo. The first unified version is 1.5.0. Older releases have separate downloads. Use the package that matches your game if you install an older release.

## Installation

Close the target game first. Keep one copy in each Openplanet installation.

| Game | Destination |
| --- | --- |
| TrackMania² | `%USERPROFILE%\Openplanet4\Plugins\StatsButBetter.op` |
| Turbo | `%USERPROFILE%\OpenplanetTurbo\Plugins\StatsButBetter.op` |

Move old StatsButBetter packages and development folders outside that game's Plugins folder before copying the new file. In Turbo this includes **StatsButBetter-Turbo.op**, **StatsButBetterTurbo** and local test copies. Keep backups outside Plugins. If the old Turbo ID was disabled, defer installing the new ID until you want it enabled. Openplanet can treat it as a new plugin. Leave game saves, Openplanet settings and storage alone. To roll back, close the game, move the new package out and restore the original files under their original names.

### Updating through slopMarket

TM2 can update in place. In Turbo, close the game and move the old split package outside Plugins first. Reopen the game, use **Check now** and confirm version 1.5.0 or newer before installing. If slopMarket shows **Other build**, close the game and move the conflicting copy outside Plugins. A cached split catalog may still look for the old filename.

### Optional installer

An optional PowerShell 7 helper for this checkout previews the operation by default. Build first or supply the verified package path with `-Package`. Add `-Apply` only after reviewing the preview. It backs up recognized ZIPs, refuses source folders and unknown copies, and restores the previous ZIPs if the replacement fails.

```powershell
pwsh -File install.ps1 -Game Turbo
pwsh -File install.ps1 -Game TM2
```

## TrackMania²

Open **Profile → Statistics → Map History**. Filter by title pack, environment or activity. Search for a map or author and compare driving, editing, resets and finishes. The plugin corrects long playtime totals on the Statistics page. Map History reads the active saved ManiaPlanet profile locally, read-only, when requested.

## Turbo

Open the solo campaign board and choose **Plugins → StatsButBetter**. Switch between regular Trackmaster (RTM) and Super Trackmaster (STM). Closest first shows the smallest positive PB gaps. The [Turbo Center reference](https://docs.google.com/spreadsheets/d/1NgkSbAMPm3VcLhXi1Z5oLPQQ8vCjcCSI2S_U_lTOkPA/edit#gid=193237318) is bundled offline with PC 086 at 43.018. Target comparisons can differ from awarded medals. VR uses RTM.

Breakdown groups times by environment and series. Career includes 41 local achievement counters, including raw distance by environment. A dash means the counter was unavailable. Zero means Turbo returned zero. Turbo uses the game APIs and never opens a saved profile. See [Turbo data and limitations](Turbo-Testing.md).

## Build and verify

Use PowerShell 7, Node.js and a ZIP-capable tar. The build produces `releases/unified/StatsButBetter.op` from one root manifest with fixed entry order, timestamps and LF line endings. The archive contains both implementations guarded by `MP4` and `TURBO`. Only the matching implementation contributes entry points.

```powershell
pwsh -File build.ps1
node tests/packages.cjs
node tests/context-fixture.cjs
node tests/lzo-fixture.cjs
pwsh -File tests/migration.ps1
```

The package check runs the TM2, Turbo and Super target suites against the archive. The fixtures use synthetic data. [Live validation and catalog rollout](Validation.md) are separate release checks.
