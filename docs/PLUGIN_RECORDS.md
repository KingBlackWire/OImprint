# OImprint.esp — ESL Plugin Record Blueprint

All Papyrus property names in `OIM_Controller.psc`, `OIM_PlayerAlias.psc`, and `OIM_MoodEffectScript.psc` intentionally match the exact EditorIDs below. After generating `OImprint.esp` (either via `tools/GenerateOImprintESP.pas` in SSEEdit or manually in Creation Kit), clicking **Auto-Fill All** on the attached scripts in Creation Kit binds every property automatically.

- **Plugin Filename:** `OImprint.esp`
- **Flags:** `ESL` (Light plugin — takes zero load order slots, FormIDs in `0x800–0xFFF` range)
- **Masters:** `Skyrim.esm` ONLY (OStim Standalone, PapyrusUtil, and OSL Aroused are accessed cleanly via Papyrus/ModEvents at runtime — zero extra ESM/ESP masters!)

---

## 1. Global Variables (`GLOB`)

| EditorID | Type | Initial Value | Purpose |
| :--- | :--- | :--- | :--- |
| `OIM_EnableMessages` | Short | `1` | `1` = show subtle aftermath observations, `0` = silent |
| `OIM_PlayerOnly` | Short | `1` | `1` = ignore NPC-only background OStim threads |
| `OIM_EnableArousalBridge` | Short | `1` | `1` = nudge OSL Aroused if installed, `0` = disable |
| `OIM_DebugLogging` | Short | `0` | `1` = print `[OImprint]` traces to `Papyrus.0.log` |

---

## 2. Factions (`FACT`)

| EditorID | Display Name | Ranks |
| :--- | :--- | :--- |
| `OIM_MoodFaction` | OImprint Mood | `0`: Neutral, `1`: Afterglow, `2`: Invigorated, `3`: Playful, `4`: Restless |
| `OIM_ComfortTierFaction` | OImprint Comfort Tier | `0`: Unfamiliar, `1`: Acquainted, `2`: Comfortable, `3`: Intimate, `4`: Devoted |
| `OIM_PreferredLocFaction` | OImprint Preferred Setting | `1`: Home, `2`: Inn, `3`: City, `4`: Wilderness, `5`: Dungeon, `6`: Bathhouse |

---

## 3. Magic Effects (`MGEF`)

All effects use **Casting Type:** `Fire and Forget`, **Delivery:** `Self`, **Flags:** `Recover`, `No Hit Event`, `No Area`, `No Death Dispel` (unchecked), `No Hit Effect` (no visual glow/shader spam).

### Stat Value Modifiers
| EditorID | Name | Archetype | Assoc. Actor Value | Hide in UI |
| :--- | :--- | :--- | :--- | :--- |
| `OIM_ME_Speechcraft` | Afterglow Poise | Value Modifier | `SpeechcraftMod` | No |
| `OIM_ME_StaminaRegen` | Renewed Vigor | Value Modifier | `StaminaRateMult` | No |
| `OIM_ME_MagickaRegen` | Clear Mind | Value Modifier | `MagickaRateMult` | No |
| `OIM_ME_HealthRegen` | Steady Vitality | Value Modifier | `HealthRateMult` | No |
| `OIM_ME_OneHanded` | Sharp Focus (One-Handed) | Value Modifier | `OneHandedMod` | No |
| `OIM_ME_TwoHanded` | Sharp Focus (Two-Handed) | Value Modifier | `TwoHandedMod` | No |
| `OIM_ME_Marksman` | Sharp Focus (Archery) | Value Modifier | `MarksmanMod` | No |
| `OIM_ME_HealthBonus` | Invigorated Resilience | Value Modifier | `Health` | No |

### NPC Mood Expiry Trackers (Zero-Polling Faction Cleanup)
| EditorID | Archetype | Hide in UI | Attached Script | Script Properties |
| :--- | :--- | :--- | :--- | :--- |
| `OIM_ME_MoodTrack_Afterglow` | Script | Yes | `OIM_MoodEffectScript` | `OIM_MoodFaction`, `ExpectedMoodRank = 1` |
| `OIM_ME_MoodTrack_Invigorated` | Script | Yes | `OIM_MoodEffectScript` | `OIM_MoodFaction`, `ExpectedMoodRank = 2` |
| `OIM_ME_MoodTrack_Playful` | Script | Yes | `OIM_MoodEffectScript` | `OIM_MoodFaction`, `ExpectedMoodRank = 3` |
| `OIM_ME_MoodTrack_Restless` | Script | Yes | `OIM_MoodEffectScript` | `OIM_MoodFaction`, `ExpectedMoodRank = 4` |

---

## 4. Spells (`SPEL`)

All spells use **Type:** `Spell`, **Cast Type:** `Fire and Forget`, **Delivery:** `Self`, **Base Cost:** `0`, **Flags:** `Manual Cost Calc`, `Ignore Resistance`, `No Absorb/Reflect`.
Durations are in real-time seconds (at default Skyrim `TimeScale = 20`, `180s = 1 in-game hour`).

### Player Buff Spells
| EditorID | In-Game Name | Effects (Magnitude / Duration) |
| :--- | :--- | :--- |
| `OIM_Buff_Player_Afterglow_Base` | Warm Afterglow | `OIM_ME_Speechcraft` (+6, 1080s), `OIM_ME_StaminaRegen` (+15, 1080s) |
| `OIM_Buff_Player_Afterglow_Deep` | Deep Afterglow | `OIM_ME_Speechcraft` (+12, 1080s), `OIM_ME_StaminaRegen` (+25, 1080s) |
| `OIM_Buff_Player_Invigorated_Base` | Invigorated | `OIM_ME_OneHanded` (+5, 900s), `OIM_ME_TwoHanded` (+5, 900s), `OIM_ME_Marksman` (+5, 900s), `OIM_ME_StaminaRegen` (+15, 900s) |
| `OIM_Buff_Player_Invigorated_Deep` | Deeply Invigorated | `OIM_ME_OneHanded` (+10, 900s), `OIM_ME_TwoHanded` (+10, 900s), `OIM_ME_Marksman` (+10, 900s), `OIM_ME_StaminaRegen` (+20, 900s) |
| `OIM_Buff_Player_Playful_Base` | Playful Spirits | `OIM_ME_Speechcraft` (+6, 900s), `OIM_ME_MagickaRegen` (+15, 900s) |
| `OIM_Buff_Player_Playful_Deep` | High Spirits | `OIM_ME_Speechcraft` (+12, 900s), `OIM_ME_MagickaRegen` (+25, 900s) |
| `OIM_Buff_Player_Restless` | Lingering Restlessness | `OIM_ME_StaminaRegen` (+10, 540s) |
| `OIM_Buff_Player_PreferredBonus` | In Their Element | `OIM_ME_StaminaRegen` (+10, 720s), `OIM_ME_MagickaRegen` (+10, 720s) |

### NPC / Follower Buff Spells
| EditorID | In-Game Name | Effects (Magnitude / Duration) |
| :--- | :--- | :--- |
| `OIM_Buff_NPC_Afterglow` | Companion Afterglow | `OIM_ME_HealthRegen` (+15, 1080s), `OIM_ME_StaminaRegen` (+15, 1080s), `OIM_ME_MoodTrack_Afterglow` (0, 1080s) |
| `OIM_Buff_NPC_Invigorated` | Companion Invigorated | `OIM_ME_StaminaRegen` (+15, 900s), `OIM_ME_HealthBonus` (+10, 900s), `OIM_ME_MoodTrack_Invigorated` (0, 900s) |
| `OIM_Buff_NPC_Playful` | Companion Playful | `OIM_ME_MagickaRegen` (+20, 900s), `OIM_ME_MoodTrack_Playful` (0, 900s) |
| `OIM_Buff_NPC_Restless` | Companion Restless | `OIM_ME_StaminaRegen` (+10, 540s), `OIM_ME_MoodTrack_Restless` (0, 540s) |
| `OIM_Buff_NPC_PreferredBonus` | Companion In Their Element | `OIM_ME_HealthRegen` (+10, 720s), `OIM_ME_StaminaRegen` (+10, 720s) |

---

## 5. Controller Quest (`QUST`)

- **EditorID:** `OIM_ControllerQuest`
- **Flags:** `Start Game Enabled` = Checked, `Run Once` = Unchecked, **Priority:** `50`
- **Quest Script:** `OIM_Controller` (click **Auto-Fill All** — binds all Factions, Globals, Spells, and Vanilla `LocType*` Keywords automatically!)
- **Quest Alias:**
  - **Alias Name:** `PlayerAlias`
  - **Fill Type:** `Specific Reference` → `Cell: (any)` → `Ref: PlayerRef ('Player' [00000014])`
  - **Alias Script:** `OIM_PlayerAlias` → set `Controller` property to `OIM_ControllerQuest`
