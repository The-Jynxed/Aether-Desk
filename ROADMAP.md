# Roadmap

Goal: the ideas behind SkyOS and its apps, rebuilt from scratch with scripts and Flash only.
Rules: SKSE and PapyrusUtil are the only requirements, no DLL in the core or any add-on, and every
add-on gets a Home tile and a side bar button. No SkyOS code or art is reused. Names are placeholders.

The feature lists come from each mod's own guide (version 1.0.0). The "without a DLL" notes are
expectations, not tested results, unless marked done.

## Core (SkyOS)

- [x] Window, Home tiles, side bar, hotkey, add-ons from one JSON file
- [x] Solid background, adjustable in the settings
- [x] Add-on icons: 13 built in, or the add-on's own DDS picture
- [ ] App list with search
- [x] Settings pages for add-ons (SkyViewer): switch, number, text, list, hotkey and action button
- [ ] A way to clear an add-on's hotkey, and a warning when a key is already used
- [ ] Documents (SkyDocuments): text and Markdown should be possible. PDF and HTML need the browser.
- [ ] Themes (SkyOS has five), fonts, text colour
- [ ] Controller support

## Add-ons to remake

| Original | What it does | Without a DLL |
|---|---|---|
| SkyCounter UI | Pickup and new-location notices: 4 layouts, 4 colour themes, position, size, duration, quantity, category, plugin name. Also makes item icons and location screenshots. | Notices look possible. Rendered item icons and automatic screenshots probably are not; use drawn category icons. |
| SkyCollection | Per-save log of items and places found. Categories, search, plugin and rarity filters, counts, sorting, reset. | Looks possible with script events and saved data. Very large lists need a speed test. |
| SkyAchievements | Achievements with unlock notices, lifetime records, completed quests, items and places found. | Looks possible for anything in Skyrim's own statistics. Some need the journal or collection. |
| SkyRewrite | Per-save journal of kills, theft, gold, crafting, quests, skills, books and more, with filters. "Local Echo" consequences on revisiting a place: notices, temporary bounties, guards. | A smaller journal looks possible. Working out exactly how an item changed hands is harder from scripts. |
| SkySearch | Searches all loaded records by name, FormID, type and plugin. Adds or spawns items, teaches spells, teleports, changes quests. | Hardest. Actions on a known FormID look possible; searching every record by name may be too slow in scripts. |
| SkyrimNet Dashboard Launcher | Opens SkyrimNet's dashboard page. | Tile done (`examples/`). Showing the page needs the optional browser. |

SkyOS's guides also mention two more apps. We have not seen either one, so check them before planning:

- **SkyMissions**: character dashboard, random missions, SkyPoints and SkyStore, factions, properties,
  name cards, mission-complete notice.
- **SkyMonitor**: named in the guides, not described there.

## Suggested order

1. Done: core settings pages, icons and background, because every add-on uses them
2. Pickup notices, then the collection log
3. Journal, then achievements, which can read from both
4. Search, after a speed test decides what is realistic

## Old SkyOS logs

- [x] Copy SkyRewrite journals and SkyCollection logs out of saves ([docs/IMPORT.md](docs/IMPORT.md))
- [ ] Test the script that reads them (`AED_Import.psc`) in game; so far it only compiles
- [ ] Show them in our journal and collection screens, merged with new entries

## Optional browser

The one planned exception to the no-DLL rule. A separate download from this repository, never required
by the core.
