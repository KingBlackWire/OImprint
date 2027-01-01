Scriptname OAG_PlayerAlias extends ReferenceAlias
{
    OAfterglow - Player ReferenceAlias listener.
    Ensures OStim ModEvents and soft integrations refresh cleanly on every
    save load without requiring polling or background loops.
}

OAG_Controller Property Controller Auto

Event OnInit()
    if Controller
        Controller.Maintenance()
    endif
EndEvent

Event OnPlayerLoadGame()
    if Controller
        Controller.Maintenance()
    endif
EndEvent
