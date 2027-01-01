Scriptname SKI_ConfigBase extends SKI_QuestBase Hidden
{Compile-time stub for SkyUI. Never package .pex.}

String Property ModName Auto
String[] Property Pages Auto

Event OnConfigInit()
EndEvent

Event OnVersionUpdate(Int aVersion)
EndEvent

Int Function GetVersion()
    return 1
EndFunction

Bool Function ShowMessage(String a_message, Bool a_withCancel = true, String a_acceptLabel = "$Accept", String a_cancelLabel = "$Cancel")
    return false
EndFunction
