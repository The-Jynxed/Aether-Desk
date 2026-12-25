<#
Copies the SkyRewrite journal and SkyCollection log out of your saves, for Aether Desk to read.
Your saves are only read, never changed.

  powershell -ExecutionPolicy Bypass -File Import-SkyOSLogs.ps1 -Saves "<saves folder>" -Out "<output folder>"

-Saves  the folder with your .skse files. With Mod Organizer: <profile>\saves
-Out    a new folder. Install what lands in it like a mod.
The newest save of each character that still has a log is used. See docs\IMPORT.md.
#>
param(
    [Parameter(Mandatory = $true)][string]$Saves,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;

public static class SkyOSLogs {
    const int Page = 128, EventSize = 630, StateEvent = 14;
    static readonly Encoding Utf8 = new UTF8Encoding(false);

    // SKSE writes four-letter tags as numbers, so they are backwards in the file.
    public static uint Tag(string s) { return (uint)(s[0] << 24 | s[1] << 16 | s[2] << 8 | s[3]); }

    // Returns one mod's record from an SKSE co-save, or null.
    public static byte[] Record(byte[] b, uint plugin, string type, uint version) {
        if (b.Length < 20 || Encoding.ASCII.GetString(b, 0, 4) != "SKSE") throw new InvalidDataException("not an SKSE save file");
        uint plugins = BitConverter.ToUInt32(b, 16); int o = 20;
        for (uint p = 0; p < plugins; p++) {
            uint sig = BitConverter.ToUInt32(b, o), records = BitConverter.ToUInt32(b, o + 4);
            int next = checked(o + 12 + (int)BitConverter.ToUInt32(b, o + 8)); int q = o + 12;
            if (sig == plugin) for (uint r = 0; r < records; r++) {
                int length = checked((int)BitConverter.ToUInt32(b, q + 8));
                if (BitConverter.ToUInt32(b, q) == Tag(type)) {
                    if (BitConverter.ToUInt32(b, q + 4) != version) throw new InvalidDataException(type + " version " + BitConverter.ToUInt32(b, q + 4) + " is not supported");
                    byte[] data = new byte[length]; Array.Copy(b, q + 12, data, 0, length); return data;
                }
                q += 12 + length;
            }
            o = next;
        }
        return null;
    }

    // The load order stored in the save: needed to tell which plugin a form really comes from.
    static Dictionary<uint, string> Plugins(byte[] save) {
        var map = new Dictionary<uint, string>(); byte[] d = Record(save, 0, "PLGN", 0);
        if (d == null) return map;
        int n = BitConverter.ToUInt16(d, 0), o = 2;
        for (int i = 0; i < n; i++) {
            uint key = (uint)d[o++] << 24;
            if (key == 0xFE000000) { key |= (uint)BitConverter.ToUInt16(d, o) << 12; o += 2; }
            int len = BitConverter.ToUInt16(d, o); o += 2;
            map[key] = Encoding.UTF8.GetString(d, o, len); o += len;
        }
        return map;
    }

    static void Origin(Dictionary<uint, string> plugins, uint id, ref string plugin, out int local) {
        if (id >> 24 == 0xFF) { plugin = ""; local = 0; return; }        // made during play, such as brewed potions
        bool light = id >> 24 == 0xFE;
        local = (int)(id & (light ? 0xFFFu : 0xFFFFFFu));
        string name; if (id != 0 && plugins.TryGetValue(id & (light ? 0xFFFFF000u : 0xFF000000u), out name)) plugin = name;
    }

    static string Kind(uint t) {
        switch (t) {
            case 1: return "death"; case 2: return "quest-stage"; case 3: return "travel"; case 4: return "item";
            case 5: return "echo"; case 6: return "bounty"; case 7: return "bounty-end"; case 10: return "theft";
            case 15: return "gift"; case 19: return "quest-done"; case 20: return "quest-start"; case 21: return "lockpick";
            case 22: return "consumed"; case 28: return "perk"; case 29: return "map-marker"; case 30: return "equipped";
            case 31: return "unequipped"; case 32: return "skill"; case 33: return "level"; case 34: return "book";
            case 35: return "ingredient-effect"; case 36: return "follower-joined"; case 37: return "follower-left";
            case 38: return "smithed"; case 39: return "tanned"; case 40: return "brewed"; case 41: return "enchanted";
            case 42: return "material"; case 43: return "cooked"; case 44: return "disenchanted"; case 45: return "brawl";
            default: return "other";
        }
    }

    static string Fixed(byte[] d, int o, int size) {
        int n = 0; while (n < size && d[o + n] != 0) n++; return Encoding.UTF8.GetString(d, o, n);
    }

    static string Quote(string s) {
        var b = new StringBuilder("\"");
        foreach (char c in s) {
            if (c == '"' || c == '\\') b.Append('\\').Append(c);
            else if (c < 32) b.Append("\\u").Append(((int)c).ToString("x4"));
            else b.Append(c);
        }
        return b.Append('"').ToString();
    }

    // Lists of up to 128 values, one per column, because scripts read whole lists far faster than single values.
    static string Json(string character, string source, string head, string[] columns, List<string[]> rows, string extra) {
        var b = new StringBuilder("{\n\"format\": 1,\n\"character\": " + Quote(character) + ",\n\"source\": " + Quote(source) + ",\n\"count\": " + rows.Count + ",\n" + head + "\"pages\": [");
        for (int p = 0; p < rows.Count; p += Page) {
            b.Append(p == 0 ? "\n{" : ",\n{");
            for (int c = 0; c < columns.Length; c++) {
                b.Append(c == 0 ? "\n" : ",\n").Append(Quote(columns[c])).Append(": [");
                for (int r = p; r < Math.Min(p + Page, rows.Count); r++) { if (r > p) b.Append(", "); b.Append(rows[r][c]); }
                b.Append("]");
            }
            b.Append("\n}");
        }
        return b.Append("\n]" + extra + "\n}\n").ToString();
    }

    public static string Convert(string file, string character, string folder) {
        byte[] save = File.ReadAllBytes(file); string source = Path.GetFileNameWithoutExtension(file);
        byte[] journal = Record(save, Tag("SKRW"), "EVNT", 5), log = Record(save, Tag("SKCL"), "SCAT", 2);
        var plugins = Plugins(save); var real = new Dictionary<string, KeyValuePair<string, int>>();
        Directory.CreateDirectory(folder); int events = 0, state = 0, items = 0, places = 0;

        if (journal != null) {
            uint n = BitConverter.ToUInt32(journal, 0);
            if (journal.Length != 4 + (long)n * EventSize) throw new InvalidDataException("the journal has an unexpected size");
            var rows = new List<string[]>();
            for (int i = 0, o = 4; i < n; i++, o += EventSize) {
                uint type = BitConverter.ToUInt32(journal, o), id = BitConverter.ToUInt32(journal, o + 8);
                string listed = Fixed(journal, o + 20, 64), plugin = listed; int local;
                Origin(plugins, id, ref plugin, out local);
                if (id != 0 && plugin != "") real[listed.ToLowerInvariant() + "|" + local] = new KeyValuePair<string, int>(plugin, local);
                if (type == StateEvent) { state++; continue; }              // SkyRewrite's own bookkeeping, not history
                rows.Add(new[] { Quote(Kind(type)), BitConverter.ToSingle(journal, o + 4).ToString("0.0####", CultureInfo.InvariantCulture),
                    Quote(Fixed(journal, o + 214, 128)), Quote(Fixed(journal, o + 342, 128)), Quote(Fixed(journal, o + 470, 64)),
                    Quote(plugin), local.ToString(), BitConverter.ToUInt16(journal, o + 212).ToString(), type.ToString(), Quote(Fixed(journal, o + 534, 96)) });
            }
            events = rows.Count;
            File.WriteAllText(Path.Combine(folder, "journal.json"), Json(character, source, "", new[] { "kind", "day", "subject", "detail", "place", "plugin", "form", "amount", "type", "tag" }, rows, ""), Utf8);
        }
        if (log != null) {
            var r = new BinaryReader(new MemoryStream(log)); var rows = new List<string[]>();
            Func<string> text = delegate { int len = r.ReadInt32(); byte[] t = r.ReadBytes(len); if (t.Length != len) throw new EndOfStreamException(); return Encoding.UTF8.GetString(t); };
            for (uint i = 0, n = r.ReadUInt32(); i < n; i++) {
                uint id = r.ReadUInt32(); ulong found = r.ReadUInt64(); byte unique = r.ReadByte();
                string plugin = text(), name = text(), category = text(), icon = text(); int local = (int)(id & 0xFFFFFF);
                if (id >> 24 == 0xFF) { plugin = ""; local = 0; }
                KeyValuePair<string, int> k; if (real.TryGetValue(plugin.ToLowerInvariant() + "|" + local, out k)) { plugin = k.Key; local = k.Value; }
                int at = icon.IndexOf("SkyCounterUI/Icons/"); icon = at < 0 ? "" : icon.Substring(at).Split('?')[0];
                rows.Add(new[] { Quote(name), Quote(category), Math.Min(found, int.MaxValue).ToString(), unique.ToString(), Quote(plugin), local.ToString(), Quote(icon) });
            }
            var place = new List<string>(); var from = new List<string>(); var form = new List<string>();
            for (uint i = 0, n = r.ReadUInt32(); i < n; i++) {
                int local = (int)(r.ReadUInt32() & 0xFFFFFF); string plugin = text(), name = text();
                KeyValuePair<string, int> k; if (real.TryGetValue(plugin.ToLowerInvariant() + "|" + local, out k)) { plugin = k.Key; local = k.Value; }
                place.Add(Quote(name)); from.Add(Quote(plugin)); form.Add(local.ToString());
            }
            if (r.BaseStream.Position != log.Length) throw new InvalidDataException("the collection log has an unexpected size");
            items = rows.Count; places = place.Count;
            File.WriteAllText(Path.Combine(folder, "collection.json"), Json(character, source, "", new[] { "name", "category", "found", "unique", "plugin", "form", "icon" }, rows,
                ",\n\"places\": {\n\"name\": [" + String.Join(", ", place) + "],\n\"plugin\": [" + String.Join(", ", from) + "],\n\"form\": [" + String.Join(", ", form) + "]\n}"), Utf8);
        }
        return events + " journal entries (" + state + " internal ones skipped), " + items + " items, " + places + " places";
    }
}
'@

if (-not (Test-Path -LiteralPath $Saves -PathType Container)) { throw "Folder not found: $Saves" }
$base = Join-Path $Out 'SKSE\Plugins\AetherDesk\Imported'
$done = @{}; $names = @(); $folders = @()
foreach ($file in Get-ChildItem -LiteralPath $Saves -Filter *.skse | Sort-Object LastWriteTime -Descending) {
    # Save25_ED2DF564_0_566565736861_... : the second part is the character's id, the fourth their name in hex.
    $part = $file.BaseName -split '_'
    if ($part.Count -lt 4 -or $part[3] -notmatch '^([0-9A-Fa-f]{2})+$' -or $done[$part[1]]) { continue }
    try {
        $bytes = [IO.File]::ReadAllBytes($file.FullName)
        if (-not [SkyOSLogs]::Record($bytes, [SkyOSLogs]::Tag('SKRW'), 'EVNT', 5) -and
            -not [SkyOSLogs]::Record($bytes, [SkyOSLogs]::Tag('SKCL'), 'SCAT', 2)) { continue }
        $raw = [byte[]]@(for ($i = 0; $i -lt $part[3].Length; $i += 2) { [Convert]::ToByte($part[3].Substring($i, 2), 16) })
        $name = [Text.Encoding]::UTF8.GetString($raw)
        $folder = ($name -replace '[^\p{L}\p{Nd} _-]', '_') + '-' + $part[1]
        $result = [SkyOSLogs]::Convert($file.FullName, $name, (Join-Path $base $folder))
    } catch { Write-Warning "$($file.Name): $($_.Exception.Message)"; continue }
    $done[$part[1]] = $true; $names += $name; $folders += $folder
    Write-Host "$name, from $($part[0]): $result"
}
if (-not $names) { Write-Host 'No SkyRewrite or SkyCollection logs found.'; return }
$index = @{ names = $names; folders = $folders } | ConvertTo-Json
[IO.File]::WriteAllText((Join-Path $base 'index.json'), $index, (New-Object Text.UTF8Encoding $false))
Write-Host "Saved to: $Out"
