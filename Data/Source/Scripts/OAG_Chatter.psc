Scriptname OAG_Chatter Hidden
{
    OAfterglow - Subtle, understated third-person immersion observations.
    Requires zero voice files and fires at most once per completed encounter
    when OAG_EnableMessages is enabled (default = 1).
}

String Function GetMoodName(Int aiMood) Global
    if aiMood == OAG_Storage.MOOD_AFTERGLOW()
        return "Afterglow"
    elseif aiMood == OAG_Storage.MOOD_INVIGORATED()
        return "Invigorated"
    elseif aiMood == OAG_Storage.MOOD_PLAYFUL()
        return "Playful"
    elseif aiMood == OAG_Storage.MOOD_RESTLESS()
        return "Restless"
    endif
    return "Neutral"
EndFunction

String Function GetComfortTierName(Int aiTier) Global
    if aiTier >= 4
        return "Devoted"
    elseif aiTier == 3
        return "Intimate"
    elseif aiTier == 2
        return "Comfortable"
    elseif aiTier == 1
        return "Acquainted"
    endif
    return "Unfamiliar"
EndFunction

String Function PickLine(String asA, String asB, String asC) Global
    Int roll = Utility.RandomInt(0, 2)
    if roll == 0
        return asA
    elseif roll == 1
        return asB
    endif
    return asC
EndFunction

Function ShowAftermathNote(Actor akNPC, Int aiMood, Int aiComfortTier, String asLocCat, Bool abPreferredLoc, Bool abTierUp, Bool abRecent) Global
    if !akNPC
        return
    endif

    String npcName = akNPC.GetDisplayName()
    if npcName == ""
        ActorBase npcBase = akNPC.GetActorBase()
        if npcBase
            npcName = npcBase.GetName()
        endif
    endif
    if npcName == ""
        npcName = "Your companion"
    endif

    String line = ""

    if aiMood == OAG_Storage.MOOD_RESTLESS()
        if aiComfortTier >= 3
            line = PickLine( \
                npcName + " lets out a quiet sigh, glancing back at you with unfinished intent.", \
                npcName + " catches their breath, lingering close as if hoping you aren't done yet.", \
                npcName + " adjusts their gear slowly, a restless spark still in their eyes.")
        else
            line = PickLine( \
                npcName + " looks faintly restless as the moment ends too soon.", \
                npcName + " exhales softly, tension still lingering in their shoulders.", \
                npcName + " pauses for a beat, clearly not quite ready to move on.")
        endif
    elseif abPreferredLoc
        if asLocCat == "Inn"
            line = PickLine( \
                npcName + " seems thoroughly at ease in the warmth of the inn.", \
                npcName + " lingers a moment longer by the hearth, smiling quietly.", \
                npcName + " clearly enjoys sharing a quiet room away from the road.")
        elseif asLocCat == "Home"
            line = PickLine( \
                npcName + " settles in with an unhurried warmth, completely at home beside you.", \
                npcName + " looks deeply content in the quiet comfort of home.", \
                npcName + " stretches lazily, wearing a soft, unguarded smile.")
        elseif asLocCat == "Wilderness"
            line = PickLine( \
                npcName + " takes a deep breath of the open air, energized and smiling.", \
                npcName + " glances across the horizon with a bold, invigorated grin.", \
                npcName + " seems alive out under the open sky beside you.")
        elseif asLocCat == "Bathhouse"
            line = PickLine( \
                npcName + " looks wonderfully relaxed in the lingering warmth of the water.", \
                npcName + " exhales softly, every trace of road-weariness melted away.", \
                npcName + " lingers near the water's edge with a serene smile.")
        else
            line = PickLine( \
                npcName + " looks remarkably in their element right here with you.", \
                npcName + " shares a knowing look — this setting clearly suits them.", \
                npcName + " seems unusually comfortable and energized here.")
        endif
    elseif aiMood == OAG_Storage.MOOD_AFTERGLOW()
        if aiComfortTier >= 3
            line = PickLine( \
                npcName + " rests a hand briefly on your arm, radiating quiet warmth.", \
                npcName + " offers you a soft, unhurried smile before readying for the road.", \
                npcName + " looks peacefully content, staying an extra step closer than usual.")
        else
            line = PickLine( \
                npcName + " seems noticeably more relaxed and at ease around you.", \
                npcName + " shares a warm, unhurried glance as the moment settles.", \
                npcName + " takes a calm breath, a gentle ease replacing their usual guard.")
        endif
    elseif aiMood == OAG_Storage.MOOD_INVIGORATED()
        if aiComfortTier >= 3
            line = PickLine( \
                npcName + " checks their weapon with a fierce, confident grin.", \
                npcName + " looks thoroughly fired up and ready to take on anything ahead.", \
                npcName + " meets your eyes with sharp, invigorated focus.")
        else
            line = PickLine( \
                npcName + " rolls their shoulders, looking freshly energized.", \
                npcName + " seems steady and sharp, adrenaline humming beneath the surface.", \
                npcName + " steps forward with renewed vigor.")
        endif
    elseif aiMood == OAG_Storage.MOOD_PLAYFUL()
        if abRecent
            line = PickLine( \
                npcName + " gives you an amused sideways glance — twice in one day, after all.", \
                npcName + " chuckles softly, clearly enjoying your company today.", \
                npcName + " wears a teasing smile as you gather yourselves again.")
        else
            line = PickLine( \
                npcName + " flashes a light, teasing smile that lifts the mood.", \
                npcName + " looks noticeably lighter on their feet, humming quietly.", \
                npcName + " catches your eye with playful warmth.")
        endif
    endif

    if line != ""
        Debug.Notification(line)
    endif

    if abTierUp
        Debug.Notification(npcName + " now feels " + GetComfortTierName(aiComfortTier) + " with you.")
    endif
EndFunction
