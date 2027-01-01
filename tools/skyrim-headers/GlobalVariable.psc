Scriptname GlobalVariable extends Form Hidden

Float Function GetValue() Native
Function SetValue(Float afValue) Native

Int Function GetValueInt()
    return GetValue() as Int
EndFunction

Function SetValueInt(Int aiValue)
    SetValue(aiValue as Float)
EndFunction
