Scriptname OAG_MCM extends MCM_ConfigBase
{
    OAfterglow - Lightweight MCM Helper bridge.
    Syncs persistent MCM Helper INI settings into OAG_* GlobalVariables on
    load and on any setting change, keeping OAG_Controller 100% decoupled
    from SkyUI / MCM Helper at runtime.
}

OAG_Controller Property Controller Auto

GlobalVariable Property OAG_EnableBuffs Auto
GlobalVariable Property OAG_EnableMessages Auto
GlobalVariable Property OAG_PlayerOnly Auto
GlobalVariable Property OAG_EnablePrefLocBonus Auto
GlobalVariable Property OAG_ComfortGainMult Auto
GlobalVariable Property OAG_EnableDecay Auto
GlobalVariable Property OAG_DecayGraceDays Auto
GlobalVariable Property OAG_RecentCooldownHours Auto
GlobalVariable Property OAG_EnableArousalBridge Auto
GlobalVariable Property OAG_ArousalMult Auto
GlobalVariable Property OAG_DebugLogging Auto

Int Function GetVersion()
    return 2
EndFunction

Event OnConfigInit()
    ModName = "OAfterglow"
    SyncToGlobals()
EndEvent

Event OnGameReload()
    ModName = "OAfterglow"
    SyncToGlobals()
EndEvent

Event OnSettingChange(String a_ID)
    SyncToGlobals()
EndEvent

Function SyncToGlobals()
    SetBoolGlobal(OAG_EnableBuffs, GetModSettingBool("bEnableBuffs:General"))
    SetBoolGlobal(OAG_EnableMessages, GetModSettingBool("bEnableMessages:General"))
    SetBoolGlobal(OAG_PlayerOnly, GetModSettingBool("bPlayerOnly:General"))
    SetBoolGlobal(OAG_EnablePrefLocBonus, GetModSettingBool("bEnablePrefLocBonus:General"))

    SetFloatGlobal(OAG_ComfortGainMult, GetModSettingFloat("fComfortGainMult:Progression"))
    SetBoolGlobal(OAG_EnableDecay, GetModSettingBool("bEnableDecay:Progression"))
    SetIntGlobal(OAG_DecayGraceDays, GetModSettingInt("iDecayGraceDays:Progression"))
    SetFloatGlobal(OAG_RecentCooldownHours, GetModSettingFloat("fRecentCooldownHours:Progression"))

    SetBoolGlobal(OAG_EnableArousalBridge, GetModSettingBool("bEnableArousalBridge:Arousal"))
    SetFloatGlobal(OAG_ArousalMult, GetModSettingFloat("fArousalMult:Arousal"))

    SetBoolGlobal(OAG_DebugLogging, GetModSettingBool("bDebugLogging:Debug"))
EndFunction

Function SetBoolGlobal(GlobalVariable akGlobal, Bool abValue)
    if !akGlobal
        return
    endif
    if abValue
        akGlobal.SetValueInt(1)
    else
        akGlobal.SetValueInt(0)
    endif
EndFunction

Function SetIntGlobal(GlobalVariable akGlobal, Int aiValue)
    if akGlobal
        akGlobal.SetValueInt(aiValue)
    endif
EndFunction

Function SetFloatGlobal(GlobalVariable akGlobal, Float afValue)
    if akGlobal
        akGlobal.SetValue(afValue)
    endif
EndFunction

; =============================================================================
; MCM ACTION BUTTONS
; =============================================================================

Function ActionReRegister()
    if Controller
        Controller.Maintenance()
        ShowMessage("OAfterglow re-registered all OStim Standalone event listeners and refreshed soft integrations.", false, "OK")
    endif
EndFunction

Function ActionResetDefaults()
    Bool ok = ShowMessage("Reset all OAfterglow MCM settings back to their defaults?", true, "Reset", "Cancel")
    if !ok
        return
    endif

    SetModSettingBool("bEnableBuffs:General", true)
    SetModSettingBool("bEnableMessages:General", true)
    SetModSettingBool("bPlayerOnly:General", true)
    SetModSettingBool("bEnablePrefLocBonus:General", true)

    SetModSettingFloat("fComfortGainMult:Progression", 1.0)
    SetModSettingBool("bEnableDecay:Progression", true)
    SetModSettingInt("iDecayGraceDays:Progression", 14)
    SetModSettingFloat("fRecentCooldownHours:Progression", 24.0)

    SetModSettingBool("bEnableArousalBridge:Arousal", true)
    SetModSettingFloat("fArousalMult:Arousal", 1.0)

    SetModSettingBool("bDebugLogging:Debug", false)

    SyncToGlobals()
    RefreshMenu()
EndFunction

Function ActionPurgeAll()
    Bool ok = ShowMessage("Purge ALL stored OAfterglow NPC memory, comfort tiers, preferred locations, and active buffs? This cannot be undone.", true, "Purge All", "Cancel")
    if !ok
        return
    endif

    if Controller
        Controller.PurgeModData()
    endif
EndFunction
