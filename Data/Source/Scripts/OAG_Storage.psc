Scriptname OAG_Storage Hidden
{
    OAfterglow - SKSE Cosave Storage Manager (PapyrusUtil / StorageUtil).
    All persistent per-NPC memory and transient thread snapshots live in
    the SKSE cosave under the strict "OAG_" prefix - zero .ess script bloat.
}

; =============================================================================
; CONSTANTS (Mood IDs, Comfort Tiers, Location Categories)
; =============================================================================

Int Function MOOD_NEUTRAL() Global
    return 0
EndFunction

Int Function MOOD_AFTERGLOW() Global
    return 1
EndFunction

Int Function MOOD_INVIGORATED() Global
    return 2
EndFunction

Int Function MOOD_PLAYFUL() Global
    return 3
EndFunction

Int Function MOOD_RESTLESS() Global
    return 4
EndFunction

; =============================================================================
; PERSISTENT PER-NPC MEMORY
; =============================================================================

Function RegisterTrackedNPC(Actor akNPC) Global
    if !akNPC
        return
    endif
    StorageUtil.FormListAdd(None, "OAG_TrackedNPCs", akNPC, false)
EndFunction

Int Function GetTotalEncounters(Actor akNPC) Global
    if !akNPC
        return 0
    endif
    return StorageUtil.GetIntValue(akNPC, "OAG_TotalEncounters", 0)
EndFunction

Int Function IncrementEncounters(Actor akNPC) Global
    if !akNPC
        return 0
    endif
    RegisterTrackedNPC(akNPC)
    return StorageUtil.AdjustIntValue(akNPC, "OAG_TotalEncounters", 1)
EndFunction

Float Function GetLastTimestamp(Actor akNPC) Global
    if !akNPC
        return 0.0
    endif
    return StorageUtil.GetFloatValue(akNPC, "OAG_LastTimestamp", 0.0)
EndFunction

Float Function GetDaysSinceLastEncounter(Actor akNPC) Global
    Float lastTime = GetLastTimestamp(akNPC)
    if lastTime <= 0.0
        return -1.0
    endif
    Float delta = Utility.GetCurrentGameTime() - lastTime
    if delta < 0.0
        return 0.0
    endif
    return delta
EndFunction

Bool Function WasRecentEncounter(Actor akNPC, Float afHoursWindow = 24.0) Global
    Float days = GetDaysSinceLastEncounter(akNPC)
    if days < 0.0
        return false
    endif
    return (days * 24.0) <= afHoursWindow
EndFunction

Float Function GetRawComfortScore(Actor akNPC) Global
    if !akNPC
        return 0.0
    endif
    return StorageUtil.GetFloatValue(akNPC, "OAG_ComfortScore", 0.0)
EndFunction

; Lazily applies gentle decay if > graceDays in-game days passed since last encounter.
; Never uses background polling loops.
Float Function GetEffectiveComfortScore(Actor akNPC, Bool abEnableDecay = true, Float afGraceDays = 14.0) Global
    if !akNPC
        return 0.0
    endif
    Float score = GetRawComfortScore(akNPC)
    if score <= 0.0
        return 0.0
    endif

    if abEnableDecay && afGraceDays > 0.0
        Float days = GetDaysSinceLastEncounter(akNPC)
        if days > afGraceDays
            Float decay = (days - afGraceDays) * 0.35
            ; Soft floor: long-term bonds never completely evaporate
            Float floorVal = 0.0
            if score >= 60.0
                floorVal = 35.0
            elseif score >= 35.0
                floorVal = 15.0
            endif

            score -= decay
            if score < floorVal
                score = floorVal
            endif
        endif
    endif
    return score
EndFunction

Int Function ScoreToComfortTier(Float afScore) Global
    if afScore >= 85.0
        return 4 ; Devoted
    elseif afScore >= 60.0
        return 3 ; Intimate
    elseif afScore >= 35.0
        return 2 ; Comfortable
    elseif afScore >= 15.0
        return 1 ; Acquainted
    endif
    return 0 ; Unfamiliar
EndFunction

Int Function GetComfortTier(Actor akNPC) Global
    if !akNPC
        return 0
    endif
    return StorageUtil.GetIntValue(akNPC, "OAG_ComfortTier", 0)
EndFunction

Int Function UpdateComfortAndTimestamp(Actor akNPC, Float afDelta, Bool abEnableDecay = true, Float afGraceDays = 14.0) Global
    if !akNPC
        return 0
    endif
    RegisterTrackedNPC(akNPC)

    Float current = GetEffectiveComfortScore(akNPC, abEnableDecay, afGraceDays)
    Float updated = current + afDelta
    if updated < 0.0
        updated = 0.0
    elseif updated > 100.0
        updated = 100.0
    endif

    Int tier = ScoreToComfortTier(updated)
    StorageUtil.SetFloatValue(akNPC, "OAG_ComfortScore", updated)
    StorageUtil.SetIntValue(akNPC, "OAG_ComfortTier", tier)
    StorageUtil.SetFloatValue(akNPC, "OAG_LastTimestamp", Utility.GetCurrentGameTime())
    return tier
EndFunction

Function SetLastOutcome(Actor akNPC, Int aiMood, String asLocCat, String asTone) Global
    if !akNPC
        return
    endif
    RegisterTrackedNPC(akNPC)
    StorageUtil.SetIntValue(akNPC, "OAG_LastMood", aiMood)
    StorageUtil.SetStringValue(akNPC, "OAG_LastLocationCat", asLocCat)
    StorageUtil.SetStringValue(akNPC, "OAG_RecentTone", asTone)
EndFunction

Int Function GetLastMood(Actor akNPC) Global
    if !akNPC
        return 0
    endif
    return StorageUtil.GetIntValue(akNPC, "OAG_LastMood", 0)
EndFunction

String Function GetLastLocationCategory(Actor akNPC) Global
    if !akNPC
        return ""
    endif
    return StorageUtil.GetStringValue(akNPC, "OAG_LastLocationCat", "")
EndFunction

String Function GetRecentTone(Actor akNPC) Global
    if !akNPC
        return ""
    endif
    return StorageUtil.GetStringValue(akNPC, "OAG_RecentTone", "")
EndFunction

; =============================================================================
; PREFERRED LOCATION MEMORY (Seeded Personality + Organic Adaptation)
; =============================================================================

Int Function LocationCategoryToRank(String asLocCat) Global
    if asLocCat == "Home"
        return 1
    elseif asLocCat == "Inn"
        return 2
    elseif asLocCat == "City"
        return 3
    elseif asLocCat == "Wilderness"
        return 4
    elseif asLocCat == "Dungeon"
        return 5
    elseif asLocCat == "Bathhouse"
        return 6
    endif
    return 1
EndFunction

String Function SeedPreferredLocation(Actor akNPC) Global
    if !akNPC
        return "Inn"
    endif
    ActorBase baseForm = akNPC.GetActorBase()
    Int seed = 0
    if baseForm
        seed = baseForm.GetFormID()
    else
        seed = akNPC.GetFormID()
    endif
    if seed < 0
        seed = -seed
    endif

    ; Weighted natural distribution across 10 buckets
    Int bucket = seed % 10
    if bucket == 0 || bucket == 1 || bucket == 2
        return "Home"
    elseif bucket == 3 || bucket == 4 || bucket == 5
        return "Inn"
    elseif bucket == 6 || bucket == 7
        return "Wilderness"
    elseif bucket == 8
        return "City"
    endif
    return "Bathhouse"
EndFunction

String Function GetOrInitPreferredLocation(Actor akNPC) Global
    if !akNPC
        return "Inn"
    endif
    String pref = StorageUtil.GetStringValue(akNPC, "OAG_PreferredLocation", "")
    if pref == ""
        pref = SeedPreferredLocation(akNPC)
        RegisterTrackedNPC(akNPC)
        StorageUtil.SetStringValue(akNPC, "OAG_PreferredLocation", pref)
    endif
    return pref
EndFunction

; Appends a location category to the rolling 5-entry history.
; If a positive setting appears 3+ times in the last 5 encounters,
; the NPC organically adopts it as their new Preferred Location.
String Function RecordLocationAndUpdatePreference(Actor akNPC, String asLocCat, Bool abPositive) Global
    if !akNPC || asLocCat == ""
        return GetOrInitPreferredLocation(akNPC)
    endif
    RegisterTrackedNPC(akNPC)

    String currentPref = GetOrInitPreferredLocation(akNPC)
    StorageUtil.StringListAdd(akNPC, "OAG_RecentLocations", asLocCat, true)

    ; Trim rolling window to last 5 entries
    Int count = StorageUtil.StringListCount(akNPC, "OAG_RecentLocations")
    while count > 5
        StorageUtil.StringListRemoveAt(akNPC, "OAG_RecentLocations", 0)
        count = StorageUtil.StringListCount(akNPC, "OAG_RecentLocations")
    endwhile

    if abPositive && asLocCat != currentPref
        Int matches = 0
        Int idx = 0
        while idx < count
            if StorageUtil.StringListGet(akNPC, "OAG_RecentLocations", idx) == asLocCat
                matches += 1
            endif
            idx += 1
        endwhile

        if matches >= 3
            currentPref = asLocCat
            StorageUtil.SetStringValue(akNPC, "OAG_PreferredLocation", currentPref)
        endif
    endif

    return currentPref
EndFunction

; =============================================================================
; TRANSIENT THREAD CACHE (Cleared immediately on ostim_thread_end)
; =============================================================================

String Function ThreadPrefix(Int aiThreadID) Global
    return "OAG_Th_" + aiThreadID + "_"
EndFunction

Function InitThreadCache(Int aiThreadID, Actor[] akActors, String asLocCat) Global
    ClearThreadCache(aiThreadID)
    String p = ThreadPrefix(aiThreadID)
    StorageUtil.SetStringValue(None, p + "LocCat", asLocCat)
    StorageUtil.SetIntValue(None, p + "Scenes", 1)
    StorageUtil.SetIntValue(None, p + "Tender", 0)
    StorageUtil.SetIntValue(None, p + "Passionate", 0)
    StorageUtil.SetIntValue(None, p + "Playful", 0)

    if akActors && akActors.Length > 0
        Int i = 0
        while i < akActors.Length
            if akActors[i]
                StorageUtil.FormListAdd(None, p + "Actors", akActors[i], false)
            endif
            i += 1
        endwhile
    endif
EndFunction

Actor[] Function GetCachedThreadActors(Int aiThreadID) Global
    String keyName = ThreadPrefix(aiThreadID) + "Actors"
    Int count = StorageUtil.FormListCount(None, keyName)
    if count <= 0
        return None
    endif

    Actor[] result = PapyrusUtil.ActorArray(count)
    Int i = 0
    while i < count
        result[i] = StorageUtil.FormListGet(None, keyName, i) as Actor
        i += 1
    endwhile
    return result
EndFunction

String Function GetCachedThreadLocCat(Int aiThreadID) Global
    return StorageUtil.GetStringValue(None, ThreadPrefix(aiThreadID) + "LocCat", "Wilderness")
EndFunction

Function RecordThreadTone(Int aiThreadID, String asToneBucket) Global
    String p = ThreadPrefix(aiThreadID)
    StorageUtil.AdjustIntValue(None, p + "Scenes", 1)
    if asToneBucket == "Tender"
        StorageUtil.AdjustIntValue(None, p + "Tender", 1)
    elseif asToneBucket == "Passionate"
        StorageUtil.AdjustIntValue(None, p + "Passionate", 1)
    elseif asToneBucket == "Playful"
        StorageUtil.AdjustIntValue(None, p + "Playful", 1)
    endif
EndFunction

String Function GetDominantThreadTone(Int aiThreadID) Global
    String p = ThreadPrefix(aiThreadID)
    Int tender = StorageUtil.GetIntValue(None, p + "Tender", 0)
    Int passionate = StorageUtil.GetIntValue(None, p + "Passionate", 0)
    Int playful = StorageUtil.GetIntValue(None, p + "Playful", 0)

    if tender == 0 && passionate == 0 && playful == 0
        return "Tender"
    endif
    if passionate >= tender && passionate >= playful
        return "Passionate"
    elseif playful >= tender && playful >= passionate
        return "Playful"
    endif
    return "Tender"
EndFunction

Int Function RecordThreadOrgasm(Int aiThreadID, Actor akActor) Global
    if !akActor
        return 0
    endif
    String keyName = ThreadPrefix(aiThreadID) + "Org_" + akActor.GetFormID()
    return StorageUtil.AdjustIntValue(None, keyName, 1)
EndFunction

Int Function GetThreadOrgasmCount(Int aiThreadID, Actor akActor) Global
    if !akActor
        return 0
    endif
    String keyName = ThreadPrefix(aiThreadID) + "Org_" + akActor.GetFormID()
    return StorageUtil.GetIntValue(None, keyName, 0)
EndFunction

Function ClearThreadCache(Int aiThreadID) Global
    StorageUtil.ClearAllObjPrefix(None, ThreadPrefix(aiThreadID))
EndFunction

; =============================================================================
; CLEAN RESET / UNINSTALL HELPER
; =============================================================================

Int Function PurgeAll(Faction akMoodFaction, Faction akComfortFaction, Faction akPrefLocFaction) Global
    Int count = StorageUtil.FormListCount(None, "OAG_TrackedNPCs")
    Int cleared = 0
    Int i = 0
    while i < count
        Actor npc = StorageUtil.FormListGet(None, "OAG_TrackedNPCs", i) as Actor
        if npc
            StorageUtil.ClearAllObjPrefix(npc, "OAG_")
            if akMoodFaction
                npc.RemoveFromFaction(akMoodFaction)
            endif
            if akComfortFaction
                npc.RemoveFromFaction(akComfortFaction)
            endif
            if akPrefLocFaction
                npc.RemoveFromFaction(akPrefLocFaction)
            endif
            cleared += 1
        endif
        i += 1
    endwhile
    StorageUtil.ClearAllObjPrefix(None, "OAG_")
    return cleared
EndFunction
