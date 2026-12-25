Scriptname AED_Core extends Quest
{Opens and closes the desktop. The window itself is Interface\aetherdesk\shell.swf, shown through
SKSE's custom menu. The game allows one custom menu at a time and other mods use it too, so this
script only ever closes a menu it opened itself.}

; Relative to Data\SKSE\Plugins\StorageUtilData\, which is where JsonUtil starts.
string Property SETTINGS_FILE = "../AetherDesk/settings.json" AutoReadOnly
string Property MENU_NAME = "CustomMenu" AutoReadOnly
string Property SHELL_SWF = "aetherdesk/shell" AutoReadOnly

; DirectX scan codes
int Property DEFAULT_OPEN_KEY = 68 AutoReadOnly ; F10
int Property KEY_ESCAPE = 1 AutoReadOnly

int _openKey = 0
int _pendingApp = -1
bool _isOurs = false

Event OnInit()
    Maintenance()
EndEvent

; Runs on first start and on every load.
Function Maintenance()
    _isOurs = false
    _pendingApp = -1
    Apps().Invalidate()
    UnregisterForAllKeys()
    _openKey = JsonUtil.GetPathIntValue(SETTINGS_FILE, ".openKey", DEFAULT_OPEN_KEY)
    RegisterForKey(_openKey)
    RegisterForMenu(MENU_NAME)
    RegisterForModEvent("AetherDesk_WindowReady", "OnWindowReady")
    RegisterForModEvent("AetherDesk_AppClicked", "OnAppClicked")
EndFunction

; Sent by the window once it has loaded and can receive data.
Event OnWindowReady(string eventName, string strArg, float numArg, Form sender)
    If _isOurs
        Apps().SendToWindow()
    EndIf
EndEvent

; Sent by the window when a Home tile or side bar button is clicked. The app starts once the
; window is gone, so it is free to open a menu of its own.
Event OnAppClicked(string eventName, string strArg, float numArg, Form sender)
    If _isOurs
        _pendingApp = numArg as int
        CloseDesk()
    EndIf
EndEvent

Event OnKeyDown(int keyCode)
    If _isOurs
        If keyCode == _openKey || keyCode == KEY_ESCAPE
            CloseDesk()
        EndIf
    ElseIf keyCode == _openKey
        OpenDesk()
    EndIf
EndEvent

Function OpenDesk()
    ; Not over another menu, and not while the player is typing.
    If Utility.IsInMenuMode() || UI.IsTextInputEnabled() || UI.IsMenuOpen(MENU_NAME)
        Return
    EndIf
    _isOurs = true
    RegisterForKey(KEY_ESCAPE)
    UI.OpenCustomMenu(SHELL_SWF)
EndFunction

Function CloseDesk()
    If _isOurs
        UI.CloseCustomMenu()
    EndIf
EndFunction

; Also runs when the window's own close button is used.
Event OnMenuClose(string menuName)
    If menuName == MENU_NAME && _isOurs
        _isOurs = false
        UnregisterForKey(KEY_ESCAPE)
        int app = _pendingApp
        _pendingApp = -1
        If app >= 0
            Apps().Launch(app)
        EndIf
    EndIf
EndEvent

; The add-on list is a second script on this same quest.
AED_Apps Function Apps()
    Quest me = Self
    Return me as AED_Apps
EndFunction
