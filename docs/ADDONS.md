# Making an add-on

An add-on is one JSON file in `Data/SKSE/Plugins/AetherDesk/Apps/`. No DLL and no ESP needed.

| Field | Meaning |
|---|---|
| `name` | Required. Shown on the tile and side bar button. |
| `description` | Text under the name on the Home tile. |
| `icon` | Reserved until the window supports icons. |
| `home` | `1` shows a Home tile (default), `0` hides it. |
| `sidebar` | `1` shows a side bar button (default), `0` hides it. |
| `event` | Mod event sent when it is clicked, after the window closes. |
| `argument` | Text sent with the event. |

To do something in game, a script listens for the event:

    RegisterForModEvent("MyMod_Open", "OnOpen")
    Event OnOpen(string eventName, string strArg, float numArg, Form sender)

For a web page, use `AetherDesk_OpenUrl` with the address as `argument`; no script needed. It will be
handled by the optional Aether Desk browser, a separate download that does not exist yet. Without it,
the player sees a message saying the browser is needed.
