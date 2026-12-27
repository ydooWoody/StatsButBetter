# Unified release checks

The offline suite models Openplanet game flags and selected AngelScript routines in JavaScript. It cannot verify the native compiler, plugin loader or UI. Use exactly the same built ZIP and SHA-256 in both live sessions.

## Before testing

1. Record the old plugin filenames, enabled state, version and any source installs in the target Openplanet Plugins folder. Keep backups outside Plugins. Do not copy or inspect game profiles. Never interrupt active play.
2. When the game is closed, preview the installer. Resolve source folders and renamed duplicate copies manually. A Turbo source checkout called StatsButBetterTurbo must be parked outside Plugins first. Run the reviewed install for one game at a time and confirm a single StatsButBetter.op. Keep disabled plugins disabled when migrating. Neither previous build declares saved plugin settings. TM2 history remains in the game save.
3. Start normally. Verify Openplanet compiles StatsButBetter 1.5.0 with no script errors or permission changes. Check the plugin list for one enabled instance. If compilation fails, capture the relevant script line only, restore the original install when closed and stop the rollout.

## ManiaPlanet 4

- Enter a TM2 title. Open Profile → Statistics. Check total, maximum and average values, including totals above 596 hours. Open Map History and compare map counts, driving time, editing, resets and finishes with the same saved data before upgrade.
- Search A03, choose an environment and activity, sort by resets, change page, reset and reload. Confirm the prior view survives a failed reload if a safe fixture exists. Return to Statistics, then leave the page. Check that the overlay disappears outside Statistics and that the Turbo menu is absent.
- Reload only this plugin with Openplanet and ensure the corrected labels and Map History button each appear once. Confirm the native labels return on unload. Do not edit the profile or trigger a save for testing.

## Turbo

- Confirm exactly one Plugins → StatsButBetter menu entry. Check the pre-board message, then open the solo board. Compare all 200 PC references with the offline fixture. Spot-check 002, 026, 058, 086 (43.018), 127 (46.802) and 163 in game. Check 200/200 on a completed save if available.
- Toggle RTM and STM. Verify signed PB minus target, ties, missing PBs and ascending positive gaps. On a completed board use the synthetic misses in the tests. Check environment filters, Breakdown, VR regular targets, refresh and closing/reopening.
- Check Career's 41 cells including four raw distances. Confirm zero and unavailable counters remain distinct. Confirm no stale snapshot after closing. Verify no file access or data sharing from the Turbo implementation.
- When closed, repeat migration and verify no second plugin, loss of settings or new backups. Verify rollback on a disposable install before release.

## slopMarket coordination

Run `node tests/catalog.cjs ../slopMarket` with a trusted checkout. This tests the proposed [single catalog row](tests/catalog-row.json) in memory. Keep both game headings in SLOPMARKET.md.

After approval and both smoke tests, publish only StatsButBetter.op with the release tag matching the manifest version. Verify the public latest release, exact asset URL, digest and version before switching the catalogs. A premature switch can offer a TM2-only archive to Turbo. In a separate coordinated slopMarket change, replace both rows in CatalogV2.json and Catalog.json with the proposed row. Update bundled page text if needed. Both games read the version from the tag. Remove the old Turbo ID and title-based version extraction.

Check fresh and cached clients. The previous Turbo catalog cannot find the unified asset. Refresh the catalog and release information first. Verify the advertised version is at least 1.5.0 before installation in Turbo. A legacy ZIP or source folder must block installation as a conflicting build until the user moves it outside Plugins. The market cannot rename an old plugin ID automatically. Verify clean install, update and no repeat offer in each game. If rolling back to a split release, restore the split catalogs before changing latest.
