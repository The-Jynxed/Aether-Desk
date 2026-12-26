# Making an add-on

An add-on is one JSON file in `Data/SKSE/Plugins/AetherDesk/Apps/`. No DLL and no ESP needed.

| Field | Meaning |
|---|---|
| `name` | Required. Shown on the tile and side bar button. |
| `description` | Text under the name on the Home tile. |
| `icon` | A built-in icon or your own picture, see below. Without one, the name's first letter is shown. |
| `home` | `1` shows a Home tile (default), `0` hides it. |
| `sidebar` | `1` shows a side bar button (default), `0` hides it. |
| `event` | Mod event sent when it is clicked, after the window closes. Leave it out and a click opens the add-on's settings page. |
| `argument` | Text sent with the event. |
| `settings` | A settings page, see below. |

## Icons

Built in: `bell`, `book`, `chest`, `gear`, `globe`, `map`, `person`, `potion`, `scroll`, `search`,
`star`, `sword`, `trophy`.

For your own, give a DDS picture's path inside `Data/Interface/`, such as `mymod/icon.dds`. Use a
square one.

## Doing something in game

A script listens for the event:

    RegisterForModEvent("MyMod_Open", "OnOpen")
    Event OnOpen(string eventName, string strArg, float numArg, Form sender)

For a web page, use `AetherDesk_OpenUrl` with the address as `argument`; no script needed. It will be
handled by the optional Aether Desk browser, a separate download that does not exist yet. Without it,
the player sees a message saying the browser is needed.

## Settings

`settings` is a list, shown in order. [SettingsDemo.json](../examples/SettingsDemo/SKSE/Plugins/AetherDesk/Apps/SettingsDemo.json)
has one of every type.

| `type` | Extra fields | Saved as |
|---|---|---|
| `heading` | | nothing |
| `switch` | | Int, `0` or `1` |
| `number` | `min`, `max`, `step` | Float |
| `text` | | String |
| `list` | `options` | Int, the option's place counting from 0 |
| `key` | | Int, the key code `RegisterForKey` uses |
| `button` | `button` (its text), `event`, `argument` | nothing, it sends the event |

Every type has a `label` and can have a `help` line. All but `heading` and `button` need a `key`, the
name the value is saved under, and can have a `default`.

Read a value with PapyrusUtil. The file has the same name as your add-on's file, and the last number is
used until the player changes the setting, so make it match your `default`:

    float size = JsonUtil.GetFloatValue("../AetherDesk/Values/MyMod.json", "size", 100.0)

To hear about changes at once, register for `AetherDesk_SettingChanged`. `strArg` is `MyMod:size`, and
`numArg` is the new value (0 for text).

Settings are shared by all characters. Skyrim can change capital letters in any text. Labels and help
lines always get a capital first letter.
