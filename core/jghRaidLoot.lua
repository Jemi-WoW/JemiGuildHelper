local _, JGH = ...
local Raids = JGH.Raids

-- Items are { id, name, drop % }; display is the portrait model, npcs tie corpses to bosses, the rest is learned in game.
Raids.LOOT = {
  barrow = {
    { name = "Chillhowl", display = 141938, npcs = { 259867 }, items = {
      { 277172, "Corrupted Chillhowl Shard" },
      { 18204, "Eskhandar's Pelt" },
      { 278555, "Deepscar Knucklebreaker" },
      { 278607, "Auroral Epaulets" },
      { 278611, "Legguards of Bitter Cold" },
      { 278615, "Crown of the Hollow Queen" },
      { 278616, "Winterhide Cinch" },
      { 278656, "Snowrunners" },
      { 278657, "Deepwell Armguards" },
      { 278666, "Crystalstring Hornbow" },
      { 279493, "Chillhowl's Dominion" },
    } },
    { name = "Elder Tangleclaw", display = 145087, npcs = { 259904 }, items = {
      { 277175, "Corrupted Tangleclaw Shard" },
      { 278668, "The Tangleclaw" },
      { 278669, "Blackmaw Chopper" },
      { 278947, "Hands of the Ancestors" },
      { 278958, "Greatbear Legguards" },
      { 278959, "Skyhowl Spaulder" },
      { 278960, "Crown of the Blackmaw" },
      { 278961, "Earthshaker Sabatons" },
      { 278962, "Omenfur Pelt" },
      { 278963, "Totem of Elders" },
      { 279497, "Warbelt of the Wildlord" },
    } },
    { name = "Khalith the Dreadspinner", display = 144154, npcs = { 259902 }, items = {
      { 277174, "Corrupted Dreadspinner Shard" },
      { 278659, "Webwoven Sash" },
      { 278660, "Twin Fang Mantle" },
      { 278664, "Gallowsbough" },
      { 278934, "Dreadspun Legwraps" },
      { 278935, "Scarletfang Vest" },
      { 278936, "Mask of the Dreadmother" },
      { 278938, "Venomclasp Gauntlets" },
      { 278939, "The Hanging Thread" },
      { 278942, "Gravesilk Mantle" },
      { 279496, "Broodweaver's Sabatons" },
    } },
    { name = "Well of Sorrow", display = 147133, npcs = { 259866, 272679 }, items = {
      { 277178, "Corrupted Sorrowful Shard" },
      { 278661, "Hexcalibur" },
      { 278667, "Sorrow's Reflection" },
      { 278927, "Purified Loop" },
      { 278928, "Manaflow Bracers" },
      { 278929, "Moonmist Mask" },
      { 278930, "Stillwater Striders" },
      { 278931, "Breastplate of the Drowned Moon" },
      { 278932, "Undertow Legplates" },
      { 278933, "Riptide Pendant" },
      { 279495, "Leggings of Overwhelming Power" },
    } },
    { name = "Amethrax", display = 144670, npcs = { 259907 }, items = {
      { 277179, "Corrupted Amethrax Shard" },
      { 278614, "Strataspike" },
      { 278658, "Crystalline Rampart" },
      { 278662, "Garb of Endless Gleam" },
      { 278663, "Cabochon-Stitched Leggings" },
      { 278914, "Crystalheart Skullcap" },
      { 278918, "Gemcutter's Grips" },
      { 278919, "Pulsewalker Boots" },
      { 278920, "Talusguard Legplates" },
      { 278921, "Ring of Violet Diamonds" },
      { 279494, "Vambraces of Echoing Stone" },
    } },
    { name = "Del'lynar Songwood", display = 142070, npcs = { 259911 } },
    { name = "Ravus and Darlissa", display = 105317, npcs = { 259905 } },
    { name = "Sonya Darkhallow", display = 142071, npcs = { 278397 }, items = {
      { 286300, "Sonya Darkhallow's Gold Coin" },
    } },
    { name = "Trash", items = {
      { 275985, "Unsullied Owl Statuette" },
      { 278992, "Barrow Bastion" },
      { 279295, "Formula: Torch of Light" },
      { 279298, "Formula: Totem of Urgency" },
      { 279299, "Formula: Idol of Swiftness" },
      { 279301, "Pattern: Elderwild Waistcord" },
      { 279302, "Pattern: Outlaw's Collar" },
      { 279303, "Pattern: Elderwild Pants" },
      { 279304, "Pattern: Eternity Pauldrons" },
      { 279305, "Pattern: Tranquil Wristguards" },
      { 279308, "Plans: Ironwood Blade" },
      { 279309, "Plans: Forest Defender's Axe" },
      { 279310, "Plans: Greenhammer" },
      { 279311, "Plans: Evergreen Shield" },
      { 279313, "Plans: Heavy Thorium Gauntlets" },
      { 279314, "Plans: Azerothium Legplates" },
      { 279316, "Pattern: Mana-infused Cord" },
      { 279318, "Pattern: Fel Cape" },
      { 279319, "Pattern: Cloak of Earth and Sky" },
      { 279321, "Schematic: SAF-T Ultra Precision Scope" },
      { 279322, "Schematic: Hyper Deluxe Sniper Rifle Mk XVII" },
      { 279511, "Rootsilk Cuffs" },
      { 279512, "Ring of Feral Hunger" },
    } },
  },
  hyjal = {
    { name = "Bandalar", display = 136071, npcs = { 249790 }, items = {
      { 278208, "Seed of Eternity", 19 },
      { 278206, "Dreamcaller's Visage", 18 },
      { 278207, "Ironoak Breastplate", 16 },
      { 278214, "Rootbreaker Boots", 16 },
      { 278213, "Stormroot Bindings", 14 },
      { 278204, "Wildkeeper's Cord", 12 },
      { 278209, "Bandalar's Grasp", 12 },
      { 278210, "Moonwake Bands", 12 },
      { 278215, "Drape of the Black Thorn", 12 },
      { 278509, "Vest of the Lightless Sky", 11 },
      { 278519, "Votive Ring", 11 },
      { 278513, "Belt of Fallen Kingdoms", 9 },
      { 278202, "Dreampiercer", 7 },
      { 278211, "Grovewalker Treads", 7 },
      { 18202, "Eskhandar's Left Claw", 5 },
      { 278203, "Moonwoven Leggings", 5 },
      { 278205, "Longwatch Handguards", 5 },
      { 278212, "Mantle of the Greatstag", 5 },
      { 278496, "Starbreaker Gauntlets" },
    } },
    { name = "Ancient of Decay", display = 137771, npcs = { 250076 }, items = {
      { 272403, "Valiant's Waistguard" },
      { 278216, "Bulwark of Lost Seasons" },
      { 278217, "Wyr'raendor, the Rotcleaver" },
      { 278236, "Robe of Withered Boughs" },
      { 278237, "Mask of Festering Madness" },
      { 278238, "Thornrot Treads" },
      { 278239, "Grips of Fading Life" },
      { 278240, "Rootbound Girdle" },
      { 278247, "Hood of Twisted Renewal" },
      { 278248, "Leggings of Forgotten Duty" },
      { 278250, "Sporebloom Bracers" },
      { 278251, "Blightbark Hauberk" },
      { 278253, "Fallen Grove Sabatons" },
      { 278270, "Decayer's Drape" },
      { 278271, "Seed of Unreason" },
      { 278511, "Kaldorei Resistance Leggings" },
      { 279484, "Shawl of the Seventh Vision" },
      { 279485, "Gloves of Unbound Thought" },
      { 279486, "Dynastic Breastplate" },
    } },
    { name = "Time-Lost Battalion", display = 136165, npcs = { 263564, 250081 }, items = {
      { 278218, "Rumination" },
      { 278254, "Footwraps of the Fallen Watch" },
      { 278255, "Echoesworn Brigandine" },
      { 278256, "Belt of Endless Marches" },
      { 278257, "Spiritbound Wristguards" },
      { 278258, "Greathelm of the Colossus" },
      { 278259, "Phantom Commander Cloak" },
      { 278260, "Wraithfang Knives" },
      { 278263, "Spritewing Mantle" },
      { 278264, "Vaelorian's Clutches" },
      { 278266, "Legionstriders" },
      { 278267, "Legguards of the Last Stand" },
      { 278268, "Girdle of Living Granite" },
      { 278269, "Basaltus' Seal" },
      { 278520, "Moonscribe Trousers" },
      { 278526, "Pauldrons of Zin-Azshari" },
      { 278539, "Astral Veil" },
      { 279489, "Starcaller Cord" },
    } },
    { name = "Sylvestris Dusksong", display = 140306, npcs = { 257638 }, items = {
      { 18203, "Eskhandar's Right Claw" },
      { 278219, "Featherstorm Longbow" },
      { 278220, "Stormwraith's Talon" },
      { 278272, "Belt of Restorative Gales" },
      { 278273, "Roostkeeper's Visage" },
      { 278274, "Summitrider Footpads" },
      { 278275, "Cuirass of the Broken Oath" },
      { 278277, "Huntmaster's Gauntlets" },
      { 278278, "Libram of the Wild Sky" },
      { 278280, "Tempestwing Circlet" },
      { 278294, "Dusksong Dungarees" },
      { 278295, "Girdle of Soothing Winds" },
      { 278296, "Aerieguard Breastplate" },
      { 278297, "Thundercrest Pauldrons" },
      { 278546, "Shockseed Amulet" },
      { 278547, "Nighthunt Signet" },
    } },
    { name = "Old Gloomlurker", display = 140148, npcs = { 250070 }, items = {
      { 278413, "Mirewoven Mitts", 21 },
      { 278418, "Suffocating Gauntlets", 21 },
      { 278425, "Patient Terror Pauldrons", 21 },
      { 278426, "Gloomrunner's Ring", 21 },
      { 278416, "Belt of Faded Steps", 17 },
      { 278419, "Old Gloomlurker Eye", 12 },
      { 278420, "Robe of Unseen Whispers", 12 },
      { 278424, "Girdle of the Drowned", 12 },
      { 278514, "Shroud of Bygone Thrones", 12 },
      { 278227, "Dreadmire Hatchet", 8 },
      { 278417, "Helm of the Murkwatch", 8 },
      { 278421, "Spaulders of Lost Paths", 8 },
      { 278508, "Last Seer's Handwraps", 8 },
      { 278510, "Thunderwake Handguards", 8 },
      { 278414, "Miststalker Leggings", 4 },
      { 278503, "Boots of Hidden Tracks", 4 },
      { 278226, "Wand of Forgotten Wails" },
      { 278422, "Gloomhide Chestguard" },
    } },
    { name = "Gharalis the Abyssal", display = 138177, npcs = { 250075 }, items = {
      { 278228, "Halberd of Regret" },
      { 278428, "Cincture of Possession" },
      { 278430, "Rothide Handguards" },
      { 278431, "Pauldrons of the Hollow God" },
      { 278432, "Helm of the Empty Vessel" },
      { 278433, "Loop of Lingering Echoes" },
      { 278434, "Specterskin Bracers" },
      { 278435, "Bands of the Abyss" },
      { 278436, "Leggings of Borrowed Flesh" },
      { 278438, "Soulwake Gauntlets" },
      { 278439, "Monolith Sabatons" },
      { 278440, "Totem of The Undergrove" },
      { 278441, "Dreamless Sky Epaulets" },
      { 278442, "Sunken Spaulders" },
      { 278504, "Gharalis' Nightmare" },
      { 278545, "Dawnbloom Bracers" },
      { 279491, "Stagspeaker Sash" },
      { 279492, "Boots of Gentle Rain" },
      { 280206, "Abysswalker Greathammer" },
    } },
    { name = "Kathris the Haunted", display = 136184, npcs = { 250077, 254472 }, items = {
      { 279028, "Corrupted Pauldrons of the Warden" },
      { 279029, "Corrupted Pauldrons of the Sentinel" },
      { 279030, "Corrupted Pauldrons of the Harbinger" },
      { 278229, "Soulrip Staff" },
      { 278445, "Vambraces of Bound Spirit" },
      { 278449, "Tunic of the Restless" },
      { 278450, "Phantomspeaker Mask" },
      { 278453, "Whisperchain Amulet" },
      { 278463, "Shriekstep Slippers" },
      { 278474, "Legplates of Mourning" },
    } },
    { name = "Anara Chillwind", display = 136065, npcs = { 249787, 265464, 262795 }, items = {
      { 278221, "Eventide Blade" },
      { 278299, "Robe of Veiled Stars" },
      { 278300, "Astral Bindings" },
      { 278301, "Phasewalkers" },
      { 278302, "Crown of the Crescent Hunt" },
      { 278303, "Shattering Star Girdle" },
      { 278304, "Prism of Duality" },
      { 278305, "Wand of Pale Light" },
      { 278306, "Moonstep Slippers" },
      { 278307, "Starshaper Vestments" },
      { 278308, "Moonsplitter Cord" },
      { 278309, "Starfall Leggings" },
      { 278310, "Gauntlets of Lunar Resolve" },
      { 278311, "Ring of Last Light" },
      { 278500, "Convergence Plate" },
      { 278524, "Moon Guard Warhelm" },
      { 278538, "Oath of Elune" },
    } },
    { name = "Elder Minderel", display = 138023, npcs = { 253861 }, items = {
      { 278312, "Frozen Shoulderpads" },
      { 278313, "Cowl of Winter's Grace" },
      { 278314, "Chain of the Dark Elder" },
      { 278315, "Helm of the Unbreakable" },
      { 278316, "Froststride Sabatons" },
      { 278317, "Shroud of Vitality" },
      { 278318, "Headdress of Enduring Faith" },
      { 278319, "Leggings of the White Summit" },
      { 278320, "Waistband of Ala'ro" },
      { 278480, "Foreststalker Treads" },
      { 278541, "Vest of Unshackled Beasts" },
      { 278542, "Dreamsap Wristguards" },
    } },
    { name = "Tracker Stillwind", display = 136167, npcs = { 250074 }, items = {
      { 279040, "Corrupted Boots of the Warden" },
      { 279041, "Corrupted Boots of the Sentinel" },
      { 279042, "Corrupted Boots of the Harbinger" },
      { 16665, "Tome of Tranquilizing Shot" },
      { 254679, "Stillwind String" },
      { 278224, "Yjn'raathma, Sword of the Still Wind" },
      { 278389, "Wildweave Pants" },
      { 278390, "Godhunter Grips" },
      { 278410, "Spaulders of the King's Hunt" },
      { 278412, "Cloak of the Unerring" },
      { 278451, "Crown of Vigilance" },
      { 278502, "Stillwind's Bindings" },
    } },
    { name = "Council of Thorns", npcs = { 250082, 250083, 250084, 250085 }, items = {
      { 278443, "Leggings of Ancient Council" },
      { 278455, "Footwraps of Serenity" },
      { 278456, "Rootbinder's Boots" },
      { 279488, "Nightsaber Leggings" },
      { 279490, "Vanguard Greathelm" },
    } },
    { name = "Nythus the Dreambound", display = 137726, npcs = { 250078 }, items = {
      { 278394, "Drake Root Pauldrons" },
      { 278405, "Despair's End" },
      { 278429, "Dreambound Husk" },
      { 278461, "Secare'alas, Edge of Shattering Skies" },
      { 278464, "Gloves of Bitter Service" },
      { 278473, "Sky-Shorn Bracers" },
      { 278475, "Gorget of Remorse" },
    } },
    { name = "The Wild King", display = 139553, npcs = { 256409, 256466 }, items = {
      { 279024, "Corrupted Chestguard of the Warden" },
      { 279025, "Corrupted Chestguard of the Sentinel" },
      { 279026, "Corrupted Chestguard of the Harbinger" },
      { 268967, "Token of the Wild King" },
      { 278477, "Sorlandris, Branch of a Thousand Shapes" },
      { 278488, "Thaloruun, Crown of the Wild King" },
      { 280213, "Darkened Apotheosis Signet" },
    } },
    { name = "Trash", items = {
      { 279299, "Formula: Idol of Swiftness" },
      { 279300, "Formula: Idol of the Ursine Twins" },
      { 279306, "Pattern: Mourning Handguards" },
      { 279308, "Plans: Ironwood Blade" },
      { 279315, "Pattern: Robes of Fiery Devastation" },
      { 279317, "Pattern: Rime-encrusted Boots" },
      { 279318, "Pattern: Fel Cape" },
      { 279513, "Dream's Divide" },
      { 279514, "Springtide Sash" },
      { 279515, "Howling Peak Helm" },
      { 279516, "Overgrowth Leggings" },
      { 279517, "Frost Giant Belt" },
      { 279518, "Nordrassil's Ward" },
    } },
  },
  onyxia = {
    { name = "Onyxia", display = 8570, npcs = { 10184 }, items = {
      { 279033, "Corrupted Helm of the Harbinger", 65 },
      { 279032, "Corrupted Helm of the Sentinel", 57 },
      { 279031, "Corrupted Helm of the Warden", 52 },
      { 18422, "Head of Onyxia", 100 },
      { 18423, "Head of Onyxia", 100 },
      { 17067, "Ancient Cornerstone Grimoire", 22 },
      { 18705, "Mature Black Dragon Sinew", 22 },
      { 228162, "Deceit", 22 },
      { 228165, "Dragonslayer's Javelin", 17 },
      { 17078, "Sapphiron Drape", 13 },
      { 278550, "Regent's Veil", 13 },
      { 17068, "Deathbringer", 9 },
      { 18205, "Eskhandar's Collar", 9 },
      { 228166, "Key to the Kingdom", 9 },
      { 278551, "Matron's Call", 9 },
      { 17064, "Shard of the Scale", 4 },
      { 17075, "Vis'kag the Bloodletter", 4 },
      { 18813, "Ring of Binding", 4 },
      { 21106, "Draconic for Dummies", 4 },
      { 278548, "Sash of the Broodmother", 4 },
      { 278549, "Bracers of Royal Authority", 4 },
      { 278552, "Grips of Influence", 4 },
      { 279047, "Black Court Bindings", 4 },
      { 15410, "Scale of Onyxia" },
      { 17963, "Green Sack of Gems" },
      { 17966, "Onyxia Hide Backpack" },
      { 278553, "Prestor's Stride" },
    } },
  },
}

-- Items only one faction can loot.
local FACTION = { [18422] = "Horde", [18423] = "Alliance" }

function Raids.ForFaction(id)
  local side = FACTION[id]
  return not side or side == UnitFactionGroup("player")
end

-- The raid's bosses plus trash: listed loot, then drops learned in game, minus the other faction's items.
function Raids.Bosses(raidKey)
  local out, trash, listed = {}, false, {}
  for _, boss in ipairs(Raids.LOOT[raidKey] or {}) do
    out[#out + 1] = boss
    trash = trash or boss.name == "Trash"
    for _, it in ipairs(boss.items or {}) do listed[it[1]] = true end
  end
  if not trash then out[#out + 1] = { name = "Trash" } end
  for _, boss in ipairs(out) do
    boss.all = {}
    local function Add(it)
      if Raids.ForFaction(it.id) then boss.all[#boss.all + 1] = it end
    end
    for _, it in ipairs(boss.items or {}) do Add({ id = it[1], name = it[2], chance = it[3] }) end
    -- Drops learned before an item was listed would otherwise show twice, or under the wrong boss.
    for _, it in ipairs(JGH.Drops.For(raidKey, boss.name)) do
      if not listed[it[1]] then Add({ id = it[1], name = it[2], learned = true }) end
    end
  end
  return out
end

-- English name from the lists, whatever the client's language.
local function ListedName(id)
  for _, bosses in pairs(Raids.LOOT) do
    for _, boss in ipairs(bosses) do
      for _, it in ipairs(boss.items or {}) do
        if it[1] == id then return it[2] end
      end
    end
  end
  for _, raid in pairs(JGH.DB().drops or {}) do
    for _, items in pairs(raid) do
      if items[id] and items[id] ~= "" then return items[id] end
    end
  end
end

function Raids.ItemName(id)
  local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  return name or ListedName(id) or ("Item " .. id)
end

local AXE, AXE2, BOW, GUN, MACE, MACE2, POLEARM, SWORD, SWORD2, STAFF, FIST, DAGGER, THROWN, CROSSBOW, WAND =
  0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18, 19
local CLOTH, LEATHER, MAIL, PLATE, SHIELD, LIBRAM, IDOL, TOTEM = 1, 2, 3, 4, 6, 7, 8, 9
local WEAPON_KINDS = {}
for _, w in ipairs({ AXE, AXE2, BOW, GUN, MACE, MACE2, POLEARM, SWORD, SWORD2, STAFF, FIST, DAGGER, THROWN, CROSSBOW, WAND }) do
  WEAPON_KINDS[w] = true
end

-- What each class raids in at 60: its own armor type only, the weapons it can train, and its off-hand and relic.
local GEAR = {
  WARRIOR = { armor = PLATE, shield = true, weapons = { AXE, AXE2, BOW, GUN, MACE, MACE2, POLEARM, SWORD, SWORD2, STAFF, FIST, DAGGER, THROWN, CROSSBOW } },
  PALADIN = { armor = PLATE, shield = true, holdable = true, relic = LIBRAM, weapons = { AXE, AXE2, MACE, MACE2, POLEARM, SWORD, SWORD2 } },
  HUNTER = { armor = MAIL, weapons = { AXE, AXE2, BOW, GUN, POLEARM, SWORD, SWORD2, STAFF, FIST, DAGGER, THROWN, CROSSBOW } },
  ROGUE = { armor = LEATHER, weapons = { AXE, BOW, GUN, MACE, SWORD, FIST, DAGGER, THROWN, CROSSBOW } },
  PRIEST = { armor = CLOTH, holdable = true, weapons = { MACE, STAFF, DAGGER, WAND } },
  SHAMAN = { armor = MAIL, shield = true, holdable = true, relic = TOTEM, weapons = { AXE, AXE2, MACE, MACE2, STAFF, FIST, DAGGER } },
  MAGE = { armor = CLOTH, holdable = true, weapons = { SWORD, STAFF, DAGGER, WAND } },
  WARLOCK = { armor = CLOTH, holdable = true, weapons = { SWORD, STAFF, DAGGER, WAND } },
  DRUID = { armor = LEATHER, holdable = true, relic = IDOL, weapons = { MACE, MACE2, POLEARM, STAFF, FIST, DAGGER } },
}

local TOKEN_SETS = {
  Warden = { "HUNTER", "MAGE", "DRUID" },
  Sentinel = { "PALADIN", "ROGUE", "PRIEST" },
  Harbinger = { "WARRIOR", "SHAMAN", "WARLOCK" },
}

local classLocked, tokenSet = {}, {}
-- The tooltip's "Classes: Mage, Priest" line, read once the game has the item's data.
local function ClassAllowed(id)
  if classLocked[id] ~= nil then return classLocked[id] end
  if not (C_TooltipInfo and C_TooltipInfo.GetItemByID and ITEM_CLASSES_ALLOWED) then return true end
  if not (C_Item and C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(id)) then return true end
  local ok, data = pcall(C_TooltipInfo.GetItemByID, id)
  if not ok or type(data) ~= "table" then return true end
  local pattern = "^" .. ITEM_CLASSES_ALLOWED:gsub("[%(%)%.%+%-%*%?%[%]%^%$]", "%%%0"):gsub("%%s", "(.+)") .. "$"
  local mine = UnitClass("player")
  local allow = true
  for _, line in ipairs(data.lines or {}) do
    local text = line.leftText
    local list = type(text) == "string" and not JGH.IsSecret(text) and text:match(pattern)
    if list then
      allow = false
      for class in list:gmatch("[^,]+") do allow = allow or strtrim(class) == mine end
    end
  end
  classLocked[id] = allow
  return allow
end

local function TokenClasses(id)
  if tokenSet[id] == nil then
    tokenSet[id] = TOKEN_SETS[(ListedName(id) or Raids.ItemName(id)):match("^Corrupted .+ of the (%a+)$") or ""] or false
  end
  return tokenSet[id] or nil
end

local function Instant(id)
  return ((C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant)(id)
end

-- Card subtitle like "Legs, Cloth" or "Token: Hunter, Mage, Druid"; nil while the game has nothing on the item.
function Raids.ItemKind(id)
  local set = TokenClasses(id)
  if set then
    local names = {}
    for i, class in ipairs(set) do names[i] = LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class] or class end
    return "Token: " .. table.concat(names, ", ")
  end
  local _, itemType, subType, equipLoc, _, classID, subclass = Instant(id)
  if not itemType then return end
  local slot = equipLoc and equipLoc ~= "" and _G[equipLoc] ~= "" and _G[equipLoc]
  if classID == 4 and (subclass == 0 or equipLoc == "INVTYPE_CLOAK") then return slot or subType end
  if slot then return slot .. ", " .. subType end
  if classID == 9 then return itemType .. ", " .. subType end
  return itemType
end

-- Loot the player's class would roll on; anything the game can't describe yet stays in.
function Raids.ForMe(id)
  local _, class = UnitClass("player")
  local gear = GEAR[class]
  if not gear then return true end
  local set = TokenClasses(id)
  if set then return tContains(set, class) end
  if not ClassAllowed(id) then return false end
  local _, _, _, equipLoc, _, classID, subclass = Instant(id)
  if classID == 2 then
    if not WEAPON_KINDS[subclass] then return true end
    for _, w in ipairs(gear.weapons) do
      if w == subclass then return true end
    end
    return false
  end
  if classID ~= 4 or equipLoc == "INVTYPE_CLOAK" then return true end
  if subclass == 0 then return equipLoc ~= "INVTYPE_HOLDABLE" or gear.holdable == true end
  if subclass >= CLOTH and subclass <= PLATE then return subclass == gear.armor end
  if subclass == SHIELD then return gear.shield == true end
  if subclass >= LIBRAM and subclass <= TOTEM then return subclass == gear.relic end
  return true
end

function Raids.ItemIcon(id)
  local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
  return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function Raids.ItemColor(id)
  local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
  local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality or 4]
  return c and c.hex and c.hex:gsub("|c", "") or "ffa335ee"
end

-- Fills tooltip for an item; items the game has no data for get a plain note instead of waiting forever.
function Raids.ShowItemTooltip(tooltip, id)
  local cached = C_Item and C_Item.IsItemDataCachedByID and C_Item.IsItemDataCachedByID(id)
  if cached then
    tooltip:SetItemByID(id)
    return
  end
  if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
  tooltip:SetText(("|c%s%s|r"):format(Raids.ItemColor(id), Raids.ItemName(id)))
  tooltip:AddLine("Stats hidden until someone loots it.", 0.6, 0.6, 0.6)
end

-- A tooltip still showing an item refreshes once the game sends its data.
JGH.RegisterEvent("GET_ITEM_INFO_RECEIVED", function(_, id, ok)
  if not ok or not GameTooltip:IsShown() then return end
  local owner = GameTooltip:GetOwner()
  if owner and owner.itemID == id and owner:GetScript("OnEnter") then owner:GetScript("OnEnter")(owner) end
end)

function Raids.PreloadLoot(raidKey)
  if not (C_Item and C_Item.RequestLoadItemDataByID) then return end
  for _, boss in ipairs(Raids.Bosses(raidKey)) do
    for _, it in ipairs(boss.all) do C_Item.RequestLoadItemDataByID(it.id) end
  end
end
