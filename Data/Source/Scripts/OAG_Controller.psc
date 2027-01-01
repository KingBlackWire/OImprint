Scriptname OAG_Controller extends Quest
{
    OAfterglow - Main Event-Driven Controller Quest.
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

Faction Property OAG_MoodFaction Auto
{Rank 0=Neutral, 1=Afterglow, 2=Invigorated, 3=Playful, 4=Restless}

Faction Property OAG_ComfortTierFaction Auto
{Rank 0=Unfamiliar, 1=Acquainted, 2=Comfortable, 3=Intimate, 4=Devoted}

Faction Property OAG_PreferredLocFaction Auto
{Rank 1=Home, 2=Inn, 3=City, 4=Wilderness, 5=Dungeon, 6=Bathhouse}

; =============================================================================
; PROPERTIES — CONFIG GLOBALS (Synced by MCM Helper & console-tunable)
; =============================================================================

GlobalVariable Property OAG_EnableBuffs Auto
{1 = apply timed aftermath buffs (default), 0 = memory/factions/chatter only}

GlobalVariable Property OAG_EnableMessages Auto
{1 = show subtle third-person aftermath flavor notes (default), 0 = silent}

GlobalVariable Property OAG_PlayerOnly Auto
{1 = only track threads involving the Player (default), 0 = include NPC-only threads}

GlobalVariable Property OAG_EnablePrefLocBonus Auto
{1 = enable preferred location bonus & organic adaptation (default), 0 = disable}

GlobalVariable Property OAG_ComfortGainMult Auto
{Multiplier on comfort progression gain (default 1.0)}

GlobalVariable Property OAG_EnableDecay Auto
{1 = enable lazy comfort decay after grace days (default), 0 = never decay}

GlobalVariable Property OAG_DecayGraceDays Auto
{In-game days apart before comfort gently cools off (default 14)}

GlobalVariable Property OAG_RecentCooldownHours Auto
{Hours window for diminishing returns & recent-encounter chatter (default 24.0)}

GlobalVariable Property OAG_EnableArousalBridge Auto
{1 = nudge OSL Aroused when installed (default), 0 = disable arousal bridge}

GlobalVariable Property OAG_ArousalMult Auto
{Multiplier on OSL Aroused aftermath nudges (default 1.0)}

GlobalVariable Property OAG_DebugLogging Auto
{0 = off (default), 1 = trace diagnostic lines to Papyrus log}

; =============================================================================
; PROPERTIES — PLAYER TIMED BUFF SPELLS (Base = Tier 0-1, Deep = Tier 2-4)
; =============================================================================

Spell Property OAG_Buff_Player_Afterglow_Base Auto
Spell Property OAG_Buff_Player_Afterglow_Deep Auto

Spell Property OAG_Buff_Player_Invigorated_Base Auto
Spell Property OAG_Buff_Player_Invigorated_Deep Auto

Spell Property OAG_Buff_Player_Playful_Base Auto
Spell Property OAG_Buff_Player_Playful_Deep Auto

Spell Property OAG_Buff_Player_Restless Auto
Spell Property OAG_Buff_Player_PreferredBonus Auto

; =============================================================================
; PROPERTIES — NPC TIMED BUFF SPELLS (Also drive OAG_MoodEffectScript expiry)
; =============================================================================

Spell Property OAG_Buff_NPC_Afterglow Auto
Spell Property OAG_Buff_NPC_Invigorated Auto
Spell Property OAG_Buff_NPC_Playful Auto
Spell Property OAG_Buff_NPC_Restless Auto
Spell Property OAG_Buff_NPC_PreferredBonus Auto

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
    _hasOSLAroused = OAG_ArousalBridge.IsOSLArousedInstalled()

    UnregisterForAllModEvents()
    RegisterForModEvent("ostim_thread_start", "OnOStimThreadStart")
    RegisterForModEvent("ostim_thread_scenechanged", "OnOStimSceneChanged")
    RegisterForModEvent("ostim_actor_orgasm", "OnOStimActorOrgasm")
    RegisterForModEvent("ostim_thread_end", "OnOStimThreadEnd")

    Log("Maintenance complete. OSL Aroused detected=" + _hasOSLAroused)
EndFunction

Function Log(String asMsg)
    if OAG_DebugLogging && OAG_DebugLogging.GetValueInt() != 0
        Debug.Trace("[OAfterglow] " + asMsg)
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
    OAG_Storage.InitThreadCache(threadID, actors, locCat)
    Log("Thread " + threadID + " started at " + locCat)
EndEvent

Event OnOStimSceneChanged(String asEventName, String asSceneID, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int
    if asSceneID == ""
        return
    endif

    ; Only record tone if we are actively tracking this thread
    Actor[] cached = OAG_Storage.GetCachedThreadActors(threadID)
    if !cached || cached.Length == 0
        return
    endif

    String bucket = ClassifySceneTone(asSceneID)
    OAG_Storage.RecordThreadTone(threadID, bucket)
EndEvent

Event OnOStimActorOrgasm(String asEventName, String asSceneID, Float afThreadID, Form akSender)
    Int threadID = afThreadID as Int
    Actor orgasmed = akSender as Actor
    if !orgasmed
        return
    endif

    Actor[] cached = OAG_Storage.GetCachedThreadActors(threadID)
    if !cached || cached.Length == 0
        return
    endif

    OAG_Storage.RecordThreadOrgasm(threadID, orgasmed)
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
        actors = OAG_Storage.GetCachedThreadActors(threadID)
    endif

    if !actors || actors.Length == 0
        OAG_Storage.ClearThreadCache(threadID)
        return
    endif

    Bool playerInvolved = ContainsActor(actors, _playerRef)
    if IsPlayerOnlyEnabled() && !playerInvolved
        OAG_Storage.ClearThreadCache(threadID)
        return
    endif

    String locCat = OAG_Storage.GetCachedThreadLocCat(threadID)
    String dominantTone = OAG_Storage.GetDominantThreadTone(threadID)

    ; Track best/primary partner for the Player's unified buff & single flavor note
    Actor primaryNPC = None
    Int primaryTier = -1
    Int primaryMood = OAG_Storage.MOOD_AFTERGLOW()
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
            Int npcClimax = OAG_Storage.GetThreadOrgasmCount(threadID, member)
            Bool wasRecent = (recentHours > 0.0) && OAG_Storage.WasRecentEncounter(member, recentHours)
            Int oldTier = OAG_Storage.GetComfortTier(member)
            String prefLoc = OAG_Storage.GetOrInitPreferredLocation(member)
            Bool inPrefLoc = prefBonusEnabled && (locCat == prefLoc)

            Int resolvedMood = ResolveMood(npcClimax, dominantTone, locCat)
            Bool positive = (resolvedMood != OAG_Storage.MOOD_RESTLESS())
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

            OAG_Storage.IncrementEncounters(member)
            Int newTier = OAG_Storage.UpdateComfortAndTimestamp(member, comfortGain, decayEnabled, decayGrace)
            String updatedPref = prefLoc
            if prefBonusEnabled
                updatedPref = OAG_Storage.RecordLocationAndUpdatePreference(member, locCat, positive)
            endif
            OAG_Storage.SetLastOutcome(member, resolvedMood, locCat, storedTone)

            ; Sync exposed Factions for dialogue / AI / condition interoperability
            SyncNPCFactions(member, resolvedMood, newTier, updatedPref)

            ; Apply timed NPC aftermath buff (also drives Mood Faction expiry)
            if buffsEnabled
                ApplyNPCBuff(member, resolvedMood, inPrefLoc)
            endif

            ; Optional OSL Aroused soft nudge
            if IsArousalBridgeEnabled()
                OAG_ArousalBridge.ApplyAftermathArousal(member, resolvedMood, newTier, inPrefLoc, _hasOSLAroused, arousalMult)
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
            OAG_ArousalBridge.ApplyAftermathArousal(_playerRef, primaryMood, primaryTier, primaryPrefLoc, _hasOSLAroused, arousalMult)
        endif

        if AreMessagesEnabled()
            OAG_Chatter.ShowAftermathNote(primaryNPC, primaryMood, primaryTier, locCat, primaryPrefLoc, primaryTierUp, primaryRecent)
        endif
    endif

    ; Immediately wipe transient thread cache so zero residue remains
    OAG_Storage.ClearThreadCache(threadID)
EndEvent

; =============================================================================
; MOOD, LOCATION & SCENE CLASSIFICATION
; =============================================================================

Int Function ResolveMood(Int aiNPCClimax, String asTone, String asLocCat)
    if aiNPCClimax <= 0
        return OAG_Storage.MOOD_RESTLESS()
    endif

    if asTone == "Passionate"
        return OAG_Storage.MOOD_INVIGORATED()
    elseif asTone == "Playful"
        return OAG_Storage.MOOD_PLAYFUL()
    elseif asTone == "Tender"
        ; Context nudges for balanced/tender scenes
        if asLocCat == "Dungeon" || asLocCat == "Wilderness"
            return OAG_Storage.MOOD_INVIGORATED()
        elseif asLocCat == "Inn" || asLocCat == "City"
            if Utility.RandomInt(0, 2) == 0
                return OAG_Storage.MOOD_PLAYFUL()
            endif
        endif
        return OAG_Storage.MOOD_AFTERGLOW()
    endif

    return OAG_Storage.MOOD_AFTERGLOW()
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
    if OAG_MoodFaction
        akNPC.SetFactionRank(OAG_MoodFaction, aiMood)
    endif
    if OAG_ComfortTierFaction
        akNPC.SetFactionRank(OAG_ComfortTierFaction, aiTier)
    endif
    if OAG_PreferredLocFaction
        akNPC.SetFactionRank(OAG_PreferredLocFaction, OAG_Storage.LocationCategoryToRank(asPrefLoc))
    endif
EndFunction

Function DispelPlayerMoodBuffs(Actor akPlayer)
    if !akPlayer
        return
    endif
    if OAG_Buff_Player_Afterglow_Base
        akPlayer.DispelSpell(OAG_Buff_Player_Afterglow_Base)
    endif
    if OAG_Buff_Player_Afterglow_Deep
        akPlayer.DispelSpell(OAG_Buff_Player_Afterglow_Deep)
    endif
    if OAG_Buff_Player_Invigorated_Base
        akPlayer.DispelSpell(OAG_Buff_Player_Invigorated_Base)
    endif
    if OAG_Buff_Player_Invigorated_Deep
        akPlayer.DispelSpell(OAG_Buff_Player_Invigorated_Deep)
    endif
    if OAG_Buff_Player_Playful_Base
        akPlayer.DispelSpell(OAG_Buff_Player_Playful_Base)
    endif
    if OAG_Buff_Player_Playful_Deep
        akPlayer.DispelSpell(OAG_Buff_Player_Playful_Deep)
    endif
    if OAG_Buff_Player_Restless
        akPlayer.DispelSpell(OAG_Buff_Player_Restless)
    endif
    if OAG_Buff_Player_PreferredBonus
        akPlayer.DispelSpell(OAG_Buff_Player_PreferredBonus)
    endif
EndFunction

Function ApplyPlayerBuff(Actor akPlayer, Int aiMood, Int aiComfortTier, Bool abPreferredLoc)
    if !akPlayer
        return
    endif

    DispelPlayerMoodBuffs(akPlayer)

    Bool deep = (aiComfortTier >= 2)
    Spell toCast = None

    if aiMood == OAG_Storage.MOOD_AFTERGLOW()
        if deep && OAG_Buff_Player_Afterglow_Deep
            toCast = OAG_Buff_Player_Afterglow_Deep
        else
            toCast = OAG_Buff_Player_Afterglow_Base
        endif
    elseif aiMood == OAG_Storage.MOOD_INVIGORATED()
        if deep && OAG_Buff_Player_Invigorated_Deep
            toCast = OAG_Buff_Player_Invigorated_Deep
        else
            toCast = OAG_Buff_Player_Invigorated_Base
        endif
    elseif aiMood == OAG_Storage.MOOD_PLAYFUL()
        if deep && OAG_Buff_Player_Playful_Deep
            toCast = OAG_Buff_Player_Playful_Deep
        else
            toCast = OAG_Buff_Player_Playful_Base
        endif
    elseif aiMood == OAG_Storage.MOOD_RESTLESS()
        toCast = OAG_Buff_Player_Restless
    endif

    if toCast
        toCast.Cast(akPlayer, akPlayer)
    endif

    if abPreferredLoc && aiMood != OAG_Storage.MOOD_RESTLESS() && OAG_Buff_Player_PreferredBonus
        OAG_Buff_Player_PreferredBonus.Cast(akPlayer, akPlayer)
    endif
EndFunction

Function DispelNPCMoodBuffs(Actor akNPC)
    if !akNPC
        return
    endif
    if OAG_Buff_NPC_Afterglow
        akNPC.DispelSpell(OAG_Buff_NPC_Afterglow)
    endif
    if OAG_Buff_NPC_Invigorated
        akNPC.DispelSpell(OAG_Buff_NPC_Invigorated)
    endif
    if OAG_Buff_NPC_Playful
        akNPC.DispelSpell(OAG_Buff_NPC_Playful)
    endif
    if OAG_Buff_NPC_Restless
        akNPC.DispelSpell(OAG_Buff_NPC_Restless)
    endif
    if OAG_Buff_NPC_PreferredBonus
        akNPC.DispelSpell(OAG_Buff_NPC_PreferredBonus)
    endif
EndFunction

Function ApplyNPCBuff(Actor akNPC, Int aiMood, Bool abPreferredLoc)
    if !akNPC
        return
    endif

    DispelNPCMoodBuffs(akNPC)

    Spell toCast = None
    if aiMood == OAG_Storage.MOOD_AFTERGLOW()
        toCast = OAG_Buff_NPC_Afterglow
    elseif aiMood == OAG_Storage.MOOD_INVIGORATED()
        toCast = OAG_Buff_NPC_Invigorated
    elseif aiMood == OAG_Storage.MOOD_PLAYFUL()
        toCast = OAG_Buff_NPC_Playful
    elseif aiMood == OAG_Storage.MOOD_RESTLESS()
        toCast = OAG_Buff_NPC_Restless
    endif

    if toCast
        toCast.Cast(akNPC, akNPC)
    endif

    if abPreferredLoc && aiMood != OAG_Storage.MOOD_RESTLESS() && OAG_Buff_NPC_PreferredBonus
        OAG_Buff_NPC_PreferredBonus.Cast(akNPC, akNPC)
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
    return !OAG_EnableBuffs || OAG_EnableBuffs.GetValueInt() != 0
EndFunction

Bool Function AreMessagesEnabled()
    return !OAG_EnableMessages || OAG_EnableMessages.GetValueInt() != 0
EndFunction

Bool Function IsPlayerOnlyEnabled()
    return !OAG_PlayerOnly || OAG_PlayerOnly.GetValueInt() != 0
EndFunction

Bool Function IsPrefLocBonusEnabled()
    return !OAG_EnablePrefLocBonus || OAG_EnablePrefLocBonus.GetValueInt() != 0
EndFunction

Bool Function IsDecayEnabled()
    return !OAG_EnableDecay || OAG_EnableDecay.GetValueInt() != 0
EndFunction

Float Function GetDecayGraceDays()
    if !OAG_DecayGraceDays
        return 14.0
    endif
    return OAG_DecayGraceDays.GetValue()
EndFunction

Float Function GetComfortGainMult()
    if !OAG_ComfortGainMult
        return 1.0
    endif
    Float v = OAG_ComfortGainMult.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

Float Function GetRecentCooldownHours()
    if !OAG_RecentCooldownHours
        return 24.0
    endif
    Float v = OAG_RecentCooldownHours.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

Bool Function IsArousalBridgeEnabled()
    return !OAG_EnableArousalBridge || OAG_EnableArousalBridge.GetValueInt() != 0
EndFunction

Float Function GetArousalMult()
    if !OAG_ArousalMult
        return 1.0
    endif
    Float v = OAG_ArousalMult.GetValue()
    if v < 0.0
        return 0.0
    endif
    return v
EndFunction

; Callable via console: CallQuestFunction OAG_ControllerQuest PurgeModData
Function PurgeModData()
    Int cleared = OAG_Storage.PurgeAll(OAG_MoodFaction, OAG_ComfortTierFaction, OAG_PreferredLocFaction)
    if _playerRef
        DispelPlayerMoodBuffs(_playerRef)
    endif
    Debug.Notification("OAfterglow: Cleared stored memory for " + cleared + " NPC(s).")
EndFunction
