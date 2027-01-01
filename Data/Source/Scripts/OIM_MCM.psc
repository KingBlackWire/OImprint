Scriptname OIM_MCM extends MCM_ConfigBase
{
    OImprint - Lightweight MCM Helper bridge.
    Syncs persistent MCM Helper INI settings into OIM_* GlobalVariables on
    load and on any setting change, keeping OIM_Controller 100% decoupled
    from SkyUI / MCM Helper at runtime.
}

OIM_Controller Property Controller Auto

GlobalVariable Property OIM_EnableBuffs Auto
GlobalVariable Property OIM_EnableMessages Auto
GlobalVariable Property OIM_PlayerOnly Auto
GlobalVariable Property OIM_EnablePrefLocBonus Auto
GlobalVariable Property OIM_ComfortGainMult Auto
GlobalVariable Property OIM_EnableDecay Auto
GlobalVariable Property OIM_DecayGraceDays Auto
GlobalVariable Property OIM_RecentCooldownHours Auto
GlobalVariable Property OIM_EnableArousalBridge Auto
GlobalVariable Property OIM_ArousalMult Auto
GlobalVariable Property OIM_DebugLogging Auto

Int Function GetVersion()
    return 3
EndFunction

Event OnConfigInit()
    ModName = "OImprint"
    SyncToGlobals()
EndEvent

Event OnGameReload()
    ModName = "OImprint"
    SyncToGlobals()
EndEvent

Event OnSettingChange(String a_ID)
    SyncToGlobals()
EndEvent

Function SyncToGlobals()
    SetBoolGlobal(OIM_EnableBuffs, GetModSettingBool("bEnableBuffs:General"))
    SetBoolGlobal(OIM_EnableMessages, GetModSettingBool("bEnableMessages:General"))
    SetBoolGlobal(OIM_PlayerOnly, GetModSettingBool("bPlayerOnly:General"))
    SetBoolGlobal(OIM_EnablePrefLocBonus, GetModSettingBool("bEnablePrefLocBonus:General"))

    SetFloatGlobal(OIM_ComfortGainMult, GetModSettingFloat("fComfortGainMult:Progression"))
    SetBoolGlobal(OIM_EnableDecay, GetModSettingBool("bEnableDecay:Progression"))
    SetIntGlobal(OIM_DecayGraceDays, GetModSettingInt("iDecayGraceDays:Progression"))
    SetFloatGlobal(OIM_RecentCooldownHours, GetModSettingFloat("fRecentCooldownHours:Progression"))

    SetBoolGlobal(OIM_EnableArousalBridge, GetModSettingBool("bEnableArousalBridge:Arousal"))
    SetFloatGlobal(OIM_ArousalMult, GetModSettingFloat("fArousalMult:Arousal"))

    SetBoolGlobal(OIM_DebugLogging, GetModSettingBool("bDebugLogging:Debug"))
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
        ShowMessage("OImprint re-registered all OStim Standalone event listeners and refreshed soft integrations.", false, "OK")
    endif
EndFunction

Function ActionResetDefaults()
    Bool ok = ShowMessage("Reset all OImprint MCM settings back to their defaults?", true, "Reset", "Cancel")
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
    Bool ok = ShowMessage("Purge ALL stored OImprint NPC memory, comfort tiers, preferred locations, and active buffs? This cannot be undone.", true, "Purge All", "Cancel")
    if !ok
        return
    endif

    if Controller
        Controller.PurgeModData()
    endif
EndFunction
