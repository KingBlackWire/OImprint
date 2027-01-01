Scriptname MCM_ConfigBase extends SKI_ConfigBase Hidden
{Compile-time stub for MCM Helper. Never package .pex.}

Event OnSettingChange(String a_ID)
EndEvent

Event OnPageSelect(String a_page)
EndEvent

Event OnConfigOpen()
EndEvent

Event OnConfigClose()
EndEvent

Function RefreshMenu() Native
Int Function GetModSettingInt(String a_settingName) Native
Bool Function GetModSettingBool(String a_settingName) Native
Float Function GetModSettingFloat(String a_settingName) Native
String Function GetModSettingString(String a_settingName) Native

Function SetModSettingInt(String a_settingName, Int a_value) Native
Function SetModSettingBool(String a_settingName, Bool a_value) Native
Function SetModSettingFloat(String a_settingName, Float a_value) Native
Function SetModSettingString(String a_settingName, String a_value) Native
