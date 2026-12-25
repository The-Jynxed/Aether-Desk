Scriptname AED_Import Hidden
{Reads logs copied from SkyRewrite and SkyCollection by tools\import (see docs\IMPORT.md).
Rows come in pages of up to 128. Every column of a page has the same length.}

string Function Root() Global
    Return "../AetherDesk/Imported/"
EndFunction

; The current character's file, or "" if there is none. kind is "journal" or "collection".
string Function File(string kind) Global
    string index = Root() + "index.json"
    If !JsonUtil.JsonExists(index)
        Return ""
    EndIf
    string[] names = JsonUtil.PathStringElements(index, ".names")
    string[] folders = JsonUtil.PathStringElements(index, ".folders")
    int i = names.Find(Game.GetPlayer().GetActorBase().GetName())
    If i < 0 || i >= folders.Length
        Return ""
    EndIf
    string found = Root() + folders[i] + "/" + kind + ".json"
    If !JsonUtil.JsonExists(found) || JsonUtil.GetPathIntValue(found, ".format") != 1
        Return ""
    EndIf
    Return found
EndFunction

int Function Count(string file) Global
    Return JsonUtil.GetPathIntValue(file, ".count")
EndFunction

int Function Pages(string file) Global
    Return (Count(file) + 127) / 128
EndFunction

; Journal text columns: kind, subject, detail, place, plugin, tag.
; Collection text columns: name, category, plugin, icon.
string[] Function Texts(string file, int page, string column) Global
    Return JsonUtil.PathStringElements(file, ".pages[" + page + "]." + column)
EndFunction

; Journal number columns: form, amount, type. Collection number columns: found, unique, form.
int[] Function Numbers(string file, int page, string column) Global
    Return JsonUtil.PathIntElements(file, ".pages[" + page + "]." + column)
EndFunction

; The in-game day of each journal entry.
float[] Function Days(string file, int page) Global
    Return JsonUtil.PathFloatElements(file, ".pages[" + page + "].day")
EndFunction

; The item, place or quest itself. None if its mod is gone or it was made in play, like a brewed potion.
Form Function Resolve(string plugin, int formID) Global
    If plugin == "" || formID == 0
        Return None
    EndIf
    Return Game.GetFormFromFile(formID, plugin)
EndFunction
