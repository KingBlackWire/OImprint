# OAfterglow — Lightweight NPC Mood & Aftermath Buffs

A zero-bloat, 100% event-driven **OStim Standalone** addon for Skyrim Special Edition / Anniversary Edition.

Instead of heavy Papyrus polling loops or sprawling overhaul frameworks, **OAfterglow** listens strictly to OStim Standalone's native ModEvents, stores compact per-NPC memory in the SKSE cosave (`StorageUtil`), and triggers subtle, balanced aftermath buffs, mood factions, optional understated flavor observations, and optional **OSL Aroused** nudges.

---

## Features

- **Zero-Bloat, Zero-Polling Architecture:** No `OnUpdate` loops, no background cloak spells, and no `.ess` save-file script arrays.
- **Per-NPC SKSE Cosave Memory (`StorageUtil`):**
  - **Recent interactions & lazy decay:** Remembers total encounters and time since last encounter without background timers.
  - **Comfort Tier (`0` Unfamiliar → `4` Devoted):** Grows organically over positive encounters and deepens aftermath buff potency.
  - **Preferred Setting:** Deterministically seeded per NPC so everyone has personality on encounter #1, then dynamically adapts if you share 3+ positive moments in a favorite setting (`Home`, `Inn`, `City`, `Wilderness`, `Dungeon`, or `Bathhouse`).
- **Four Subtle Aftermath Moods & Engine-Native Timed Buffs:**
  - **Afterglow** — Speechcraft + Stamina Regen (Player), Health/Stamina Regen (Follower).
  - **Invigorated** — Light melee/archery focus + Stamina Regen (Player), Stamina Regen & Vitality (Follower).
  - **Playful** — Speechcraft + Magicka Regen (Player), Magicka Regen (Follower).
  - **Restless** — Triggered if a scene ends with no climax for the NPC; subtle restless energy rather than a punishing debuff.
  - **In Their Element** — Extra synergy bonus when the encounter takes place in the NPC's preferred location.
- **Dialogue & AI Mod Ready:** Exposes clean Faction ranks (`OAG_MoodFaction`, `OAG_ComfortTierFaction`, `OAG_PreferredLocFaction`) that automatically reset when buffs expire—readable natively by Mantella, CHIM, or custom dialogue conditions.
- **Soft OSL Aroused Integration:** Auto-detected at runtime via `Game.GetModByName("OSLAroused.esp")` with zero hard ESP master requirement.

---

## Requirements

- **Skyrim Special Edition / Anniversary Edition** (1.5.97 or 1.6.x)
- **SKSE64**
- **PapyrusUtil SE** (for `StorageUtil` SKSE cosave storage — already required by OStim Standalone)
- **OStim Standalone** (7.3.1+ recommended for `OJSON` support)
- *(Optional / Recommended)* **SkyUI + MCM Helper** (for the in-game MCM menu; zero hard ESP master required)
- *(Optional)* **OSL Aroused** (auto-detected)

---

## Project Layout

```text
a:\Project Life\
├── Data\
│   └── Source\Scripts\
│       ├── OAG_Storage.psc          # SKSE StorageUtil schema & lazy decay
│       ├── OAG_ArousalBridge.psc    # Soft OSL Aroused integration
│       ├── OAG_Chatter.psc          # Subtle third-person aftermath notes
│       ├── OAG_MoodEffectScript.psc # Engine-native Mood Faction expiry hook
│       ├── OAG_PlayerAlias.psc      # OnPlayerLoadGame event re-registration
│       └── OAG_Controller.psc       # Main OStim event listener & buff engine
├── docs\
│   ├── ARCHITECTURE.md              # Full design & SKSE storage schema
│   └── PLUGIN_RECORDS.md            # Complete ESL plugin record blueprint
├── tools\
│   ├── GenerateOAfterglowESP.pas    # 1-click SSEEdit ESL plugin generator
│   ├── Build-Mod.ps1                # Papyrus compiler & MO2 zip packager
│   └── stubs\                       # Compile-time API headers (never shipped)
└── OAfterglow.ppj                   # Pyro Papyrus project file
```

---

## Build & Setup Steps

### 1. Compile the Papyrus Scripts
Make sure **Creation Kit SE** (and its extracted `Scripts.zip` + SKSE64 `.psc` scripts) are installed, then run:

```powershell
.\tools\Build-Mod.ps1 -SkyrimDir "C:\Program Files (x86)\Steam\steamapps\common\Skyrim Special Edition"
```

*(If you use **Pyro**, you can alternatively compile directly via `OAfterglow.ppj`.)*

### 2. Generate `OAfterglow.esp` (ESL-Flagged)
1. Copy `tools\GenerateOAfterglowESP.pas` into your `SSEEdit\Edit Scripts\` folder.
2. Launch **SSEEdit** with only `Skyrim.esm` loaded.
3. Right-click `Skyrim.esm` → **Apply Script** → choose `GenerateOAfterglowESP` → **OK**.
4. Save and close SSEEdit, then copy `OAfterglow.esp` into `Data\OAfterglow.esp`.

### 3. Attach Scripts in Creation Kit (1-Click Auto-Fill)
Because every Papyrus property matches its exact EditorID, wiring takes under 2 minutes:
1. Open `OAfterglow.esp` as the **Active File** in Creation Kit (with compiled `OAG_*.pex` in `Data\Scripts\`).
2. Open **`OAG_ControllerQuest`**:
   - **Scripts tab:** Add `OAG_Controller` → open **Properties** → click **Auto-Fill All**.
   - **Quest Aliases tab:** Open `PlayerAlias` → Add script `OAG_PlayerAlias` → set `Controller` property to `OAG_ControllerQuest`.
3. Open the 4 `OAG_ME_MoodTrack_*` Magic Effects and add `OAG_MoodEffectScript`:
   - Click **Auto-Fill All** (binds `OAG_MoodFaction`), then set `ExpectedMoodRank` to `1` (Afterglow), `2` (Invigorated), `3` (Playful), or `4` (Restless).
4. Save `OAfterglow.esp`.

### 4. Package for MO2 / Vortex
```powershell
.\tools\Build-Mod.ps1 -SkyrimDir "<Skyrim SE path>" -Package
```
Install `dist\OAfterglow-v0.1.0.zip` in Mod Organizer 2 or Vortex.

---

## In-Game MCM & Console Commands

With **SkyUI + MCM Helper** installed, open **Mod Configuration → OAfterglow** to tune every behavior live (persisted across saves via `MCM\Settings\OAfterglow.ini`):

- **General & Immersion:** Enable/disable aftermath buffs, preferred location synergy, subtle flavor notes, and player-only tracking.
- **Comfort Progression & Decay:** Comfort gain multiplier (`0.25x–3.00x`), recent encounter window (`0–72h`), toggle lazy decay, and decay grace days (`1–60d`).
- **OSL Aroused (Optional):** Toggle arousal bridge and scale nudge strength (`0.25x–2.50x`).
- **Maintenance:** Debug Papyrus logging, Re-Register OStim Events, Reset Defaults, and 1-click **Purge All Stored NPC Memory** (with confirmation dialog).

Without MCM Helper, all settings remain tunable via console globals (`OAG_EnableBuffs`, `OAG_EnableMessages`, `OAG_PlayerOnly`, `OAG_EnablePrefLocBonus`, `OAG_ComfortGainMult`, `OAG_EnableDecay`, `OAG_DecayGraceDays`, `OAG_RecentCooldownHours`, `OAG_EnableArousalBridge`, `OAG_ArousalMult`, `OAG_DebugLogging`).

### Verification Checklist
1. Load a save with OStim Standalone + OAfterglow enabled and set `set OAG_DebugLogging to 1`.
2. Start a short OStim scene with a follower inside an Inn and trigger climax, then end the scene.
3. Verify:
   - A single subtle aftermath notification appears (and no spam).
   - **Active Effects** menu shows the timed aftermath buff (`Warm Afterglow` / `Playful Spirits` / `Invigorated`, plus `In Their Element` if it matched their preferred setting).
   - Clicking the NPC in console and running `getfactionrank <OAG_MoodFaction FormID>` returns `1–4`, and `getfactionrank <OAG_ComfortTierFaction FormID>` returns `0–4`.
   - Wait for the buff timer to expire (or wait 6 in-game hours) and verify `OAG_MoodFaction` resets cleanly to `0`.
   - Save and reload, then start a second scene to verify Comfort progression persists cleanly in the `.skse` cosave.
