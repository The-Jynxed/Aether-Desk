# Bringing over SkyRewrite and SkyCollection logs

Both mods keep their logs inside the `.skse` file next to each save. `tools/import/Import-SkyOSLogs.ps1`
copies them into files Aether Desk can read. It never changes a save, and SkyOS does not need to be
installed. Aether Desk has no journal or collection screen yet, so there is nothing to see in game so far.

    powershell -ExecutionPolicy Bypass -File Import-SkyOSLogs.ps1 -Saves "<saves folder>" -Out "<new folder>"

It uses the newest save of each character that still has a log. Install the output folder like a mod.
Do this before saving over your old saves: SKSE drops a removed mod's log the next time you save.

- **Copied:** journal entries, collected items with counts, discovered places.
- **Skipped:** SkyRewrite's internal bookkeeping. Pictures stay where SkyCounter UI put them.
- **Corrected:** entries that name the last mod to edit an item instead of the one it came from.
- Reads SkyRewrite journal version 5 and SkyCollection log version 2 (both mods' 1.0.0 releases).

For scripts: `AED_Import.psc`.
