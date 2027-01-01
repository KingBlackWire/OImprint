# OAfterglow.esp — ESL Plugin Record Blueprint

All Papyrus property names in `OAG_Controller.psc`, `OAG_PlayerAlias.psc`, and `OAG_MoodEffectScript.psc` intentionally match the exact EditorIDs below. After generating `OAfterglow.esp` (either via `tools/GenerateOAfterglowESP.pas` in SSEEdit or manually in Creation Kit), clicking **Auto-Fill All** on the attached scripts in Creation Kit binds every property automatically.

- **Plugin Filename:** `OAfterglow.esp`
- **Flags:** `ESL` (Light plugin — takes zero load order slots, FormIDs in `0x800–0xFFF` range)
- **Masters:** `Skyrim.esm` ONLY (OStim Standalone, PapyrusUtil, and OSL Aroused are accessed cleanly via Papyrus/ModEvents at runtime — zero extra ESM/ESP masters!)

---

## 1. Global Variables (`GLOB`)

| EditorID | Type | Initial Value | Purpose |
| :--- | :--- | :--- | :--- |
| `OAG_EnableMessages` | Short | `1` | `1` = show subtle aftermath observations, `0` = silent |
| `OAG_PlayerOnly` | Short | `1` | `1` = ignore NPC-only background OStim threads |
| `OAG_EnableArousalBridge` | Short | `1` | `1` = nudge OSL Aroused if installed, `0` = disable |
| `OAG_DebugLogging` | Short | `0` | `1` = print `[OAfterglow]` traces to `Papyrus.0.log` |

---

## 2. Factions (`FACT`)

| EditorID | Display Name | Ranks |
| :--- | :--- | :--- |
| `OAG_MoodFaction` | OAfterglow Mood | `0`: Neutral, `1`: Afterglow, `2`: Invigorated, `3`: Playful, `4`: Restless |
| `OAG_ComfortTierFaction` | OAfterglow Comfort Tier | `0`: Unfamiliar, `1`: Acquainted, `2`: Comfortable, `3`: Intimate, `4`: Devoted |
| `OAG_PreferredLocFaction` | OAfterglow Preferred Setting | `1`: Home, `2`: Inn, `3`: City, `4`: Wilderness, `5`: Dungeon, `6`: Bathhouse |

---

## 3. Magic Effects (`MGEF`)

All effects use **Casting Type:** `Fire and Forget`, **Delivery:** `Self`, **Flags:** `Recover`, `No Hit Event`, `No Area`, `No Death Dispel` (unchecked), `No Hit Effect` (no visual glow/shader spam).

### Stat Value Modifiers
| EditorID | Name | Archetype | Assoc. Actor Value | Hide in UI |
| :--- | :--- | :--- | :--- | :--- |
| `OAG_ME_Speechcraft` | Afterglow Poise | Value Modifier | `SpeechcraftMod` | No |
| `OAG_ME_StaminaRegen` | Renewed Vigor | Value Modifier | `StaminaRateMult` | No |
| `OAG_ME_MagickaRegen` | Clear Mind | Value Modifier | `MagickaRateMult` | No |
| `OAG_ME_HealthRegen` | Steady Vitality | Value Modifier | `HealthRateMult` | No |
| `OAG_ME_OneHanded` | Sharp Focus (One-Handed) | Value Modifier | `OneHandedMod` | No |
| `OAG_ME_TwoHanded` | Sharp Focus (Two-Handed) | Value Modifier | `TwoHandedMod` | No |
| `OAG_ME_Marksman` | Sharp Focus (Archery) | Value Modifier | `MarksmanMod` | No |
| `OAG_ME_HealthBonus` | Invigorated Resilience | Value Modifier | `Health` | No |

### NPC Mood Expiry Trackers (Zero-Polling Faction Cleanup)
| EditorID | Archetype | Hide in UI | Attached Script | Script Properties |
| :--- | :--- | :--- | :--- | :--- |
| `OAG_ME_MoodTrack_Afterglow` | Script | Yes | `OAG_MoodEffectScript` | `OAG_MoodFaction`, `ExpectedMoodRank = 1` |
| `OAG_ME_MoodTrack_Invigorated` | Script | Yes | `OAG_MoodEffectScript` | `OAG_MoodFaction`, `ExpectedMoodRank = 2` |
| `OAG_ME_MoodTrack_Playful` | Script | Yes | `OAG_MoodEffectScript` | `OAG_MoodFaction`, `ExpectedMoodRank = 3` |
| `OAG_ME_MoodTrack_Restless` | Script | Yes | `OAG_MoodEffectScript` | `OAG_MoodFaction`, `ExpectedMoodRank = 4` |

---

## 4. Spells (`SPEL`)

All spells use **Type:** `Spell`, **Cast Type:** `Fire and Forget`, **Delivery:** `Self`, **Base Cost:** `0`, **Flags:** `Manual Cost Calc`, `Ignore Resistance`, `No Absorb/Reflect`.
Durations are in real-time seconds (at default Skyrim `TimeScale = 20`, `180s = 1 in-game hour`).

### Player Buff Spells
| EditorID | In-Game Name | Effects (Magnitude / Duration) |
| :--- | :--- | :--- |
| `OAG_Buff_Player_Afterglow_Base` | Warm Afterglow | `OAG_ME_Speechcraft` (+6, 1080s), `OAG_ME_StaminaRegen` (+15, 1080s) |
| `OAG_Buff_Player_Afterglow_Deep` | Deep Afterglow | `OAG_ME_Speechcraft` (+12, 1080s), `OAG_ME_StaminaRegen` (+25, 1080s) |
| `OAG_Buff_Player_Invigorated_Base` | Invigorated | `OAG_ME_OneHanded` (+5, 900s), `OAG_ME_TwoHanded` (+5, 900s), `OAG_ME_Marksman` (+5, 900s), `OAG_ME_StaminaRegen` (+15, 900s) |
| `OAG_Buff_Player_Invigorated_Deep` | Deeply Invigorated | `OAG_ME_OneHanded` (+10, 900s), `OAG_ME_TwoHanded` (+10, 900s), `OAG_ME_Marksman` (+10, 900s), `OAG_ME_StaminaRegen` (+20, 900s) |
| `OAG_Buff_Player_Playful_Base` | Playful Spirits | `OAG_ME_Speechcraft` (+6, 900s), `OAG_ME_MagickaRegen` (+15, 900s) |
| `OAG_Buff_Player_Playful_Deep` | High Spirits | `OAG_ME_Speechcraft` (+12, 900s), `OAG_ME_MagickaRegen` (+25, 900s) |
| `OAG_Buff_Player_Restless` | Lingering Restlessness | `OAG_ME_StaminaRegen` (+10, 540s) |
| `OAG_Buff_Player_PreferredBonus` | In Their Element | `OAG_ME_StaminaRegen` (+10, 720s), `OAG_ME_MagickaRegen` (+10, 720s) |

### NPC / Follower Buff Spells
| EditorID | In-Game Name | Effects (Magnitude / Duration) |
| :--- | :--- | :--- |
| `OAG_Buff_NPC_Afterglow` | Companion Afterglow | `OAG_ME_HealthRegen` (+15, 1080s), `OAG_ME_StaminaRegen` (+15, 1080s), `OAG_ME_MoodTrack_Afterglow` (0, 1080s) |
| `OAG_Buff_NPC_Invigorated` | Companion Invigorated | `OAG_ME_StaminaRegen` (+15, 900s), `OAG_ME_HealthBonus` (+10, 900s), `OAG_ME_MoodTrack_Invigorated` (0, 900s) |
| `OAG_Buff_NPC_Playful` | Companion Playful | `OAG_ME_MagickaRegen` (+20, 900s), `OAG_ME_MoodTrack_Playful` (0, 900s) |
| `OAG_Buff_NPC_Restless` | Companion Restless | `OAG_ME_StaminaRegen` (+10, 540s), `OAG_ME_MoodTrack_Restless` (0, 540s) |
| `OAG_Buff_NPC_PreferredBonus` | Companion In Their Element | `OAG_ME_HealthRegen` (+10, 720s), `OAG_ME_StaminaRegen` (+10, 720s) |

---

## 5. Controller Quest (`QUST`)

- **EditorID:** `OAG_ControllerQuest`
- **Flags:** `Start Game Enabled` = Checked, `Run Once` = Unchecked, **Priority:** `50`
- **Quest Script:** `OAG_Controller` (click **Auto-Fill All** — binds all Factions, Globals, Spells, and Vanilla `LocType*` Keywords automatically!)
- **Quest Alias:**
  - **Alias Name:** `PlayerAlias`
  - **Fill Type:** `Specific Reference` → `Cell: (any)` → `Ref: PlayerRef ('Player' [00000014])`
  - **Alias Script:** `OAG_PlayerAlias` → set `Controller` property to `OAG_ControllerQuest`
