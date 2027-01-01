Scriptname OIM_Controller extends Quest
{
    OImprint - Main Event-Driven Controller Quest.
    Listens exclusively to OStim Standalone ModEvents:
      - ostim_thread_start
      - ostim_thread_scenechanged
      - ostim_actor_orgasm
      - ostim_thread_end
    Zero OnUpdate loops. All persistence lives in SKSE StorageUtil cosaves.
}

; =============================================================================
; PROPERTIES — FACTIONS (Readable by Dialogue Mods, Mantella, CHIM, Conditions)
; =============================================================================

Faction Property OIM_MoodFaction Auto
{Rank 0=Neutral, 1=Afterglow, 2=Invigorated, 3=Playful, 4=Restless}

Faction Property OIM_ComfortTierFaction Auto
{Rank 0=Unfamiliar, 1=Acquainted, 2=Comfortable, 3=Intimate, 4=Devoted}

Faction Property OIM_PreferredLocFaction Auto
{Rank 1=Home, 2=Inn, 3=City, 4=Wilderness, 5=Dungeon, 6=Bathhouse}

; =============================================================================
; PROPERTIES — CONFIG GLOBALS (Synced by MCM Helper & console-tunable)
; =============================================================================

GlobalVariable Property OIM_EnableBuffs Auto
{1 = apply timed aftermath buffs (default), 0 = memory/factions/chatter only}

GlobalVariable Property OIM_EnableMessages Auto
{1 = show subtle third-person aftermath flavor notes (default), 0 = silent}

GlobalVariable Property OIM_PlayerOnly Auto
{1 = only track threads involving the Player (default), 0 = include NPC-only threads}

GlobalVariable Property OIM_EnablePrefLocBonus Auto
{1 = enable preferred location bonus & organic adaptation (default), 0 = disable}

GlobalVariable Property OIM_ComfortGainMult Auto
{Multiplier on comfort progression gain (default 1.0)}

GlobalVariable Property OIM_EnableDecay Auto
{1 = enable lazy comfort decay after grace days (default), 0 = never decay}

GlobalVariable Property OIM_DecayGraceDays Auto
{In-game days apart before comfort gently cools off (default 14)}

GlobalVariable Property OIM_RecentCooldownHours Auto
{Hours window for diminishing returns & recent-encounter chatter (default 24.0)}

GlobalVariable Property OIM_EnableArousalBridge Auto
{1 = nudge OSL Aroused when installed (default), 0 = disable arousal bridge}

GlobalVariable Property OIM_ArousalMult Auto
{Multiplier on OSL Aroused aftermath nudges (default 1.0)}

GlobalVariable Property OIM_DebugLogging Auto
{0 = off (default), 1 = trace diagnostic lines to Papyrus log}

; =============================================================================
; PROPERTIES — PLAYER TIMED BUFF SPELLS (Base = Tier 0-1, Deep = Tier 2-4)
; =============================================================================

Spell Property OIM_Buff_Player_Afterglow_Base Auto
Spell Property OIM_Buff_Player_Afterglow_Deep Auto

Spell Property OIM_Buff_Player_Invigorated_Base Auto
Spell Property OIM_Buff_Player_Invigorated_Deep Auto

Spell Property OIM_Buff_Player_Playful_Base Auto
Spell Property OIM_Buff_Player_Playful_Deep Auto

Spell Property OIM_Buff_Player_Restless Auto
Spell Property OIM_Buff_Player_PreferredBonus Auto

; =============================================================================
; PROPERTIES — NPC TIMED BUFF SPELLS (Also drive OIM_MoodEffectScript expiry)
; =============================================================================

Spell Property OIM_Buff_NPC_Afterglow Auto
Spell Property OIM_Buff_NPC_Invigorated Auto
Spell Property OIM_Buff_NPC_Playful Auto
Spell Property OIM_Buff_NPC_Restless Auto
Spell Property OIM_Buff_NPC_PreferredBonus Auto

; =============================================================================
; PROPERTIES — VANILLA LOCATION KEYWORDS (For clean setting classification)
; =============================================================================

Keyword Property LocTypeInn Auto
Keyword Property LocTypePlayerHouse Auto
Keyword Property LocTypeHouse Auto
Keyword Property LocTypeDwelling Auto
Keyword Property LocTypeCity Auto
Keyword Property LocTypeTown Auto
Keyword Property LocTypeDungeon Auto
Keyword Property LocTypeDraugrCrypt Auto
Keyword Property LocTypeDwarvenAutomatons Auto
Keyword Property LocTypeBanditCamp Auto
Keyword Property LocTypeClearable Auto
Keyword Property LocTypeHabitation Auto

; =============================================================================
; RUNTIME STATE (Rebuilt on every load — never bloats save)
; =============================================================================

Bool _hasOSLAroused = false
Actor _playerRef = None

; =============================================================================
; LIFECYCLE & EVENT REGISTRATION
; =============================================================================

Event OnInit()
    Maintenance()
EndEvent

Function Maintenance()
    _playerRef = Game.GetPlayer()
    _hasOSLAroused = OIM_ArousalBridge.IsOSLArousedInstalled()

    UnregisterForAllModEvents()
    RegisterForModEvent("ostim_thread_start", "OnOStimThreadStart")
    RegisterForModEvent("ostim_thread_scenechanged", "OnOStimSceneChanged")
    RegisterForModEvent("ostim_actor_orgasm", "OnOStimActorOrgasm")
    RegisterForModEvent("ostim_thread_end", "OnOStimThreadEnd")

    Log("Maintenance complete. OSL Aroused detected=" + _hasOSLAroused)
EndFunction

Function Log(String asMsg)
    if OIM_DebugLogging && OIM_DebugLogging.GetValueInt() != 0
        Debug.Trace("[OImprint] " + asMsg)
    endif
EndFunction

; =============================================================================
; OSTIM STANDALONE MOD EVENTS
; =============================================================================

Event OnOStimThreadStart(String asEventName, String asStrArg, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int
    Actor[] actors = OThread.GetActors(threadID)

    if IsPlayerOnlyEnabled() && !ContainsActor(actors, _playerRef)
        return
    endif

    Actor anchor = _playerRef
    if (!anchor || !ContainsActor(actors, anchor)) && actors && actors.Length > 0
        anchor = actors[0]
    endif

    String locCat = ClassifyLocation(anchor)
    OIM_Storage.InitThreadCache(threadID, actors, locCat)
    Log("Thread " + threadID + " started at " + locCat)
EndEvent

Event OnOStimSceneChanged(String asEventName, String asSceneID, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int
    if asSceneID == ""
        return
    endif

    ; Only record tone if we are actively tracking this thread
    Actor[] cached = OIM_Storage.GetCachedThreadActors(threadID)
    if !cached || cached.Length == 0
        return
    endif

    String bucket = ClassifySceneTone(asSceneID)
    OIM_Storage.RecordThreadTone(threadID, bucket)
EndEvent

Event OnOStimActorOrgasm(String asEventName, String asSceneID, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int
    Actor orgasmed = akSender as Actor
    if !orgasmed
        return
    endif

    Actor[] cached = OIM_Storage.GetCachedThreadActors(threadID)
    if !cached || cached.Length == 0
        return
    endif

    OIM_Storage.RecordThreadOrgasm(threadID, orgasmed)
EndEvent

Event OnOStimThreadEnd(String asEventName, String asJson, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int

    ; Primary actor list from OStim 7.3.1+ OJSON payload, falling back cleanly
    ; to our thread-start snapshot so actor-clearing races never drop data.
    Actor[] actors = None
    if asJson != ""
        actors = OJSON.GetActors(asJson)
    endif
    if !actors || actors.Length == 0
        actors = OIM_Storage.GetCachedThreadActors(threadID)
    endif

    if !actors || actors.Length == 0
        OIM_Storage.ClearThreadCache(threadID)
        return
    endif

    Bool playerInvolved = ContainsActor(actors, _playerRef)
    if IsPlayerOnlyEnabled() && !playerInvolved
        OIM_Storage.ClearThreadCache(threadID)
        return
    endif

    String locCat = OIM_Storage.GetCachedThreadLocCat(threadID)
    String dominantTone = OIM_Storage.GetDominantThreadTone(threadID)

    ; Track best/primary partner for the Player's unified buff & single flavor note
    Actor primaryNPC = None
    Int primaryTier = -1
    Int primaryMood = OIM_Storage.MOOD_AFTERGLOW()
    Bool primaryPrefLoc = false
    Bool primaryTierUp = false
    Bool primaryRecent = false

    Bool buffsEnabled = AreBuffsEnabled()
    Bool prefBonusEnabled = IsPrefLocBonusEnabled()
    Bool decayEnabled = IsDecayEnabled()
    Float decayGrace = GetDecayGraceDays()
    Float comfortMult = GetComfortGainMult()
    Float recentHours = GetRecentCooldownHours()
    Float arousalMult = GetArousalMult()

    Int i = 0
    while i < actors.Length
        Actor member = actors[i]
        if member && member != _playerRef && !member.IsDead()
            Int npcClimax = OIM_Storage.GetThreadOrgasmCount(threadID, member)
            Bool wasRecent = (recentHours > 0.0) && OIM_Storage.WasRecentEncounter(member, recentHours)
            Int oldTier = OIM_Storage.GetComfortTier(member)
            String prefLoc = OIM_Storage.GetOrInitPreferredLocation(member)
            Bool inPrefLoc = prefBonusEnabled && (locCat == prefLoc)

            Int resolvedMood = ResolveMood(npcClimax, dominantTone, locCat)
            Bool positive = (resolvedMood != OIM_Storage.MOOD_RESTLESS())
            String storedTone = dominantTone
            if !positive
                storedTone = "Unfinished"
            endif

            ; Calculate comfort progression (subtle, steady, rewarding favorite settings)
            Float comfortGain = 6.0
            if !positive
                comfortGain = 1.5
            elseif npcClimax >= 2
                comfortGain = 8.5
            endif
            if inPrefLoc
                comfortGain *= 1.35
            endif
            if wasRecent
                ; Soft diminishing returns if back-to-back within configured window
                comfortGain *= 0.6
            endif
            comfortGain *= comfortMult

            OIM_Storage.IncrementEncounters(member)
            Int newTier = OIM_Storage.UpdateComfortAndTimestamp(member, comfortGain, decayEnabled, decayGrace)
            String updatedPref = prefLoc
            if prefBonusEnabled
                updatedPref = OIM_Storage.RecordLocationAndUpdatePreference(member, locCat, positive)
            endif
            OIM_Storage.SetLastOutcome(member, resolvedMood, locCat, storedTone)

            ; Sync exposed Factions for dialogue / AI / condition interoperability
            SyncNPCFactions(member, resolvedMood, newTier, updatedPref)

            ; Apply timed NPC aftermath buff (also drives Mood Faction expiry)
            if buffsEnabled
                ApplyNPCBuff(member, resolvedMood, inPrefLoc)
            endif

            ; Optional OSL Aroused soft nudge
            if IsArousalBridgeEnabled()
                OIM_ArousalBridge.ApplyAftermathArousal(member, resolvedMood, newTier, inPrefLoc, _hasOSLAroused, arousalMult)
            endif

            ; Select primary partner (highest comfort tier) for Player buff & chatter
            if !primaryNPC || newTier > primaryTier
                primaryNPC = member
                primaryTier = newTier
                primaryMood = resolvedMood
                primaryPrefLoc = inPrefLoc
                primaryTierUp = (newTier > oldTier)
                primaryRecent = wasRecent
            endif

            Log("Processed NPC=" + member + " mood=" + resolvedMood + " tier=" + newTier + " loc=" + locCat + " pref=" + updatedPref)
        endif
        i += 1
    endwhile

    ; Apply single clean aftermath buff & optional note to the Player
    if playerInvolved && primaryNPC
        if buffsEnabled
            ApplyPlayerBuff(_playerRef, primaryMood, primaryTier, primaryPrefLoc)
        endif

        if IsArousalBridgeEnabled()
            OIM_ArousalBridge.ApplyAftermathArousal(_playerRef, primaryMood, primaryTier, primaryPrefLoc, _hasOSLAroused, arousalMult)
        endif

        if AreMessagesEnabled()
            OIM_Chatter.ShowAftermathNote(primaryNPC, primaryMood, primaryTier, locCat, primaryPrefLoc, primaryTierUp, primaryRecent)
        endif
    endif

    ; Immediately wipe transient thread cache so zero residue remains
    OIM_Storage.ClearThreadCache(threadID)
EndEvent

; =============================================================================
; MOOD, LOCATION & SCENE CLASSIFICATION
; =============================================================================

Int Function ResolveMood(Int aiNPCClimax, String asTone, String asLocCat)
    if aiNPCClimax <= 0
        return OIM_Storage.MOOD_RESTLESS()
    endif

    if asTone == "Passionate"
        return OIM_Storage.MOOD_INVIGORATED()
    elseif asTone == "Playful"
        return OIM_Storage.MOOD_PLAYFUL()
    elseif asTone == "Tender"
        ; Context nudges for balanced/tender scenes
        if asLocCat == "Dungeon" || asLocCat == "Wilderness"
            return OIM_Storage.MOOD_INVIGORATED()
        elseif asLocCat == "Inn" || asLocCat == "City"
            if Utility.RandomInt(0, 2) == 0
                return OIM_Storage.MOOD_PLAYFUL()
            endif
        endif
        return OIM_Storage.MOOD_AFTERGLOW()
    endif

    return OIM_Storage.MOOD_AFTERGLOW()
EndFunction

String Function ClassifyLocation(Actor akAnchor)
    if !akAnchor
        return "Wilderness"
    endif

    Cell currentCell = akAnchor.GetParentCell()
    Location loc = akAnchor.GetCurrentLocation()

    ; Check cell name first for bathhouses / hot springs
    if currentCell
        String cellName = currentCell.GetName()
        if cellName != ""
            if StringUtil.Find(cellName, "Bath") >= 0 || StringUtil.Find(cellName, "Spring") >= 0 || StringUtil.Find(cellName, "Sauna") >= 0
                return "Bathhouse"
            endif
        endif
    endif

    if loc
        if (LocTypePlayerHouse && loc.HasKeyword(LocTypePlayerHouse)) || (LocTypeHouse && loc.HasKeyword(LocTypeHouse)) || (LocTypeDwelling && loc.HasKeyword(LocTypeDwelling))
            return "Home"
        elseif LocTypeInn && loc.HasKeyword(LocTypeInn)
            return "Inn"
        elseif (LocTypeDungeon && loc.HasKeyword(LocTypeDungeon)) || (LocTypeDraugrCrypt && loc.HasKeyword(LocTypeDraugrCrypt)) || (LocTypeDwarvenAutomatons && loc.HasKeyword(LocTypeDwarvenAutomatons)) || (LocTypeBanditCamp && loc.HasKeyword(LocTypeBanditCamp)) || (LocTypeClearable && loc.HasKeyword(LocTypeClearable))
            return "Dungeon"
        elseif (LocTypeCity && loc.HasKeyword(LocTypeCity)) || (LocTypeTown && loc.HasKeyword(LocTypeTown)) || (LocTypeHabitation && loc.HasKeyword(LocTypeHabitation))
            return "City"
        endif
    endif

    if currentCell && currentCell.IsInterior()
        return "Home"
    endif
    return "Wilderness"
EndFunction

String Function ClassifySceneTone(String asSceneID)
    ; Query OStim Standalone scene metadata tags first
    String[] tags = OMetadata.GetSceneTags(asSceneID)
    if tags && tags.Length > 0
        Int i = 0
        while i < tags.Length
            String t = tags[i]
            if t == "rough" || t == "aggressive" || t == "standing" || t == "spanking" || t == "choking"
                return "Passionate"
            elseif t == "teasing" || t == "playful" || t == "footjob" || t == "boobjob" || t == "handjob"
                return "Playful"
            elseif t == "romantic" || t == "sensual" || t == "cuddling" || t == "kissing" || t == "gentle" || t == "holdinghands"
                return "Tender"
            endif
            i += 1
        endwhile
    endif

    ; Lightweight fallback on scene ID substrings when tags are sparse
    if StringUtil.Find(asSceneID, "Rough") >= 0 || StringUtil.Find(asSceneID, "Fast") >= 0 || StringUtil.Find(asSceneID, "Standing") >= 0
        return "Passionate"
    elseif StringUtil.Find(asSceneID, "Tease") >= 0 || StringUtil.Find(asSceneID, "Kiss") >= 0 || StringUtil.Find(asSceneID, "Cuddle") >= 0
        return "Tender"
    elseif StringUtil.Find(asSceneID, "Foot") >= 0 || StringUtil.Find(asSceneID, "Hand") >= 0 || StringUtil.Find(asSceneID, "Oral") >= 0
        return "Playful"
    endif

    return "Tender"
EndFunction

; =============================================================================
; FACTION SYNC & BUFF APPLICATION
; =============================================================================

Function SyncNPCFactions(Actor akNPC, Int aiMood, Int aiTier, String asPrefLoc)
    if !akNPC
        return
    endif
    if OIM_MoodFaction
        akNPC.SetFactionRank(OIM_MoodFaction, aiMood)
    endif
    if OIM_ComfortTierFaction
        akNPC.SetFactionRank(OIM_ComfortTierFaction, aiTier)
    endif
    if OIM_PreferredLocFaction
        akNPC.SetFactionRank(OIM_PreferredLocFaction, OIM_Storage.LocationCategoryToRank(asPrefLoc))
    endif
EndFunction

Function DispelPlayerMoodBuffs(Actor akPlayer)
    if !akPlayer
        return
    endif
    if OIM_Buff_Player_Afterglow_Base
        akPlayer.DispelSpell(OIM_Buff_Player_Afterglow_Base)
    endif
    if OIM_Buff_Player_Afterglow_Deep
        akPlayer.DispelSpell(OIM_Buff_Player_Afterglow_Deep)
    endif
    if OIM_Buff_Player_Invigorated_Base
        akPlayer.DispelSpell(OIM_Buff_Player_Invigorated_Base)
    endif
    if OIM_Buff_Player_Invigorated_Deep
        akPlayer.DispelSpell(OIM_Buff_Player_Invigorated_Deep)
    endif
    if OIM_Buff_Player_Playful_Base
        akPlayer.DispelSpell(OIM_Buff_Player_Playful_Base)
    endif
    if OIM_Buff_Player_Playful_Deep
        akPlayer.DispelSpell(OIM_Buff_Player_Playful_Deep)
    endif
    if OIM_Buff_Player_Restless
        akPlayer.DispelSpell(OIM_Buff_Player_Restless)
    endif
    if OIM_Buff_Player_PreferredBonus
        akPlayer.DispelSpell(OIM_Buff_Player_PreferredBonus)
    endif
EndFunction

Function ApplyPlayerBuff(Actor akPlayer, Int aiMood, Int aiComfortTier, Bool abPreferredLoc)
    if !akPlayer
        return
    endif

    DispelPlayerMoodBuffs(akPlayer)

    Bool deep = (aiComfortTier >= 2)
    Spell toCast = None

    if aiMood == OIM_Storage.MOOD_AFTERGLOW()
        if deep && OIM_Buff_Player_Afterglow_Deep
            toCast = OIM_Buff_Player_Afterglow_Deep
        else
            toCast = OIM_Buff_Player_Afterglow_Base
        endif
    elseif aiMood == OIM_Storage.MOOD_INVIGORATED()
        if deep && OIM_Buff_Player_Invigorated_Deep
            toCast = OIM_Buff_Player_Invigorated_Deep
        else
            toCast = OIM_Buff_Player_Invigorated_Base
        endif
    elseif aiMood == OIM_Storage.MOOD_PLAYFUL()
        if deep && OIM_Buff_Player_Playful_Deep
            toCast = OIM_Buff_Player_Playful_Deep
        else
            toCast = OIM_Buff_Player_Playful_Base
        endif
    elseif aiMood == OIM_Storage.MOOD_RESTLESS()
        toCast = OIM_Buff_Player_Restless
    endif

    if toCast
        toCast.Cast(akPlayer, akPlayer)
    endif

    if abPreferredLoc && aiMood != OIM_Storage.MOOD_RESTLESS() && OIM_Buff_Player_PreferredBonus
        OIM_Buff_Player_PreferredBonus.Cast(akPlayer, akPlayer)
    endif
EndFunction

Function DispelNPCMoodBuffs(Actor akNPC)
    if !akNPC
        return
    endif
    if OIM_Buff_NPC_Afterglow
        akNPC.DispelSpell(OIM_Buff_NPC_Afterglow)
    endif
    if OIM_Buff_NPC_Invigorated
        akNPC.DispelSpell(OIM_Buff_NPC_Invigorated)
    endif
    if OIM_Buff_NPC_Playful
        akNPC.DispelSpell(OIM_Buff_NPC_Playful)
    endif
    if OIM_Buff_NPC_Restless
        akNPC.DispelSpell(OIM_Buff_NPC_Restless)
    endif
    if OIM_Buff_NPC_PreferredBonus
        akNPC.DispelSpell(OIM_Buff_NPC_PreferredBonus)
    endif
EndFunction

Function ApplyNPCBuff(Actor akNPC, Int aiMood, Bool abPreferredLoc)
    if !akNPC
        return
    endif

    DispelNPCMoodBuffs(akNPC)

    Spell toCast = None
    if aiMood == OIM_Storage.MOOD_AFTERGLOW()
        toCast = OIM_Buff_NPC_Afterglow
    elseif aiMood == OIM_Storage.MOOD_INVIGORATED()
        toCast = OIM_Buff_NPC_Invigorated
    elseif aiMood == OIM_Storage.MOOD_PLAYFUL()
        toCast = OIM_Buff_NPC_Playful
    elseif aiMood == OIM_Storage.MOOD_RESTLESS()
        toCast = OIM_Buff_NPC_Restless
    endif

    if toCast
        toCast.Cast(akNPC, akNPC)
    endif

    if abPreferredLoc && aiMood != OIM_Storage.MOOD_RESTLESS() && OIM_Buff_NPC_PreferredBonus
        OIM_Buff_NPC_PreferredBonus.Cast(akNPC, akNPC)
    endif
EndFunction

; =============================================================================
; HELPERS & CLEAN UNINSTALL
; =============================================================================

Bool Function ContainsActor(Actor[] akActors, Actor akTarget)
    if !akActors || !akTarget
        return false
    endif
    Int i = 0
    while i < akActors.Length
        if akActors[i] == akTarget
            return true
        endif
        i += 1
    endwhile
    return false
EndFunction

Bool Function AreBuffsEnabled()
    return !OIM_EnableBuffs || OIM_EnableBuffs.GetValueInt() != 0
EndFunction

Bool Function AreMessagesEnabled()
    return !OIM_EnableMessages || OIM_EnableMessages.GetValueInt() != 0
EndFunction

Bool Function IsPlayerOnlyEnabled()
    return !OIM_PlayerOnly || OIM_PlayerOnly.GetValueInt() != 0
EndFunction

Bool Function IsPrefLocBonusEnabled()
    return !OIM_EnablePrefLocBonus || OIM_EnablePrefLocBonus.GetValueInt() != 0
EndFunction

Bool Function IsDecayEnabled()
    return !OIM_EnableDecay || OIM_EnableDecay.GetValueInt() != 0
EndFunction

Float Function GetDecayGraceDays()
    if !OIM_DecayGraceDays
        return 14.0
    endif
    return OIM_DecayGraceDays.GetValue()
EndFunction

Float Function GetComfortGainMult()
    if !OIM_ComfortGainMult
        return 1.0
    endif
    Float v = OIM_ComfortGainMult.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

Float Function GetRecentCooldownHours()
    if !OIM_RecentCooldownHours
        return 24.0
    endif
    Float v = OIM_RecentCooldownHours.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

Bool Function IsArousalBridgeEnabled()
    return !OIM_EnableArousalBridge || OIM_EnableArousalBridge.GetValueInt() != 0
EndFunction

Float Function GetArousalMult()
    if !OIM_ArousalMult
        return 1.0
    endif
    Float v = OIM_ArousalMult.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

; Callable via console: CallQuestFunction OIM_ControllerQuest PurgeModData
Function PurgeModData()
    Int cleared = OIM_Storage.PurgeAll(OIM_MoodFaction, OIM_ComfortTierFaction, OIM_PreferredLocFaction)
    if _playerRef
        DispelPlayerMoodBuffs(_playerRef)
    endif
    Debug.Notification("OImprint: Cleared stored memory for " + cleared + " NPC(s).")
EndFunction
