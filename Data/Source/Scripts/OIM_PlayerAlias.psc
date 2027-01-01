Scriptname OIM_PlayerAlias extends ReferenceAlias
{
    OImprint - Player ReferenceAlias listener.
    Ensures OStim ModEvents and soft integrations refresh cleanly on every
    save load without requiring polling or background loops.
}

OIM_Controller Property Controller Auto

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
