Scriptname OAG_ArousalBridge Hidden
{
    OAfterglow - Soft integration bridge for OSL Aroused (OSLAroused.esp).
    Detects OSL Aroused dynamically at runtime without adding an ESP master
    dependency. If OSL Aroused is not installed, all calls are silent no-ops.
}

Bool Function IsOSLArousedInstalled() Global
    return Game.GetModByName("OSLAroused.esp") != 255
EndFunction

Float Function SafeGetArousal(Actor akActor, Bool abHasOSL) Global
    if !abHasOSL || !akActor
        return -1.0
    endif
    return OSLArousedNative.GetArousal(akActor)
EndFunction

; Applies subtle dynamic post-scene arousal adjustments based on resolved mood,
; comfort tier, preferred location bonus, and MCM strength multiplier.
Function ApplyAftermathArousal(Actor akActor, Int aiMood, Int aiComfortTier, Bool abPreferredLoc, Bool abHasOSL, Float afStrengthMult = 1.0) Global
    if !abHasOSL || !akActor || afStrengthMult <= 0.0
        return
    endif

    Float delta = 0.0
    if aiMood == OAG_Storage.MOOD_AFTERGLOW()
        ; Calm, content afterglow settles arousal gently (softer drop at Devoted tier)
        if aiComfortTier >= 4
            delta = -4.0
        else
            delta = -8.0
        endif
    elseif aiMood == OAG_Storage.MOOD_INVIGORATED()
        ; Passionate aftermath leaves a subtle energized warmth
        delta = 3.0
    elseif aiMood == OAG_Storage.MOOD_PLAYFUL()
        ; Playful mood keeps a light spark alive
        delta = 5.0
    elseif aiMood == OAG_Storage.MOOD_RESTLESS()
        ; Interrupted / no-climax encounter leaves lingering restlessness
        delta = 14.0
    endif

    if abPreferredLoc && aiMood != OAG_Storage.MOOD_RESTLESS()
        delta += 4.0
    endif

    delta *= afStrengthMult

    if delta != 0.0
        OSLArousedNative.ModifyArousal(akActor, delta)
    endif
EndFunction
