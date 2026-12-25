# Aether Desk

An in-game desktop for Skyrim SE/AE that needs no DLL, and neither do its add-ons. One small JSON
file gives an add-on a Home tile and a side bar button. See [docs/ADDONS.md](docs/ADDONS.md).

![Aether Desk open in Skyrim](docs/images/first-run.png)

**Status: early test version.** The window, Home, side bar and add-on launching work in game.
[ROADMAP.md](ROADMAP.md) lists what is planned.

## Playing

- Requires [SKSE64](https://skse.silverlock.org/) and PapyrusUtil SE, nothing else.
- F10 opens and closes it. Esc and the Close button also close it.
- To change the key, edit `openKey` in `SKSE/Plugins/AetherDesk/settings.json` (DirectX scan code).

**If the game sent you here for the browser:** add-ons that open web pages need an optional Aether
Desk browser. It has not been released yet. It will be a separate download here.

## Building

`powershell -ExecutionPolicy Bypass -File build.ps1`

Needs the Creation Kit's Papyrus compiler, Spriggit with its .NET SDK, the SKSE and PapyrusUtil
script sources, and MTASC 1.15 for Windows unpacked into `tools/mtasc` (`mtasc-1.15-win.zip`,
sourceforge.net/projects/mtasc,
SHA-256 97094f110862b958bd146439808e8eee08be73c433c1c76916759624f59ed2a1).
The folder defaults at the top of `build.ps1` are for the author's PC; pass `-GameDir`, `-ModsDir` and
`-ToolsDir` for yours.

## Credits and license

Inspired by Degdatar's SkyOS. Aether Desk is written from scratch and contains no SkyOS code or art.
Licensed under [GPL-3.0](LICENSE).
