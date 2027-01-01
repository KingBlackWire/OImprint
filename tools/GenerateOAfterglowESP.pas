{
  OAfterglow — SSEEdit (xEdit) Automated ESL Plugin Generator
  -----------------------------------------------------------
  Generates a clean, ESL-flagged OAfterglow.esp with Skyrim.esm as its ONLY
  master, creating all Globals, Factions, Magic Effects, Spells, and the
  Controller Quest + PlayerAlias.

  Usage:
    1. Copy this file to your SSEEdit\Edit Scripts\ folder.
    2. Open SSEEdit with Skyrim.esm loaded.
    3. Right-click Skyrim.esm -> Apply Script -> GenerateOAfterglowESP.
    4. Save OAfterglow.esp, then open it once in Creation Kit (after compiling
       the Papyrus scripts) to attach OAG_Controller / OAG_PlayerAlias /
       OAG_MoodEffectScript and click "Auto-Fill All" on each script.
}
unit GenerateOAfterglowESP;

var
  ModFile: IInterface;

function CreateRecord(aGroupSig, aEdid, aName: string): IInterface;
var
  grp, rec: IInterface;
begin
  grp := GroupBySignature(ModFile, aGroupSig);
  if not Assigned(grp) then
    grp := Add(ModFile, aGroupSig, True);
  rec := Add(grp, aGroupSig, True);
  SetEditorID(rec, aEdid);
  if aName <> '' then
    SetElementEditValues(rec, 'FULL', aName);
  Result := rec;
end;

function CreateGlobal(aEdid: string; aValue: string): IInterface;
var
  rec: IInterface;
begin
  rec := CreateRecord('GLOB', aEdid, '');
  SetElementEditValues(rec, 'FNAM', 'Short');
  SetElementEditValues(rec, 'FLTV', aValue);
  Result := rec;
end;

function CreateFaction(aEdid, aName: string; aRanks: TStringList): IInterface;
var
  rec, ranksEl, r: IInterface;
  i: integer;
begin
  rec := CreateRecord('FACT', aEdid, aName);
  SetElementEditValues(rec, 'DATA\Flags\Hidden from NPC', '1');
  if Assigned(aRanks) and (aRanks.Count > 0) then begin
    ranksEl := Add(rec, 'Ranks', True);
    for i := 0 to aRanks.Count - 1 do begin
      if i = 0 then
        r := ElementByIndex(ranksEl, 0)
      else
        r := ElementAssign(ranksEl, HighInteger, nil, False);
      SetElementEditValues(r, 'RNAM', IntToStr(i));
      SetElementEditValues(r, 'MNAM', aRanks[i]);
      SetElementEditValues(r, 'FNAM', aRanks[i]);
    end;
  end;
  Result := rec;
end;

function CreateStatMGEF(aEdid, aName, aAssocAV, aDesc: string): IInterface;
var
  rec: IInterface;
begin
  rec := CreateRecord('MGEF', aEdid, aName);
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\Recover', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Hit Event', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Area', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Hit Effect', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Archtype', 'Value Modifier');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Casting Type', 'Fire and Forget');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Delivery', 'Self');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Assoc. Item', aAssocAV);
  SetElementEditValues(rec, 'DNAM', aDesc);
  Result := rec;
end;

function CreateScriptMGEF(aEdid, aName: string): IInterface;
var
  rec: IInterface;
begin
  rec := CreateRecord('MGEF', aEdid, aName);
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Hit Event', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Area', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\No Hit Effect', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Flags\Hide in UI', '1');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Archtype', 'Script');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Casting Type', 'Fire and Forget');
  SetElementEditValues(rec, 'Magic Effect Data\DATA\Delivery', 'Self');
  Result := rec;
end;

function CreateSpell(aEdid, aName: string): IInterface;
var
  rec: IInterface;
begin
  rec := CreateRecord('SPEL', aEdid, aName);
  SetElementEditValues(rec, 'SPIT\Type', 'Spell');
  SetElementEditValues(rec, 'SPIT\Cast Type', 'Fire and Forget');
  SetElementEditValues(rec, 'SPIT\Target Type', 'Self');
  SetElementEditValues(rec, 'SPIT\Flags\Manual Cost Calc', '1');
  SetElementEditValues(rec, 'SPIT\Flags\Ignore Resistance', '1');
  SetElementEditValues(rec, 'SPIT\Flags\No Absorb/Reflect', '1');
  SetElementEditValues(rec, 'SPIT\Base Cost', '0');
  Result := rec;
end;

procedure AddSpellEffect(aSpell, aMgef: IInterface; aMag: string; aDur: string);
var
  effects, eff: IInterface;
begin
  effects := ElementByPath(aSpell, 'Effects');
  if not Assigned(effects) then begin
    effects := Add(aSpell, 'Effects', True);
    eff := ElementByIndex(effects, 0);
  end else
    eff := ElementAssign(effects, HighInteger, nil, False);

  SetElementEditValues(eff, 'EFID', Name(aMgef));
  SetElementEditValues(eff, 'EFIT\Magnitude', aMag);
  SetElementEditValues(eff, 'EFIT\Area', '0');
  SetElementEditValues(eff, 'EFIT\Duration', aDur);
end;

function Initialize: integer;
var
  ranks: TStringList;
  meSpeech, meStamRegen, meMagRegen, meHealthRegen: IInterface;
  me1H, me2H, meMarksman, meHealthBonus: IInterface;
  meTrackAfterglow, meTrackInvig, meTrackPlayful, meTrackRestless: IInterface;
  sp, qust, aliases, aliasEl: IInterface;
begin
  Result := 0;

  ModFile := AddNewFileName('OAfterglow.esp', True);
  if not Assigned(ModFile) then begin
    AddMessage('ERROR: Could not create OAfterglow.esp.');
    Result := 1;
    Exit;
  end;

  AddMasterIfMissing(ModFile, 'Skyrim.esm');
  SetElementEditValues(ElementByIndex(ModFile, 0), 'Record Header\Record Flags\ESL', '1');

  // 1. Globals
  CreateGlobal('OAG_EnableMessages', '1');
  CreateGlobal('OAG_PlayerOnly', '1');
  CreateGlobal('OAG_EnableArousalBridge', '1');
  CreateGlobal('OAG_DebugLogging', '0');

  // 2. Factions
  ranks := TStringList.Create;
  try
    ranks.Add('Neutral');
    ranks.Add('Afterglow');
    ranks.Add('Invigorated');
    ranks.Add('Playful');
    ranks.Add('Restless');
    CreateFaction('OAG_MoodFaction', 'OAfterglow Mood', ranks);

    ranks.Clear;
    ranks.Add('Unfamiliar');
    ranks.Add('Acquainted');
    ranks.Add('Comfortable');
    ranks.Add('Intimate');
    ranks.Add('Devoted');
    CreateFaction('OAG_ComfortTierFaction', 'OAfterglow Comfort Tier', ranks);

    ranks.Clear;
    ranks.Add('None');
    ranks.Add('Home');
    ranks.Add('Inn');
    ranks.Add('City');
    ranks.Add('Wilderness');
    ranks.Add('Dungeon');
    ranks.Add('Bathhouse');
    CreateFaction('OAG_PreferredLocFaction', 'OAfterglow Preferred Setting', ranks);
  finally
    ranks.Free;
  end;

  // 3. Magic Effects
  meSpeech      := CreateStatMGEF('OAG_ME_Speechcraft',  'Afterglow Poise',       'SpeechcraftMod',  'Speechcraft increased by <mag> points.');
  meStamRegen   := CreateStatMGEF('OAG_ME_StaminaRegen', 'Renewed Vigor',         'StaminaRateMult', 'Stamina regenerates <mag>% faster.');
  meMagRegen    := CreateStatMGEF('OAG_ME_MagickaRegen', 'Clear Mind',            'MagickaRateMult', 'Magicka regenerates <mag>% faster.');
  meHealthRegen := CreateStatMGEF('OAG_ME_HealthRegen',  'Steady Vitality',       'HealthRateMult',  'Health regenerates <mag>% faster.');
  me1H          := CreateStatMGEF('OAG_ME_OneHanded',    'Sharp Focus (1H)',      'OneHandedMod',    'One-handed attacks deal <mag>% more damage.');
  me2H          := CreateStatMGEF('OAG_ME_TwoHanded',    'Sharp Focus (2H)',      'TwoHandedMod',    'Two-handed attacks deal <mag>% more damage.');
  meMarksman    := CreateStatMGEF('OAG_ME_Marksman',     'Sharp Focus (Archery)', 'MarksmanMod',     'Bows deal <mag>% more damage.');
  meHealthBonus := CreateStatMGEF('OAG_ME_HealthBonus',  'Invigorated Resilience','Health',          'Health increased by <mag> points.');

  meTrackAfterglow := CreateScriptMGEF('OAG_ME_MoodTrack_Afterglow',   'OAG Mood Track Afterglow');
  meTrackInvig     := CreateScriptMGEF('OAG_ME_MoodTrack_Invigorated', 'OAG Mood Track Invigorated');
  meTrackPlayful   := CreateScriptMGEF('OAG_ME_MoodTrack_Playful',     'OAG Mood Track Playful');
  meTrackRestless  := CreateScriptMGEF('OAG_ME_MoodTrack_Restless',    'OAG Mood Track Restless');

  // 4. Player Spells
  sp := CreateSpell('OAG_Buff_Player_Afterglow_Base', 'Warm Afterglow');
  AddSpellEffect(sp, meSpeech, '6', '1080');
  AddSpellEffect(sp, meStamRegen, '15', '1080');

  sp := CreateSpell('OAG_Buff_Player_Afterglow_Deep', 'Deep Afterglow');
  AddSpellEffect(sp, meSpeech, '12', '1080');
  AddSpellEffect(sp, meStamRegen, '25', '1080');

  sp := CreateSpell('OAG_Buff_Player_Invigorated_Base', 'Invigorated');
  AddSpellEffect(sp, me1H, '5', '900');
  AddSpellEffect(sp, me2H, '5', '900');
  AddSpellEffect(sp, meMarksman, '5', '900');
  AddSpellEffect(sp, meStamRegen, '15', '900');

  sp := CreateSpell('OAG_Buff_Player_Invigorated_Deep', 'Deeply Invigorated');
  AddSpellEffect(sp, me1H, '10', '900');
  AddSpellEffect(sp, me2H, '10', '900');
  AddSpellEffect(sp, meMarksman, '10', '900');
  AddSpellEffect(sp, meStamRegen, '20', '900');

  sp := CreateSpell('OAG_Buff_Player_Playful_Base', 'Playful Spirits');
  AddSpellEffect(sp, meSpeech, '6', '900');
  AddSpellEffect(sp, meMagRegen, '15', '900');

  sp := CreateSpell('OAG_Buff_Player_Playful_Deep', 'High Spirits');
  AddSpellEffect(sp, meSpeech, '12', '900');
  AddSpellEffect(sp, meMagRegen, '25', '900');

  sp := CreateSpell('OAG_Buff_Player_Restless', 'Lingering Restlessness');
  AddSpellEffect(sp, meStamRegen, '10', '540');

  sp := CreateSpell('OAG_Buff_Player_PreferredBonus', 'In Their Element');
  AddSpellEffect(sp, meStamRegen, '10', '720');
  AddSpellEffect(sp, meMagRegen, '10', '720');

  // 5. NPC Spells
  sp := CreateSpell('OAG_Buff_NPC_Afterglow', 'Companion Afterglow');
  AddSpellEffect(sp, meHealthRegen, '15', '1080');
  AddSpellEffect(sp, meStamRegen, '15', '1080');
  AddSpellEffect(sp, meTrackAfterglow, '0', '1080');

  sp := CreateSpell('OAG_Buff_NPC_Invigorated', 'Companion Invigorated');
  AddSpellEffect(sp, meStamRegen, '15', '900');
  AddSpellEffect(sp, meHealthBonus, '10', '900');
  AddSpellEffect(sp, meTrackInvig, '0', '900');

  sp := CreateSpell('OAG_Buff_NPC_Playful', 'Companion Playful');
  AddSpellEffect(sp, meMagRegen, '20', '900');
  AddSpellEffect(sp, meTrackPlayful, '0', '900');

  sp := CreateSpell('OAG_Buff_NPC_Restless', 'Companion Restless');
  AddSpellEffect(sp, meStamRegen, '10', '540');
  AddSpellEffect(sp, meTrackRestless, '0', '540');

  sp := CreateSpell('OAG_Buff_NPC_PreferredBonus', 'Companion In Their Element');
  AddSpellEffect(sp, meHealthRegen, '10', '720');
  AddSpellEffect(sp, meStamRegen, '10', '720');

  // 6. Controller Quest + PlayerAlias
  qust := CreateRecord('QUST', 'OAG_ControllerQuest', 'OAfterglow Controller');
  SetElementEditValues(qust, 'DNAM\Flags\Start Game Enabled', '1');
  SetElementEditValues(qust, 'DNAM\Priority', '50');

  aliases := Add(qust, 'Aliases', True);
  aliasEl := ElementByIndex(aliases, 0);
  SetElementEditValues(aliasEl, 'ALST', '0');
  SetElementEditValues(aliasEl, 'ALID', 'PlayerAlias');
  SetElementEditValues(aliasEl, 'ALFR', '00000014');

  AddMessage('SUCCESS: Generated ESL-flagged OAfterglow.esp with all records.');
  AddMessage('Next step: Save in SSEEdit, compile Papyrus scripts, then open OAfterglow.esp in Creation Kit to attach scripts and click Auto-Fill All.');
end;

end.
