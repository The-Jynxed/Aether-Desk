Scriptname AED_PlayerAlias extends ReferenceAlias
{Tells AED_Core about every game load. No logic of its own.}

Event OnPlayerLoadGame()
    (GetOwningQuest() as AED_Core).Maintenance()
EndEvent
