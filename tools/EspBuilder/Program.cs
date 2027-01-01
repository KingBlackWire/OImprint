using Mutagen.Bethesda;
using Mutagen.Bethesda.Plugins;
using Mutagen.Bethesda.Plugins.Records;
using Mutagen.Bethesda.Skyrim;
using Mutagen.Bethesda.Strings;

namespace OImprintEspBuilder;

internal static class Program
{
    private static readonly ModKey SkyrimEsm = ModKey.FromNameAndExtension("Skyrim.esm");

    private static FormLink<ISkyrimMajorRecordGetter> SkyrimLink(uint id) =>
        new FormKey(SkyrimEsm, id).ToLink<ISkyrimMajorRecordGetter>();

    private static IFormLinkNullable<IPlacedGetter> PlayerRefLink =>
        new FormKey(SkyrimEsm, 0x000014).ToNullableLink<IPlacedGetter>();

    public static int Main(string[] args)
    {
        var outputPath = args.Length > 0 ? args[0] : Path.Combine("Data", "OImprint.esp");
        var outDir = Path.GetDirectoryName(Path.GetFullPath(outputPath));
        if (!string.IsNullOrEmpty(outDir))
            Directory.CreateDirectory(outDir);

        var mod = new SkyrimMod(ModKey.FromNameAndExtension("OImprint.esp"), SkyrimRelease.SkyrimSE);
        mod.ModHeader.Flags |= SkyrimModHeader.HeaderFlag.Small; // ESL-flagged light plugin
        mod.ModHeader.Author = "OImprint";
        mod.ModHeader.Description = "Lightweight, event-driven OStim Standalone NPC Mood & Aftermath Buffs (zero-bloat SKSE storage).";

        // 1. Config Globals (GLOB)
        var gEnableBuffs = AddShortGlobal(mod, "OIM_EnableBuffs", 1);
        var gEnableMessages = AddShortGlobal(mod, "OIM_EnableMessages", 1);
        var gPlayerOnly = AddShortGlobal(mod, "OIM_PlayerOnly", 1);
        var gEnablePrefLocBonus = AddShortGlobal(mod, "OIM_EnablePrefLocBonus", 1);
        var gComfortGainMult = AddFloatGlobal(mod, "OIM_ComfortGainMult", 1.0f);
        var gEnableDecay = AddShortGlobal(mod, "OIM_EnableDecay", 1);
        var gDecayGraceDays = AddShortGlobal(mod, "OIM_DecayGraceDays", 14);
        var gRecentCooldownHours = AddFloatGlobal(mod, "OIM_RecentCooldownHours", 24.0f);
        var gEnableArousal = AddShortGlobal(mod, "OIM_EnableArousalBridge", 1);
        var gArousalMult = AddFloatGlobal(mod, "OIM_ArousalMult", 1.0f);
        var gDebugLogging = AddShortGlobal(mod, "OIM_DebugLogging", 0);

        // 2. Exposed Factions (FACT)
        var fMood = AddFaction(mod, "OIM_MoodFaction", "OImprint Mood",
            ["Neutral", "Afterglow", "Invigorated", "Playful", "Restless"]);
        var fComfort = AddFaction(mod, "OIM_ComfortTierFaction", "OImprint Comfort Tier",
            ["Unfamiliar", "Acquainted", "Comfortable", "Intimate", "Devoted"]);
        var fPrefLoc = AddFaction(mod, "OIM_PreferredLocFaction", "OImprint Preferred Setting",
            ["None", "Home", "Inn", "City", "Wilderness", "Dungeon", "Bathhouse"]);

        // 3. Stat Value Modifier Magic Effects (MGEF)
        var meSpeech = AddStatMgef(mod, "OIM_ME_Speechcraft", "Afterglow Poise",
            ActorValue.SpeechcraftModifier, "Speechcraft increased by <mag> points.");
        var meStamRegen = AddStatMgef(mod, "OIM_ME_StaminaRegen", "Renewed Vigor",
            ActorValue.StaminaRateMult, "Stamina regenerates <mag>% faster.");
        var meMagRegen = AddStatMgef(mod, "OIM_ME_MagickaRegen", "Clear Mind",
            ActorValue.MagickaRateMult, "Magicka regenerates <mag>% faster.");
        var meHealthRegen = AddStatMgef(mod, "OIM_ME_HealthRegen", "Steady Vitality",
            ActorValue.HealRateMult, "Health regenerates <mag>% faster.");
        var me1H = AddStatMgef(mod, "OIM_ME_OneHanded", "Sharp Focus (1H)",
            ActorValue.OneHandedModifier, "One-handed attacks deal <mag>% more damage.");
        var me2H = AddStatMgef(mod, "OIM_ME_TwoHanded", "Sharp Focus (2H)",
            ActorValue.TwoHandedModifier, "Two-handed attacks deal <mag>% more damage.");
        var meMarksman = AddStatMgef(mod, "OIM_ME_Marksman", "Sharp Focus (Archery)",
            ActorValue.MarksmanModifier, "Bows deal <mag>% more damage.");
        var meHealthBonus = AddStatMgef(mod, "OIM_ME_HealthBonus", "Invigorated Resilience",
            ActorValue.Health, "Health increased by <mag> points.");

        // 4. Hidden NPC Mood Tracker Script Effects (auto-resets OIM_MoodFaction on expiry)
        var meTrackAfterglow = AddMoodTrackMgef(mod, "OIM_ME_MoodTrack_Afterglow", fMood, 1);
        var meTrackInvig = AddMoodTrackMgef(mod, "OIM_ME_MoodTrack_Invigorated", fMood, 2);
        var meTrackPlayful = AddMoodTrackMgef(mod, "OIM_ME_MoodTrack_Playful", fMood, 3);
        var meTrackRestless = AddMoodTrackMgef(mod, "OIM_ME_MoodTrack_Restless", fMood, 4);

        // 5. Player Timed Buff Spells (SPEL)
        var spPlAfterglowBase = AddSpell(mod, "OIM_Buff_Player_Afterglow_Base", "Warm Afterglow",
            [(meSpeech, 6f, 1080), (meStamRegen, 15f, 1080)]);
        var spPlAfterglowDeep = AddSpell(mod, "OIM_Buff_Player_Afterglow_Deep", "Deep Afterglow",
            [(meSpeech, 12f, 1080), (meStamRegen, 25f, 1080)]);

        var spPlInvigBase = AddSpell(mod, "OIM_Buff_Player_Invigorated_Base", "Invigorated",
            [(me1H, 5f, 900), (me2H, 5f, 900), (meMarksman, 5f, 900), (meStamRegen, 15f, 900)]);
        var spPlInvigDeep = AddSpell(mod, "OIM_Buff_Player_Invigorated_Deep", "Deeply Invigorated",
            [(me1H, 10f, 900), (me2H, 10f, 900), (meMarksman, 10f, 900), (meStamRegen, 20f, 900)]);

        var spPlPlayfulBase = AddSpell(mod, "OIM_Buff_Player_Playful_Base", "Playful Spirits",
            [(meSpeech, 6f, 900), (meMagRegen, 15f, 900)]);
        var spPlPlayfulDeep = AddSpell(mod, "OIM_Buff_Player_Playful_Deep", "High Spirits",
            [(meSpeech, 12f, 900), (meMagRegen, 25f, 900)]);

        var spPlRestless = AddSpell(mod, "OIM_Buff_Player_Restless", "Lingering Restlessness",
            [(meStamRegen, 10f, 540)]);
        var spPlPrefBonus = AddSpell(mod, "OIM_Buff_Player_PreferredBonus", "In Their Element",
            [(meStamRegen, 10f, 720), (meMagRegen, 10f, 720)]);

        // 6. NPC Timed Buff Spells (SPEL)
        var spNpcAfterglow = AddSpell(mod, "OIM_Buff_NPC_Afterglow", "Companion Afterglow",
            [(meHealthRegen, 15f, 1080), (meStamRegen, 15f, 1080), (meTrackAfterglow, 0f, 1080)]);
        var spNpcInvig = AddSpell(mod, "OIM_Buff_NPC_Invigorated", "Companion Invigorated",
            [(meStamRegen, 15f, 900), (meHealthBonus, 10f, 900), (meTrackInvig, 0f, 900)]);
        var spNpcPlayful = AddSpell(mod, "OIM_Buff_NPC_Playful", "Companion Playful",
            [(meMagRegen, 20f, 900), (meTrackPlayful, 0f, 900)]);
        var spNpcRestless = AddSpell(mod, "OIM_Buff_NPC_Restless", "Companion Restless",
            [(meStamRegen, 10f, 540), (meTrackRestless, 0f, 540)]);
        var spNpcPrefBonus = AddSpell(mod, "OIM_Buff_NPC_PreferredBonus", "Companion In Their Element",
            [(meHealthRegen, 10f, 720), (meStamRegen, 10f, 720)]);

        // 7. Controller Quest + PlayerAlias + Fully Wired VMAD
        var quest = mod.Quests.AddNew("OIM_ControllerQuest");
        quest.Name = "OImprint Controller";
        quest.Flags = Quest.Flag.StartGameEnabled;
        quest.Priority = 50;
        quest.NextAliasID = 1;

        var playerAlias = new QuestAlias
        {
            ID = 0,
            Type = QuestAlias.TypeEnum.Reference,
            Name = "PlayerAlias",
            ForcedReference = PlayerRefLink
        };
        quest.Aliases.Add(playerAlias);

        var controllerScript = new ScriptEntry { Name = "OIM_Controller" };
        // Factions
        AddObjProp(controllerScript, "OIM_MoodFaction", fMood);
        AddObjProp(controllerScript, "OIM_ComfortTierFaction", fComfort);
        AddObjProp(controllerScript, "OIM_PreferredLocFaction", fPrefLoc);
        // Globals
        AddObjProp(controllerScript, "OIM_EnableBuffs", gEnableBuffs);
        AddObjProp(controllerScript, "OIM_EnableMessages", gEnableMessages);
        AddObjProp(controllerScript, "OIM_PlayerOnly", gPlayerOnly);
        AddObjProp(controllerScript, "OIM_EnablePrefLocBonus", gEnablePrefLocBonus);
        AddObjProp(controllerScript, "OIM_ComfortGainMult", gComfortGainMult);
        AddObjProp(controllerScript, "OIM_EnableDecay", gEnableDecay);
        AddObjProp(controllerScript, "OIM_DecayGraceDays", gDecayGraceDays);
        AddObjProp(controllerScript, "OIM_RecentCooldownHours", gRecentCooldownHours);
        AddObjProp(controllerScript, "OIM_EnableArousalBridge", gEnableArousal);
        AddObjProp(controllerScript, "OIM_ArousalMult", gArousalMult);
        AddObjProp(controllerScript, "OIM_DebugLogging", gDebugLogging);
        // Player Spells
        AddObjProp(controllerScript, "OIM_Buff_Player_Afterglow_Base", spPlAfterglowBase);
        AddObjProp(controllerScript, "OIM_Buff_Player_Afterglow_Deep", spPlAfterglowDeep);
        AddObjProp(controllerScript, "OIM_Buff_Player_Invigorated_Base", spPlInvigBase);
        AddObjProp(controllerScript, "OIM_Buff_Player_Invigorated_Deep", spPlInvigDeep);
        AddObjProp(controllerScript, "OIM_Buff_Player_Playful_Base", spPlPlayfulBase);
        AddObjProp(controllerScript, "OIM_Buff_Player_Playful_Deep", spPlPlayfulDeep);
        AddObjProp(controllerScript, "OIM_Buff_Player_Restless", spPlRestless);
        AddObjProp(controllerScript, "OIM_Buff_Player_PreferredBonus", spPlPrefBonus);
        // NPC Spells
        AddObjProp(controllerScript, "OIM_Buff_NPC_Afterglow", spNpcAfterglow);
        AddObjProp(controllerScript, "OIM_Buff_NPC_Invigorated", spNpcInvig);
        AddObjProp(controllerScript, "OIM_Buff_NPC_Playful", spNpcPlayful);
        AddObjProp(controllerScript, "OIM_Buff_NPC_Restless", spNpcRestless);
        AddObjProp(controllerScript, "OIM_Buff_NPC_PreferredBonus", spNpcPrefBonus);
        // Vanilla Skyrim.esm Location Keywords
        AddLinkProp(controllerScript, "LocTypeInn", SkyrimLink(0x01CB87));
        AddLinkProp(controllerScript, "LocTypePlayerHouse", SkyrimLink(0x0FC1A3));
        AddLinkProp(controllerScript, "LocTypeHouse", SkyrimLink(0x01CB85));
        AddLinkProp(controllerScript, "LocTypeDwelling", SkyrimLink(0x0130DC));
        AddLinkProp(controllerScript, "LocTypeCity", SkyrimLink(0x013168));
        AddLinkProp(controllerScript, "LocTypeTown", SkyrimLink(0x013166));
        AddLinkProp(controllerScript, "LocTypeDungeon", SkyrimLink(0x0130DB));
        AddLinkProp(controllerScript, "LocTypeDraugrCrypt", SkyrimLink(0x0130E2));
        AddLinkProp(controllerScript, "LocTypeDwarvenAutomatons", SkyrimLink(0x0130E3));
        AddLinkProp(controllerScript, "LocTypeBanditCamp", SkyrimLink(0x0130DF));
        AddLinkProp(controllerScript, "LocTypeClearable", SkyrimLink(0x0F5E80));
        AddLinkProp(controllerScript, "LocTypeHabitation", SkyrimLink(0x039793));

        var aliasScript = new ScriptEntry { Name = "OIM_PlayerAlias" };
        AddObjProp(aliasScript, "Controller", quest);

        var qAdapter = new QuestAdapter
        {
            Version = 5,
            ObjectFormat = 2
        };
        qAdapter.Scripts.Add(controllerScript);
        qAdapter.Aliases.Add(new QuestFragmentAlias
        {
            Version = 5,
            ObjectFormat = 2,
            Property = new ScriptObjectProperty
            {
                Name = "",
                Flags = ScriptProperty.Flag.Edited,
                Object = quest.ToLink<ISkyrimMajorRecordGetter>(),
                Alias = 0
            },
            Scripts = { aliasScript }
        });
        quest.VirtualMachineAdapter = qAdapter;

        // 8. MCM Helper Quest (OIM_MCMQuest) — zero ESP master dependency on SkyUI/MCM Helper
        var mcmQuest = mod.Quests.AddNew("OIM_MCMQuest");
        mcmQuest.Name = "OImprint MCM";
        mcmQuest.Flags = Quest.Flag.StartGameEnabled;
        mcmQuest.Priority = 50;
        mcmQuest.NextAliasID = 1;

        mcmQuest.Aliases.Add(new QuestAlias
        {
            ID = 0,
            Type = QuestAlias.TypeEnum.Reference,
            Name = "PlayerAlias",
            ForcedReference = PlayerRefLink
        });

        var mcmScript = new ScriptEntry { Name = "OIM_MCM" };
        mcmScript.Properties.Add(new ScriptStringProperty
        {
            Name = "ModName",
            Flags = ScriptProperty.Flag.Edited,
            Data = "OImprint"
        });
        AddObjProp(mcmScript, "Controller", quest);
        AddObjProp(mcmScript, "OIM_EnableBuffs", gEnableBuffs);
        AddObjProp(mcmScript, "OIM_EnableMessages", gEnableMessages);
        AddObjProp(mcmScript, "OIM_PlayerOnly", gPlayerOnly);
        AddObjProp(mcmScript, "OIM_EnablePrefLocBonus", gEnablePrefLocBonus);
        AddObjProp(mcmScript, "OIM_ComfortGainMult", gComfortGainMult);
        AddObjProp(mcmScript, "OIM_EnableDecay", gEnableDecay);
        AddObjProp(mcmScript, "OIM_DecayGraceDays", gDecayGraceDays);
        AddObjProp(mcmScript, "OIM_RecentCooldownHours", gRecentCooldownHours);
        AddObjProp(mcmScript, "OIM_EnableArousalBridge", gEnableArousal);
        AddObjProp(mcmScript, "OIM_ArousalMult", gArousalMult);
        AddObjProp(mcmScript, "OIM_DebugLogging", gDebugLogging);

        var mcmAdapter = new QuestAdapter
        {
            Version = 5,
            ObjectFormat = 2
        };
        mcmAdapter.Scripts.Add(mcmScript);
        mcmAdapter.Aliases.Add(new QuestFragmentAlias
        {
            Version = 5,
            ObjectFormat = 2,
            Property = new ScriptObjectProperty
            {
                Name = "",
                Flags = ScriptProperty.Flag.Edited,
                Object = mcmQuest.ToLink<ISkyrimMajorRecordGetter>(),
                Alias = 0
            },
            Scripts = { new ScriptEntry { Name = "SKI_PlayerLoadGameAlias" } }
        });
        mcmQuest.VirtualMachineAdapter = mcmAdapter;

        mod.WriteToBinary(outputPath);
        Console.WriteLine($"Generated ESL-flagged plugin: {Path.GetFullPath(outputPath)} ({mod.EnumerateMajorRecords().Count()} records)");
        return 0;
    }

    private static GlobalShort AddShortGlobal(SkyrimMod mod, string edid, short value)
    {
        var g = new GlobalShort(mod.GetNextFormKey(edid), SkyrimRelease.SkyrimSE)
        {
            EditorID = edid,
            Data = value
        };
        mod.Globals.Add(g);
        return g;
    }

    private static GlobalFloat AddFloatGlobal(SkyrimMod mod, string edid, float value)
    {
        var g = new GlobalFloat(mod.GetNextFormKey(edid), SkyrimRelease.SkyrimSE)
        {
            EditorID = edid,
            Data = value
        };
        mod.Globals.Add(g);
        return g;
    }

    private static Faction AddFaction(SkyrimMod mod, string edid, string name, string[] rankNames)
    {
        var f = mod.Factions.AddNew(edid);
        f.Name = name;
        f.Flags = Faction.FactionFlag.HiddenFromPC;
        for (uint i = 0; i < rankNames.Length; i++)
        {
            f.Ranks.Add(new Rank
            {
                Number = i,
                Title = new GenderedItem<TranslatedString?>(rankNames[i], rankNames[i])
            });
        }
        return f;
    }

    private static MagicEffect AddStatMgef(SkyrimMod mod, string edid, string name, ActorValue av, string desc)
    {
        var me = mod.MagicEffects.AddNew(edid);
        me.Name = name;
        me.Description = desc;
        me.Flags = MagicEffect.Flag.Recover
                 | MagicEffect.Flag.NoHitEvent
                 | MagicEffect.Flag.NoArea
                 | MagicEffect.Flag.NoHitEffect;
        me.Archetype = new MagicEffectArchetype(MagicEffectArchetype.TypeEnum.ValueModifier)
        {
            ActorValue = av
        };
        me.CastType = CastType.FireAndForget;
        me.TargetType = TargetType.Self;
        return me;
    }

    private static MagicEffect AddMoodTrackMgef(SkyrimMod mod, string edid, Faction moodFaction, int expectedRank)
    {
        var me = mod.MagicEffects.AddNew(edid);
        me.Name = edid;
        me.Flags = MagicEffect.Flag.NoHitEvent
                 | MagicEffect.Flag.NoArea
                 | MagicEffect.Flag.NoHitEffect
                 | MagicEffect.Flag.HideInUI;
        me.Archetype = new MagicEffectArchetype(MagicEffectArchetype.TypeEnum.Script);
        me.CastType = CastType.FireAndForget;
        me.TargetType = TargetType.Self;

        var script = new ScriptEntry { Name = "OIM_MoodEffectScript" };
        AddObjProp(script, "OIM_MoodFaction", moodFaction);
        script.Properties.Add(new ScriptIntProperty
        {
            Name = "ExpectedMoodRank",
            Flags = ScriptProperty.Flag.Edited,
            Data = expectedRank
        });

        me.VirtualMachineAdapter = new VirtualMachineAdapter
        {
            Version = 5,
            ObjectFormat = 2,
            Scripts = { script }
        };
        return me;
    }

    private static Spell AddSpell(SkyrimMod mod, string edid, string name, (MagicEffect Effect, float Mag, int Dur)[] entries)
    {
        var sp = mod.Spells.AddNew(edid);
        sp.Name = name;
        sp.Description = "";
        sp.BaseCost = 0;
        sp.Type = SpellType.Spell;
        sp.CastType = CastType.FireAndForget;
        sp.TargetType = TargetType.Self;
        sp.Flags = SpellDataFlag.ManualCostCalc
                 | SpellDataFlag.IgnoreResistance
                 | SpellDataFlag.NoAbsorbOrReflect;

        foreach (var (effect, mag, dur) in entries)
        {
            sp.Effects.Add(new Effect
            {
                BaseEffect = effect.ToNullableLink(),
                Data = new EffectData
                {
                    Magnitude = mag,
                    Area = 0,
                    Duration = dur
                }
            });
        }
        return sp;
    }

    private static void AddObjProp(ScriptEntry script, string propName, ISkyrimMajorRecordGetter target)
    {
        script.Properties.Add(new ScriptObjectProperty
        {
            Name = propName,
            Flags = ScriptProperty.Flag.Edited,
            Object = target.ToLink<ISkyrimMajorRecordGetter>(),
            Alias = -1
        });
    }

    private static void AddLinkProp(ScriptEntry script, string propName, FormLink<ISkyrimMajorRecordGetter> target)
    {
        script.Properties.Add(new ScriptObjectProperty
        {
            Name = propName,
            Flags = ScriptProperty.Flag.Edited,
            Object = target,
            Alias = -1
        });
    }
}
