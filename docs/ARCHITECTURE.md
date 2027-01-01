# OAfterglow — Lightweight NPC Mood & Aftermath Buffs

**Working Title:** OAfterglow (`OAfterglow.esp`, ESL-flagged)
**Target:** Skyrim Special Edition / Anniversary Edition (1.5.97 / 1.6.x)
**Hard Requirements:** SKSE64, PapyrusUtil SE (`StorageUtil`), OStim Standalone (7.3.1+ for `OJSON` / `ostim_thread_end`)
**Optional Soft Integrations:** OSL Aroused (`OSLAroused.esp`, auto-detected at runtime — never an ESP master), Mantella / CHIM / Dialogue Mods (via clean Faction ranks)

---

## 1. Zero-Bloat Design Principles

1. **100% Event-Driven (Zero Polling Loops):**
   - Zero `RegisterForUpdate`, zero `RegisterForSingleUpdate` loops, and zero background cloak spells scanning nearby NPCs.
   - Code executes strictly when OStim fires `ostim_thread_start`, `ostim_thread_scenechanged`, `ostim_actor_orgasm`, or `ostim_thread_end`, plus a single `OnPlayerLoadGame` event to re-register listeners and detect optional plugins.
2. **SKSE Cosave Storage (`StorageUtil`):**
   - All per-NPC memory lives in the SKSE `.skse` cosave via `StorageUtil` under the `OAG_` prefix—no Papyrus quest arrays or persistent object references bloating `.ess` save files.
   - Includes a clean registry (`OAG_TrackedNPCs`) and one-call `OAG_Storage.PurgeAll()` helper for safe mid-save resets or uninstallation.
3. **Engine-Native Buff Timers:**
   - Temporary buffs are standard timed `Spell` / `MagicEffect` records handled natively by Skyrim's magic system.
   - When an NPC's aftermath buff expires, the engine fires `OnEffectFinish` once on `OAG_MoodEffectScript` to reset their temporary `OAG_MoodFaction` rank back to `0` (`Neutral`).
4. **Lazy Comfort Decay:**
   - Comfort scores do not tick down in a background loop. Instead, `OAG_LastTimestamp` (`Utility.GetCurrentGameTime()`) is read on the *next* interaction and gentle decay is applied only if more than 14 in-game days have elapsed.

---

## 2. Script Architecture (`Data/Source/Scripts/`)

| Script | Extends | Role |
| :--- | :--- | :--- |
| `OAG_Storage.psc` | `Hidden` | All `StorageUtil` reads/writes, per-NPC memory schema, lazy comfort decay, preferred location inference, transient thread cache, and clean uninstall purge. |
| `OAG_ArousalBridge.psc` | `Hidden` | Soft integration with `OSLAroused.esp` (detected via `Game.GetModByName`). Adjusts post-scene arousal dynamics when installed; silent no-op otherwise. |
| `OAG_Chatter.psc` | `Hidden` | Generates subtle, non-spammy third-person flavor messages conditioned on NPC name, Mood, Comfort Tier, and Preferred Location (toggleable via `OAG_EnableMessages`). |
| `OAG_Controller.psc` | `Quest` | Main event-driven brain: listens to OStim Standalone ModEvents, tracks thread tone/climaxes/location, resolves Mood + Comfort progression, updates Factions, casts scaled buffs, and triggers optional chatter & arousal nudges. |
| `OAG_PlayerAlias.psc` | `ReferenceAlias` | Attached to `PlayerRef` on the controller quest. Re-registers OStim ModEvents and refreshes soft integrations on `OnPlayerLoadGame`. |
| `OAG_MoodEffectScript.psc` | `ActiveMagicEffect` | Ultra-thin lifecycle hook attached to NPC aftermath mood effects. Resets `OAG_MoodFaction` to `0` (`Neutral`) on `OnEffectFinish` so no timer loops are ever needed. |

---

## 3. SKSE Storage Schema (`StorageUtil`)

### Per-NPC Persistent Keys (Stored on `Actor`)
| Key | Type | Description |
| :--- | :--- | :--- |
| `OAG_TotalEncounters` | `Int` | Total completed OStim encounters with the player. |
| `OAG_ComfortScore` | `Float` | `0.0` to `100.0` familiarity/comfort score. |
| `OAG_ComfortTier` | `Int` | `0` Unfamiliar (`0–14`), `1` Acquainted (`15–34`), `2` Comfortable (`35–59`), `3` Intimate (`60–84`), `4` Devoted (`85–100`). |
| `OAG_LastTimestamp` | `Float` | `Utility.GetCurrentGameTime()` of last completed encounter. |
| `OAG_LastMood` | `Int` | Last resolved mood ID (`1–4`). |
| `OAG_LastLocationCat` | `String` | Last encounter setting (`"Home"`, `"Inn"`, `"City"`, `"Wilderness"`, `"Dungeon"`, `"Bathhouse"`). |
| `OAG_PreferredLocation` | `String` | NPC's preferred setting (seeded deterministically by `ActorBase` FormID, then dynamically adapted from positive history). |
| `OAG_RecentLocations` | `StringList` | Rolling history of last 5 encounter location categories. |
| `OAG_RecentTone` | `String` | Last encounter tone (`"Tender"`, `"Passionate"`, `"Playful"`, `"Unfinished"`). |

### Transient Thread Cache (Global `None` key, wiped immediately in `ostim_thread_end`)
| Key Pattern | Type | Description |
| :--- | :--- | :--- |
| `OAG_Th_<ID>_Actors` | `FormList` | Snapshot of actors captured at `ostim_thread_start`. |
| `OAG_Th_<ID>_LocCat` | `String` | Classified location category at thread start. |
| `OAG_Th_<ID>_Tender` | `Int` | Count of gentle/romantic/sensual scenes observed. |
| `OAG_Th_<ID>_Passionate` | `Int` | Count of intense/passionate/rough scenes observed. |
| `OAG_Th_<ID>_Playful` | `Int` | Count of playful/oral/teasing scenes observed. |
| `OAG_Th_<ID>_Scenes` | `Int` | Total scene transitions observed in this thread. |
| `OAG_Th_<ID>_Orgasm_<FormID>` | `Int` | Climax count for each actor in this thread. |

---

## 4. Moods, Buffs & Faction Ranks

### Exposed Factions (Readable by Dialogue Mods, Mantella, CHIM, & xEdit Conditions)
- **`OAG_MoodFaction`** (Temporary — resets to `0` when buff expires):
  - `0` = Neutral
  - `1` = **Afterglow** (Warm, relaxed, steady)
  - `2` = **Invigorated** (Energized, bold, focused)
  - `3` = **Playful** (Lighthearted, charming, witty)
  - `4` = **Restless** (Interrupted / lingering tension)
- **`OAG_ComfortTierFaction`** (Persistent):
  - `0` = Unfamiliar, `1` = Acquainted, `2` = Comfortable, `3` = Intimate, `4` = Devoted
- **`OAG_PreferredLocFaction`** (Persistent):
  - `1` = Home, `2` = Inn, `3` = City, `4` = Wilderness, `5` = Dungeon, `6` = Bathhouse

### Subtle Aftermath Buffs (Scaled by Comfort Tier)
Buff magnitude scales smoothly across two clean Spell tiers (Base: Tiers `0–1`, Deepened: Tiers `2–4`, plus a subtle **Preferred Setting** bonus effect if the encounter took place in the NPC's favorite setting):

| Mood | Trigger Condition | Player Buff (Base / Deepened) | NPC / Follower Buff | OSL Aroused Nudge (Optional) |
| :--- | :--- | :--- | :--- | :--- |
| **Afterglow** | Mutual/NPC climax + Tender tone (or Home/Bathhouse) | `+6% / +12%` Speechcraft & `+15% / +25%` Stamina Regen (6h) | `+15%` Health & Stamina Regen (6h) | Calming settle (`-8.0`, or `-4.0` at Devoted) |
| **Invigorated** | NPC climax + Passionate tone (or Wilderness/Dungeon) | `+5% / +10%` One-Handed, Two-Handed & Archery + `+15%` Stamina Regen (5h) | `+15%` Stamina Regen & `+10` Health (5h) | Energized baseline (`+3.0`) |
| **Playful** | NPC climax + Playful tone (or Inn/City) | `+6% / +12%` Speechcraft & `+15% / +25%` Magicka Regen (5h) | `+20%` Magicka Regen (5h) | Light spark (`+5.0`) |
| **Restless** | Thread ended with `0` climaxes for NPC | `+10%` Stamina Regen (3h) | `+10%` Stamina Regen (3h) | Lingering tension (`+14.0`) |
| **In Their Element** *(Bonus)* | Encounter happened in NPC's Preferred Location | `+10%` Stamina & Magicka Regen (4h) + `+35%` Comfort gain | `+10%` Health & Stamina Regen (4h) | Subtle warmth (`+4.0`) |
