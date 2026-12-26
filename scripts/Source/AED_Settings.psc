Scriptname AED_Settings extends Quest
{Settings pages. A page is the "settings" list in an add-on's JSON file (see docs\ADDONS.md). The
player's choices go in their own file, so updating an add-on never resets them.}

string Property MENU_NAME = "CustomMenu" AutoReadOnly
string Property VALUES_DIR = "../AetherDesk/Values/" AutoReadOnly
; Aether Desk's own page. The underscore keeps it apart from add-on file names.
string Property DESK_ID = "_AetherDesk" AutoReadOnly
string Property DESK_FILE = "../AetherDesk/Desk.json" AutoReadOnly

; Page 0 is Aether Desk itself, page n is add-on n - 1.
string Function PageFile(int page)
    If page == 0
        Return DESK_FILE
    EndIf
    Return Apps().FileOf(page - 1)
EndFunction

string Function PageId(int page)
    If page == 0
        Return DESK_ID
    EndIf
    Return Apps().IdOf(page - 1)
EndFunction

Function SendPage(int page)
    string file = PageFile(page)
    If file == ""
        Return
    EndIf
    string values = VALUES_DIR + PageId(page) + ".json"
    int count = JsonUtil.PathCount(file, ".settings")
    int i = 0
    While i < count
        string at = ".settings[" + i + "]"
        string kind = JsonUtil.GetPathStringValue(file, at + ".type")
        string[] options
        int optionCount = 0
        If kind == "list"
            options = JsonUtil.PathStringElements(file, at + ".options")
            optionCount = options.Length
        EndIf
        string[] row = Utility.CreateStringArray(8 + optionCount)
        row[0] = (page * 1000 + i) as string
        row[1] = kind
        row[2] = JsonUtil.GetPathStringValue(file, at + ".label")
        row[3] = JsonUtil.GetPathStringValue(file, at + ".help")
        row[4] = CurrentValue(file, values, at, kind)
        If kind == "number"
            row[5] = JsonUtil.GetPathFloatValue(file, at + ".min", 0.0) as string
            row[6] = JsonUtil.GetPathFloatValue(file, at + ".max", 100.0) as string
            row[7] = JsonUtil.GetPathFloatValue(file, at + ".step", 1.0) as string
        EndIf
        int o = 0
        While o < optionCount
            row[8 + o] = options[o]
            o += 1
        EndWhile
        UI.InvokeStringA(MENU_NAME, "_root.aedAddSetting", row)
        i += 1
    EndWhile
    UI.InvokeString(MENU_NAME, "_root.aedPageReady", page as string)
EndFunction

; What the player chose, or else the add-on's default. For a button, its text.
string Function CurrentValue(string file, string values, string at, string kind)
    string name = JsonUtil.GetPathStringValue(file, at + ".key")
    If kind == "switch" || kind == "list" || kind == "key"
        Return JsonUtil.GetIntValue(values, name, JsonUtil.GetPathIntValue(file, at + ".default")) as string
    ElseIf kind == "number"
        Return JsonUtil.GetFloatValue(values, name, JsonUtil.GetPathFloatValue(file, at + ".default")) as string
    ElseIf kind == "text"
        Return JsonUtil.GetStringValue(values, name, JsonUtil.GetPathStringValue(file, at + ".default"))
    ElseIf kind == "button"
        Return JsonUtil.GetPathStringValue(file, at + ".button", "Go")
    EndIf
    Return ""
EndFunction

; The window reports a changed setting, or a pressed button, as page * 1000 + place on the page.
Function Change(int id, string value)
    int page = id / 1000
    string file = PageFile(page)
    string at = ".settings[" + (id % 1000) + "]"
    If file == "" || !JsonUtil.CanResolvePath(file, at)
        Return
    EndIf
    string kind = JsonUtil.GetPathStringValue(file, at + ".type")
    If kind == "button"
        string eventName = JsonUtil.GetPathStringValue(file, at + ".event")
        If eventName != ""
            SendModEvent(eventName, JsonUtil.GetPathStringValue(file, at + ".argument"))
        EndIf
        Return
    EndIf

    string name = JsonUtil.GetPathStringValue(file, at + ".key")
    If name == ""
        Debug.Trace("[Aether Desk] " + file + " " + at + " has no key, so it can't be saved", 1)
        Return
    EndIf
    string values = VALUES_DIR + PageId(page) + ".json"
    If kind == "number"
        JsonUtil.SetFloatValue(values, name, value as float)
    ElseIf kind == "text"
        JsonUtil.SetStringValue(values, name, value)
    Else
        JsonUtil.SetIntValue(values, name, value as int)
    EndIf
    If !JsonUtil.Save(values)
        Debug.Trace("[Aether Desk] Could not save " + values, 1)
    EndIf
    If page == 0
        Core().ApplySettings()
    Else
        SendModEvent("AetherDesk_SettingChanged", PageId(page) + ":" + name, value as float)
    EndIf
EndFunction

; Aether Desk's own settings. "missing" must match the default in Desk.json.
int Function DeskInt(string name, int missing)
    Return JsonUtil.GetIntValue(VALUES_DIR + DESK_ID + ".json", name, missing)
EndFunction

float Function DeskFloat(string name, float missing)
    Return JsonUtil.GetFloatValue(VALUES_DIR + DESK_ID + ".json", name, missing)
EndFunction

AED_Apps Function Apps()
    Quest me = Self
    Return me as AED_Apps
EndFunction

AED_Core Function Core()
    Quest me = Self
    Return me as AED_Core
EndFunction
