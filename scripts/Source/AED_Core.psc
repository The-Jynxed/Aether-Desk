Scriptname AED_Core extends Quest
{Opens and closes the desktop. The window itself is Interface\aetherdesk\shell.swf, shown through
SKSE's custom menu. The game allows one custom menu at a time and other mods use it too, so this
script only ever closes a menu it opened itself.}

string Property MENU_NAME = "CustomMenu" AutoReadOnly
string Property SHELL_SWF = "aetherdesk/shell" AutoReadOnly

; DirectX scan codes
int Property DEFAULT_OPEN_KEY = 66 AutoReadOnly ; F8
int Property KEY_ESCAPE = 1 AutoReadOnly

int _openKey = 0
int _pendingApp = -1
bool _isOurs = false
bool _capturing = false

Event OnInit()
    Maintenance()
EndEvent

; Runs on first start and on every load.
Function Maintenance()
    _isOurs = false
    _capturing = false
    _pendingApp = -1
    Apps().Invalidate()
    UnregisterForAllKeys()
    _openKey = 0
    ApplySettings()
    RegisterForMenu(MENU_NAME)
    RegisterForModEvent("AetherDesk_WindowReady", "OnWindowReady")
    RegisterForModEvent("AetherDesk_AppClicked", "OnAppClicked")
    RegisterForModEvent("AetherDesk_PageWanted", "OnPageWanted")
    RegisterForModEvent("AetherDesk_SettingSet", "OnSettingSet")
    RegisterForModEvent("AetherDesk_KeyCapture", "OnKeyCapture")
EndFunction

; Uses Aether Desk's own settings: on every load, and when one is changed.
Function ApplySettings()
    int newKey = Settings().DeskInt("openKey", DEFAULT_OPEN_KEY)
    If newKey != _openKey
        If _openKey > 0
            UnregisterForKey(_openKey)
        EndIf
        _openKey = newKey
        RegisterForKey(_openKey)
    EndIf
    If _isOurs
        UI.InvokeFloat(MENU_NAME, "_root.aedSetBackground", Settings().DeskFloat("background", 100.0))
    EndIf
EndFunction

; Sent by the window once it has loaded and can receive data.
Event OnWindowReady(string eventName, string strArg, float numArg, Form sender)
    If _isOurs
        ApplySettings()
        Apps().SendToWindow()
    EndIf
EndEvent

Event OnPageWanted(string eventName, string strArg, float numArg, Form sender)
    If _isOurs
        Settings().SendPage(numArg as int)
    EndIf
EndEvent

Event OnSettingSet(string eventName, string strArg, float numArg, Form sender)
    Settings().Change(numArg as int, strArg)
EndEvent

; 1 while the window waits for a new hotkey, so that key press does nothing else.
Event OnKeyCapture(string eventName, string strArg, float numArg, Form sender)
    If numArg == 0.0
        ; The captured press also arrives here as a normal key press. Let it go by first.
        Utility.WaitMenuMode(0.3)
    EndIf
    _capturing = numArg != 0.0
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
    If _isOurs && _capturing
        Return
    ElseIf _isOurs && UI.IsTextInputEnabled()
        ; Typing in the window, where Esc only ends the typing.
        If keyCode == KEY_ESCAPE
            UI.Invoke(MENU_NAME, "_root.aedStopTyping")
        EndIf
    ElseIf _isOurs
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
        _capturing = false
        UnregisterForKey(KEY_ESCAPE)
        int app = _pendingApp
        _pendingApp = -1
        If app >= 0
            Apps().Launch(app)
        EndIf
    EndIf
EndEvent

; The add-on list and the settings pages are separate scripts on this same quest.
AED_Apps Function Apps()
    Quest me = Self
    Return me as AED_Apps
EndFunction

AED_Settings Function Settings()
    Quest me = Self
    Return me as AED_Settings
EndFunction
