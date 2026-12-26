Scriptname AED_Apps extends Quest
{Finds add-ons and tells the window about them. An add-on is one JSON file in
Data\SKSE\Plugins\AetherDesk\Apps\ (see docs\ADDONS.md). It never needs a DLL or a plugin.}

string Property MENU_NAME = "CustomMenu" AutoReadOnly
string Property APPS_DIR = "data/skse/plugins/AetherDesk/Apps" AutoReadOnly
; The same folder, seen from where JsonUtil starts.
string Property APPS_JSON = "../AetherDesk/Apps/" AutoReadOnly
int Property MAX_APPS = 128 AutoReadOnly
string Property BROWSER_LINK = "github.com/The-Jynxed/Aether-Desk" AutoReadOnly

string[] _files
int _count = 0
bool _loaded = false

; Rereads the add-on files the next time the window opens.
Function Invalidate()
    _loaded = false
EndFunction

Function Refresh()
    _files = Utility.CreateStringArray(MAX_APPS)
    _count = 0
    string[] found = MiscUtil.FilesInFolder(APPS_DIR, ".json")
    int i = 0
    While i < found.Length && _count < MAX_APPS
        string file = APPS_JSON + found[i]
        If !JsonUtil.Load(file) || !JsonUtil.IsGood(file)
            Debug.Trace("[Aether Desk] Skipped " + found[i] + ": " + JsonUtil.GetErrors(file), 1)
        ElseIf JsonUtil.GetPathStringValue(file, ".name") == ""
            Debug.Trace("[Aether Desk] Skipped " + found[i] + ": it has no name", 1)
        Else
            _files[_count] = file
            _count += 1
        EndIf
        i += 1
    EndWhile
    _loaded = true
    Debug.Trace("[Aether Desk] " + _count + " add-on(s) found")
EndFunction

string Function FileOf(int index)
    If index < 0 || index >= _count
        Return ""
    EndIf
    Return _files[index]
EndFunction

; The add-on's file name without the folder or ".json".
string Function IdOf(int index)
    string file = FileOf(index)
    int start = StringUtil.GetLength(APPS_JSON)
    Return StringUtil.Substring(file, start, StringUtil.GetLength(file) - start - 5)
EndFunction

; Sends every add-on to the window, which draws the tiles and side bar buttons.
Function SendToWindow()
    If !_loaded
        Refresh()
    EndIf
    UI.Invoke(MENU_NAME, "_root.aedClearApps")
    int i = 0
    While i < _count
        string file = _files[i]
        string[] app = new string[8]
        app[0] = i as string
        app[1] = JsonUtil.GetPathStringValue(file, ".name")
        app[2] = JsonUtil.GetPathStringValue(file, ".description")
        app[3] = JsonUtil.GetPathStringValue(file, ".icon")
        ; Both are on unless the add-on says 0.
        app[4] = JsonUtil.GetPathIntValue(file, ".home", 1) as string
        app[5] = JsonUtil.GetPathIntValue(file, ".sidebar", 1) as string
        app[6] = ((JsonUtil.PathCount(file, ".settings") > 0) as int) as string
        app[7] = ((JsonUtil.GetPathStringValue(file, ".event") != "") as int) as string
        UI.InvokeStringA(MENU_NAME, "_root.aedAddApp", app)
        i += 1
    EndWhile
    UI.Invoke(MENU_NAME, "_root.aedAppsReady")
EndFunction

; Tells the add-on's own script that it was clicked. Call this after the window has closed.
Function Launch(int index)
    If index < 0 || index >= _count
        Return
    EndIf
    string file = _files[index]
    string eventName = JsonUtil.GetPathStringValue(file, ".event")
    If eventName == ""
        Debug.Trace("[Aether Desk] " + file + " has no event, so clicking it does nothing", 1)
        Return
    EndIf
    If eventName == "AetherDesk_OpenUrl" && SKSE.GetPluginVersion("AetherDeskBrowser") < 0
        Debug.MessageBox("This add-on opens a web page, which needs the optional Aether Desk browser.\n\nGet it at:\n" + BROWSER_LINK)
        Return
    EndIf
    SendModEvent(eventName, JsonUtil.GetPathStringValue(file, ".argument"))
EndFunction
