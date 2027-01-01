Scriptname OIM_MoodEffectScript extends ActiveMagicEffect
{
    OImprint - Zero-polling Mood Faction expiration hook.
    Attached only to temporary NPC aftermath mood MagicEffects.
    When Skyrim's engine finishes the timed buff, this resets OIM_MoodFaction
    back to rank 0 (Neutral) — no background timers or OnUpdate loops needed.
}

Faction Property OIM_MoodFaction Auto
Int Property ExpectedMoodRank = 0 Auto

Event OnEffectStart(Actor akTarget, Actor akCaster)
    if akTarget && OIM_MoodFaction && ExpectedMoodRank > 0
        akTarget.SetFactionRank(OIM_MoodFaction, ExpectedMoodRank)
    endif
EndEvent

Event OnEffectFinish(Actor akTarget, Actor akCaster)
    if akTarget && OIM_MoodFaction
        ; Only clear if the NPC hasn't already transitioned to a newer mood
        if ExpectedMoodRank <= 0 || akTarget.GetFactionRank(OIM_MoodFaction) == ExpectedMoodRank
            akTarget.SetFactionRank(OIM_MoodFaction, 0)
        endif
    endif
EndEvent
