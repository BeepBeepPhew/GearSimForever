-- GearSimForever: WoW Forever Enchant Database & Dynamic Scorer
-- Auto-generated from github.com/wowsims/forever db.json (188 scorable enchants).
local _, GSF = ...

GSF.EnchantDB = {}
local EDB = GSF.EnchantDB

-- Fields: id (effectId), item (itemId), sp (spellId), t (slotType), et (0=any,1=2H,2=Shield,5=Holdable), sc (spell school), cls (class), ph (phase>1), n (name), eg (1=endgame), st (stats)
EDB.ENCHANTS = {
    {id=15,item=2304,sp=2831,t=5,n="Light Armor Kit",st={ARMOR=8.0,STA=1.0}},
    {id=24,item=6342,sp=7442,t=5,n="Minor Intellect",st={INT=2.0}},
    {id=30,item=4405,sp=3974,t=14,n="Crude Scope",st={RANGED_DPS=0.35}},
    {id=32,item=4406,sp=3975,t=14,n="Standard Scope",st={RANGED_DPS=0.7}},
    {id=33,item=4407,sp=3976,t=14,n="Accurate Scope",st={RANGED_DPS=1.05}},
    {id=41,item=273459,sp=7419,t=5,n="Inferior Stamina",st={STA=2.0}},
    {id=41,item=273458,sp=7419,t=6,n="Inferior Stamina",st={STA=2.0}},
    {id=65,item=273463,sp=7452,t=4,n="Minor Resistance",st={ARCANE_RES=2.0,FIRE_RES=2.0,FROST_RES=2.0,NATURE_RES=2.0,SHADOW_RES=2.0}},
    {id=66,item=273464,sp=7455,t=6,n="Minor Stamina",st={STA=3.0}},
    {id=66,item=6376,sp=7455,t=10,n="Minor Stamina",st={STA=3.0}},
    {id=66,item=273480,sp=7455,t=13,et=2,n="Minor Stamina",st={STA=3.0}},
    {id=242,item=273466,sp=7747,t=5,n="Lesser Stamina",st={STA=3.0}},
    {id=243,item=6344,sp=7456,t=6,n="Minor Spirit",st={SPI=3.0}},
    {id=246,item=6346,sp=7773,t=5,n="Lesser Intellect",st={INT=3.0}},
    {id=246,item=249474,sp=7773,t=6,n="Minor Intellect",st={INT=3.0}},
    {id=247,item=11039,sp=7778,t=4,n="Minor Agility",st={AGI=3.0}},
    {id=247,item=273470,sp=7778,t=6,n="Minor Agility",st={AGI=3.0}},
    {id=247,item=6377,sp=7778,t=10,n="Minor Agility",st={AGI=3.0}},
    {id=248,item=6347,sp=7780,t=6,n="Minor Strength",st={STR=3.0}},
    {id=254,item=273475,sp=7850,t=5,n="Stamina",st={STA=4.0}},
    {id=254,item=273486,sp=7850,t=6,n="Lesser Stamina",st={STA=4.0}},
    {id=254,item=273503,sp=7850,t=10,n="Lesser Stamina",st={STA=4.0}},
    {id=255,item=273485,sp=7851,t=13,et=2,n="Lesser Spirit",st={SPI=3.0}},
    {id=256,item=273477,sp=1248239,t=4,n="Lesser Fire Resistance",st={FIRE_RES=10.0}},
    {id=663,item=10546,sp=12459,t=14,n="Deadly Scope",st={RANGED_DPS=1.75}},
    {id=664,item=10548,sp=12460,t=14,eg=1,n="Sniper Scope",st={RANGED_DPS=2.45}},
    {id=723,item=6349,sp=7793,t=13,et=1,n="Lesser Intellect",st={INT=5.0}},
    {id=744,item=273483,sp=13421,t=4,n="Lesser Protection",st={ARMOR=20.0}},
    {id=783,item=6345,sp=7771,t=4,n="Minor Protection",st={ARMOR=10.0}},
    {id=803,item=11207,sp=13897,t=13,n="Fiery Weapon",st={WEAPON_DPS=3.8}},
    {id=804,item=11098,sp=13523,t=4,n="Lesser Shadow Resistance",st={SHADOW_RES=10.0}},
    {id=823,item=11101,sp=13536,t=6,n="Lesser Strength",st={STR=4.0}},
    {id=843,item=273492,sp=13606,t=5,n="Intellect",st={INT=4.0}},
    {id=847,item=273497,sp=13624,t=5,n="Minor Stats",st={AGI=1.0,INT=1.0,SPI=1.0,STA=1.0,STR=1.0}},
    {id=848,item=273499,sp=13635,t=4,n="Defense",st={ARMOR=30.0}},
    {id=848,item=11081,sp=13464,t=13,et=2,n="Lesser Protection",st={ARMOR=30.0}},
    {id=849,item=11206,sp=13364,t=4,n="Lesser Agility",st={AGI=3.0}},
    {id=850,item=273501,sp=13639,t=5,n="Greater Stamina",st={STA=6.0}},
    {id=851,item=273502,sp=13368,t=6,n="Spirit",st={SPI=5.0}},
    {id=851,item=16220,sp=13368,t=10,n="Spirit",st={SPI=5.0}},
    {id=851,item=11038,sp=13368,t=13,et=1,n="Lesser Spirit",st={SPI=5.0}},
    {id=851,item=273509,sp=13368,t=13,et=2,n="Spirit",st={SPI=5.0}},
    {id=852,item=273505,sp=13370,t=6,n="Stamina",st={STA=5.0}},
    {id=852,item=273523,sp=13370,t=10,n="Stamina",st={STA=5.0}},
    {id=852,item=273498,sp=13370,t=13,et=2,n="Lesser Stamina",st={STA=5.0}},
    {id=856,item=249496,sp=13372,t=2,n="Strength",st={STR=5.0}},
    {id=856,item=273510,sp=13372,t=6,n="Strength",st={STR=5.0}},
    {id=857,item=273511,sp=13664,t=5,n="Greater Intellect",st={INT=6.0}},
    {id=866,item=273517,sp=13625,t=5,n="Lesser Stats",st={AGI=2.0,INT=2.0,SPI=2.0,STA=2.0,STR=2.0}},
    {id=884,item=273518,sp=13746,t=4,n="Greater Defense",st={ARMOR=60.0}},
    {id=903,item=273519,sp=13796,t=4,n="Resistance",st={ARCANE_RES=3.0,FIRE_RES=3.0,FROST_RES=3.0,NATURE_RES=3.0,SHADOW_RES=3.0}},
    {id=904,item=249504,sp=13365,t=2,n="Agility",st={AGI=5.0}},
    {id=904,item=249488,sp=13365,t=6,n="Agility",st={AGI=5.0}},
    {id=904,item=273537,sp=13365,t=10,n="Agility",st={AGI=5.0}},
    {id=905,item=273522,sp=13366,t=6,n="Intellect",st={INT=5.0}},
    {id=907,item=11204,sp=13826,t=6,n="Greater Spirit",st={SPI=7.0}},
    {id=907,item=273532,sp=13826,t=13,et=2,n="Greater Spirit",st={SPI=7.0}},
    {id=908,item=273526,sp=13862,t=5,eg=1,n="Superior Stamina",st={STA=8.0}},
    {id=911,item=273530,sp=13889,t=10,n="Minor Speed",st={SPEED=4.0}},
    {id=913,item=273534,sp=13918,t=5,eg=1,n="Superior Intellect",st={INT=8.0}},
    {id=923,item=11223,sp=13922,t=6,n="Deflection",st={DEFENSE=4.67}},
    {id=924,item=273461,sp=7427,t=6,n="Minor Deflect",st={DEFENSE=2.0}},
    {id=925,item=249505,sp=13930,t=2,n="Deflection",st={DEFENSE=3.33}},
    {id=925,item=11163,sp=13930,t=6,n="Lesser Deflection",st={DEFENSE=3.33}},
    {id=926,item=11224,sp=13923,t=13,et=2,n="Frost Resistance",st={FROST_RES=8.0}},
    {id=927,item=273539,sp=13828,t=6,n="Greater Strength",st={STR=7.0}},
    {id=927,item=273529,sp=13828,t=7,n="Strength",st={STR=7.0}},
    {id=928,item=273540,sp=13824,t=5,n="Stats",st={AGI=3.0,INT=3.0,SPI=3.0,STA=3.0,STR=3.0}},
    {id=929,item=11225,sp=13827,t=6,n="Greater Stamina",st={STA=7.0}},
    {id=929,item=16215,sp=13827,t=10,n="Greater Stamina",st={STA=7.0}},
    {id=929,item=11202,sp=13827,t=13,et=2,n="Stamina",st={STA=7.0}},
    {id=1503,item=11642,sp=15388,t=1,n="Lesser Arcane Amalgamation",st={STA=15.0}},
    {id=1505,item=11644,sp=15393,t=1,n="Lesser Arcane Amalgamation",st={FIRE_RES=20.0}},
    {id=1506,item=11645,sp=15396,t=1,n="Lesser Arcane Amalgamation",st={STR=8.0}},
    {id=1507,item=11646,sp=15399,t=1,n="Lesser Arcane Amalgamation",st={STA=8.0}},
    {id=1508,item=11647,sp=15401,t=1,n="Lesser Arcane Amalgamation",st={AGI=8.0}},
    {id=1509,item=11648,sp=15403,t=1,n="Lesser Arcane Amalgamation",st={INT=8.0}},
    {id=1510,item=11649,sp=15405,t=1,n="Lesser Arcane Amalgamation",st={SPI=8.0}},
    {id=1883,item=16214,sp=13825,t=6,n="Greater Intellect",st={INT=7.0}},
    {id=1884,item=16218,sp=19986,t=6,eg=1,n="Superior Spirit",st={SPI=9.0}},
    {id=1885,item=16246,sp=19984,t=6,eg=1,n="Superior Strength",st={STR=9.0}},
    {id=1886,item=16251,sp=19985,t=6,eg=1,n="Superior Stamina",st={STA=9.0}},
    {id=1886,item=16217,sp=19985,t=13,et=2,n="Greater Stamina",st={STA=9.0}},
    {id=1887,item=249514,sp=13823,t=6,n="Greater Agility",st={AGI=7.0}},
    {id=1887,item=273520,sp=13823,t=7,n="Agility",st={AGI=7.0}},
    {id=1887,item=16245,sp=13823,t=10,n="Greater Agility",st={AGI=7.0}},
    {id=1888,item=16216,sp=19992,t=4,n="Greater Resistance",st={ARCANE_RES=5.0,FIRE_RES=5.0,FROST_RES=5.0,NATURE_RES=5.0,SHADOW_RES=5.0}},
    {id=1889,item=16224,sp=20015,t=4,eg=1,n="Superior Defense",st={ARMOR=70.0}},
    {id=1890,item=16222,sp=19986,t=13,et=2,eg=1,n="Superior Spirit",st={SPI=9.0}},
    {id=1891,item=16253,sp=19988,t=5,n="Greater Stats",st={AGI=4.0,INT=4.0,SPI=4.0,STA=4.0,STR=4.0}},
    {id=1892,item=16221,sp=20026,t=5,eg=1,n="Major Stamina",st={STA=10.0}},
    {id=1893,item=16242,sp=19991,t=5,eg=1,n="Major Intellect",st={INT=10.0}},
    {id=1898,item=16254,sp=20004,t=13,n="Lifestealing",st={STR=18.0}},
    {id=1900,item=16252,sp=20007,t=13,eg=1,n="Crusader",st={STR=33.0}},
    {id=1901,item=249538,sp=19987,t=6,eg=1,n="Superior Intellect",st={INT=9.0}},
    {id=1903,item=16255,sp=19986,t=13,et=1,eg=1,n="Major Spirit",st={SPI=9.0}},
    {id=1904,item=16249,sp=19987,t=13,et=1,eg=1,n="Major Intellect",st={INT=9.0}},
    {id=2463,item=273508,sp=13657,t=4,n="Fire Resistance",st={FIRE_RES=12.0}},
    {id=2483,item=18169,sp=14585,t=3,eg=1,n="Flame Mantle of the Dawn",st={FIRE_RES=5.0}},
    {id=2484,item=18170,sp=14546,t=3,eg=1,n="Frost Mantle of the Dawn",st={FROST_RES=5.0}},
    {id=2485,item=18171,sp=14707,t=3,eg=1,n="Arcane Mantle of the Dawn",st={ARCANE_RES=5.0}},
    {id=2486,item=18172,sp=14626,t=3,eg=1,n="Nature Mantle of the Dawn",st={NATURE_RES=5.0}},
    {id=2487,item=18173,sp=14668,t=3,eg=1,n="Shadow Mantle of the Dawn",st={SHADOW_RES=5.0}},
    {id=2488,item=18182,sp=18676,t=3,eg=1,n="Chromatic Mantle of the Dawn",st={ARCANE_RES=5.0,FIRE_RES=5.0,FROST_RES=5.0,NATURE_RES=5.0,SHADOW_RES=5.0}},
    {id=2503,item=18251,sp=22725,t=5,eg=1,ph=2,n="Core Armor Kit",st={DEFENSE=2.0}},
    {id=2504,item=18259,sp=22747,t=13,eg=1,ph=2,n="Spell Power",st={HEAL=30.0,SP=30.0}},
    {id=2505,item=18260,sp=22748,t=13,eg=1,ph=2,n="Healing Power",st={HEAL=55.0,SP=19.0}},
    {id=2523,item=18283,sp=22780,t=14,eg=1,ph=2,n="Biznicks 247x128 Accurascope",st={HIT=3.0}},
    {id=2544,item=18330,sp=22843,t=1,eg=1,n="Arcanum of Focus",st={HEAL=8.0,SP=8.0}},
    {id=2563,item=273623,sp=23793,t=7,eg=1,n="Superior Strength",st={STR=15.0}},
    {id=2563,item=19444,sp=23793,t=13,n="Strength",st={STR=15.0}},
    {id=2563,item=249513,sp=23793,t=13,et=1,n="Lesser Strength",st={STR=15.0}},
    {id=2564,item=20731,sp=23794,t=7,eg=1,ph=2,n="Superior Agility",st={AGI=15.0}},
    {id=2564,item=19445,sp=23794,t=13,n="Agility",st={AGI=15.0}},
    {id=2565,item=19446,sp=23795,t=6,n="Mana Regeneration",st={MP5=4.0}},
    {id=2566,item=19447,sp=23796,t=6,eg=1,n="Healing Power",st={HEAL=24.0,SP=8.0}},
    {id=2567,item=19448,sp=23797,t=13,eg=1,n="Mighty Spirit",st={SPI=22.0}},
    {id=2568,item=19449,sp=23798,t=13,eg=1,n="Mighty Intellect",st={INT=22.0}},
    {id=2583,item=19782,sp=24148,t=1,eg=1,cls="WARRIOR",ph=2,n="Presence of Might",st={BLOCK_VALUE=15.0,DEFENSE=4.67,STA=10.0}},
    {id=2584,item=19783,sp=24151,t=1,eg=1,cls="PALADIN",ph=2,n="Syncretist's Sigil",st={DEFENSE=4.67,HEAL=24.0,STA=10.0}},
    {id=2585,item=19784,sp=24153,t=1,eg=1,cls="ROGUE",ph=2,n="Death's Embrace",st={AP=28.0}},
    {id=2586,item=19785,sp=24154,t=1,eg=1,cls="HUNTER",ph=2,n="Falcon's Call",st={RAP=24.0,STA=10.0}},
    {id=2587,item=19786,sp=24155,t=1,eg=1,cls="SHAMAN",ph=2,n="Vodouisant's Vigilant Embrace",st={HEAL=13.0,INT=15.0,SP=13.0}},
    {id=2588,item=19787,sp=24156,t=1,eg=1,cls="MAGE",ph=2,n="Presence of Sight",st={HEAL=18.0,SP=18.0}},
    {id=2589,item=19788,sp=24157,t=1,eg=1,cls="WARLOCK",ph=2,n="Hoodoo Hex",st={HEAL=18.0,SP=18.0,STA=10.0}},
    {id=2590,item=19789,sp=24158,t=1,eg=1,cls="PRIEST",ph=2,n="Prophetic Aura",st={HEAL=24.0,MP5=4.0,STA=10.0}},
    {id=2591,item=19790,sp=24159,t=1,eg=1,cls="DRUID",ph=2,n="Animist's Caress",st={HEAL=24.0,INT=10.0,STA=10.0}},
    {id=2604,item=20078,sp=9318,t=3,eg=1,ph=2,n="Zandalar Signet of Serenity",st={HEAL=33.0}},
    {id=2605,item=20076,sp=9346,t=3,eg=1,ph=2,n="Zandalar Signet of Mojo",st={HEAL=18.0,SP=18.0}},
    {id=2606,item=20077,sp=9336,t=3,eg=1,ph=2,n="Zandalar Signet of Might",st={AP=30.0,RAP=30.0}},
    {id=2614,item=20727,sp=25064,t=7,eg=1,sc="SHADOW",ph=2,n="Shadow Power",st={SP=20.0}},
    {id=2615,item=20728,sp=25066,t=7,eg=1,sc="FROST",ph=2,n="Frost Power",st={SP=20.0}},
    {id=2616,item=20729,sp=25065,t=7,eg=1,sc="FIRE",ph=2,n="Fire Power",st={SP=20.0}},
    {id=2617,item=20730,sp=25067,t=7,eg=1,ph=2,n="Healing Power",st={HEAL=35.0,SP=12.0}},
    {id=2618,item=249511,sp=19989,t=13,et=1,n="Lesser Agility",st={AGI=9.0}},
    {id=2619,item=20732,sp=25068,t=4,n="Greater Fire Resistance",st={FIRE_RES=15.0}},
    {id=2620,item=20733,sp=25069,t=4,n="Greater Nature Resistance",st={NATURE_RES=15.0}},
    {id=2646,item=22392,sp=27836,t=13,et=1,n="Agility",st={AGI=25.0}},
    {id=2681,item=22635,sp=28162,t=1,eg=1,ph=2,n="Savage Guard",st={NATURE_RES=10.0}},
    {id=2682,item=22636,sp=28164,t=1,eg=1,ph=2,n="Ice Guard",st={FROST_RES=10.0}},
    {id=2683,item=22638,sp=28166,t=1,eg=1,ph=2,n="Shadow Guard",st={SHADOW_RES=10.0}},
    {id=2715,item=23547,sp=29474,t=3,eg=1,ph=2,n="Resilience of the Scourge",st={HEAL=31.0,MP5=5.0}},
    {id=2716,item=23549,sp=29481,t=3,eg=1,ph=2,n="Fortitude of the Scourge",st={STA=16.0}},
    {id=2717,item=23548,sp=29482,t=3,eg=1,ph=2,n="Might of the Scourge",st={AP=26.0,RAP=26.0}},
    {id=2721,item=23545,sp=29468,t=3,eg=1,ph=2,n="Power of the Scourge",st={HEAL=15.0,SP=15.0}},
    {id=7603,item=273592,sp=463873,t=13,et=2,eg=1,ph=2,n="Law of Nature",st={HEAL=55.0,SP=30.0}},
    {id=7645,item=273593,sp=1213613,t=5,eg=1,ph=2,n="Living Stats",st={AGI=4.0,INT=4.0,NATURE_RES=15.0,SPI=4.0,STA=4.0,STR=4.0}},
    {id=7646,item=249536,sp=1213622,t=7,sc="HOLY",n="Holy Power",st={SP=20.0}},
    {id=7647,item=249534,sp=1213626,t=7,sc="ARCANE",n="Arcane Power",st={SP=20.0}},
    {id=7655,item=273596,sp=1217189,t=6,eg=1,ph=2,n="Spell Power",st={HEAL=12.0,SP=12.0}},
    {id=7656,item=249524,sp=1248599,t=6,eg=1,n="Superior Agility",st={AGI=9.0}},
    {id=7659,item=273598,sp=1219577,t=13,et=5,eg=1,ph=2,n="Enchant Off-Hand - Superior Intellect",st={INT=9.0}},
    {id=7660,item=273599,sp=1219578,t=13,et=5,eg=1,ph=2,n="Enchant Off-Hand - Excellent Spirit",st={SPI=12.0}},
    {id=7661,item=273600,sp=1219579,t=13,et=5,n="Enchant Off-Hand - Wisdom",st={INT=6.0,SPI=5.0}},
    {id=7662,item=273601,sp=1219580,t=13,et=1,n="Spellblasting",st={HEAL=65.0,SP=65.0}},
    {id=7663,item=273602,sp=1219581,t=13,et=2,eg=1,ph=2,n="Excellent Stamina",st={STA=12.0}},
    {id=7665,item=273606,sp=1220624,t=6,n="Greater Spellpower",st={HEAL=16.0,SP=16.0}},
    {id=7667,item=273604,sp=1219587,t=4,n="Agility",st={AGI=5.0}},
    {id=7940,item=273607,sp=1231124,t=13,eg=1,ph=2,n="Grand Crusader",st={STR=48.0}},
    {id=8203,item=6375,sp=7859,t=6,n="Lesser Spirit",st={SPI=4.0}},
    {id=8203,item=11167,sp=13687,t=10,n="Lesser Spirit",st={SPI=4.0}},
    {id=8204,item=249486,sp=1248460,t=6,n="Lesser Agility",st={AGI=4.0}},
    {id=8204,item=273500,sp=13637,t=10,n="Lesser Agility",st={AGI=4.0}},
    {id=8206,item=16219,sp=20012,t=7,n="Greater Agility",st={AGI=10.0}},
    {id=8207,item=16244,sp=20013,t=7,n="Greater Strength",st={STR=10.0}},
    {id=8208,item=249475,sp=1248459,t=6,eg=1,n="Minor Healing Power",st={HEAL=8.0,SP=3.0}},
    {id=8209,item=249489,sp=1248498,t=6,eg=1,n="Lesser Healing Power",st={HEAL=16.0,SP=6.0}},
    {id=8211,item=249525,sp=1248607,t=13,et=1,eg=1,n="Mighty Spell Power",st={HEAL=55.0,SP=55.0}},
    {id=8212,item=249526,sp=1248636,t=13,et=1,eg=1,n="Mighty Healing Power",st={HEAL=100.0,SP=34.0}},
    {id=8213,item=249535,sp=1248645,t=7,sc="NATURE",n="Natural Power",st={SP=20.0}},
    {id=8214,item=249539,sp=1248665,t=6,eg=1,n="Superior Deflection",st={DEFENSE=6.0}},
    {id=8215,item=249523,sp=1248668,t=13,et=1,n="Strength",st={STR=25.0}},
    {id=8218,item=249502,sp=1249057,t=2,eg=1,n="Spell Power",st={HEAL=6.0,SP=6.0}},
    {id=8219,item=249503,sp=1249058,t=2,eg=1,n="Healing Power",st={HEAL=11.0,SP=4.0}},
    {id=8481,item=2313,sp=2832,t=5,n="Medium Armor Kit",st={ARMOR=16.0,STA=2.0}},
    {id=8482,item=252436,sp=1254742,t=5,n="Mystic Medium Armor Kit",st={ARMOR=16.0,HEAL=2.0,SP=2.0}},
    {id=8483,item=252437,sp=1254740,t=5,n="Forceful Medium Armor Kit",st={AP=4.0,ARMOR=16.0,RAP=4.0}},
    {id=8484,item=4265,sp=2833,t=5,n="Heavy Armor Kit",st={ARMOR=24.0,STA=3.0}},
    {id=8485,item=252452,sp=1254750,t=5,n="Mystic Heavy Armor Kit",st={ARMOR=24.0,HEAL=4.0,SP=4.0}},
    {id=8486,item=252453,sp=1254748,t=5,n="Forceful Heavy Armor Kit",st={AP=6.0,ARMOR=24.0,RAP=6.0}},
    {id=8487,item=8173,sp=10344,t=5,n="Thick Armor Kit",st={ARMOR=32.0,STA=4.0}},
    {id=8488,item=252463,sp=1254768,t=5,n="Forceful Thick Armor Kit",st={AP=8.0,ARMOR=32.0,RAP=8.0}},
    {id=8489,item=252462,sp=1254767,t=5,n="Mystic Thick Armor Kit",st={ARMOR=32.0,HEAL=5.0,SP=5.0}},
    {id=8490,item=15564,sp=19057,t=5,n="Rugged Armor Kit",st={ARMOR=40.0,STA=5.0}},
    {id=8491,item=252488,sp=1254772,t=5,n="Forceful Rugged Armor Kit",st={AP=10.0,ARMOR=40.0,RAP=10.0}},
    {id=8492,item=252487,sp=1254770,t=5,n="Mystic Rugged Armor Kit",st={ARMOR=40.0,HEAL=6.0,SP=6.0}},
    {id=8719,item=279258,sp=1306907,t=5,n="Wild Leather Armor Kit",st={DEFENSE=2.67,STA=10.0}},
    {id=8734,item=273496,sp=13622,t=6,n="Lesser Intellect",st={INT=3.0}},
}

-- Index by slotType, by (slotType, effectId), by effectId, and by itemId
local bySlotType = {}
local bySlotAndID = {}
local byEffectID = {}
local byItemID = {}

for _, rec in ipairs(EDB.ENCHANTS) do
    bySlotType[rec.t] = bySlotType[rec.t] or {}
    table.insert(bySlotType[rec.t], rec)
    bySlotAndID[rec.t .. ':' .. rec.id] = rec
    if not byEffectID[rec.id] then byEffectID[rec.id] = rec end
    if rec.item and rec.item > 0 then byItemID[rec.item] = rec end
end

-- Map WoW inventory slotID -> db.json enchant slotType
local SLOT_TO_ETYPE = {
    [1]  = 1,  -- Head (Arcanums/Librams)
    [2]  = 2,  -- Neck (Forever custom enchants!)
    [3]  = 3,  -- Shoulder
    [15] = 4,  -- Back
    [5]  = 5,  -- Chest
    [9]  = 6,  -- Wrist
    [10] = 7,  -- Hands
    [7]  = 1,  -- Legs (shares Libram/Arcanum pool with Head)
    [8]  = 10, -- Feet
    [16] = 13, -- Main Hand
    [17] = 13, -- Off Hand / Shield
    [18] = 14, -- Ranged (Scopes)
}

function EDB.GetEnchantIDFromLink(link)
    if not link then return nil end
    local enchStr = link:match('item:%d+:(%d+)')
    local id = enchStr and tonumber(enchStr) or 0
    return (id and id > 0) and id or nil
end

function EDB.GetByItemID(itemID)
    return itemID and byItemID[itemID] or nil
end

local SHORT_STAT = {
    STR = 'Str', AGI = 'Agi', STA = 'Sta', INT = 'Int', SPI = 'Spi',
    AP = 'AP', RAP = 'RAP', SP = 'SP', HEAL = 'Heal', MP5 = 'MP5',
    HIT = '% Hit', CRIT = '% Crit', HASTE = '% Haste', DEFENSE = 'Def',
    DODGE = '% Dodge', PARRY = '% Parry', BLOCK_CHANCE = '% Block', BLOCK_VALUE = 'BV',
    ARMOR = 'Armor', WEAPON_DPS = 'Wep DPS', RANGED_DPS = 'Rng DPS', SPEED = '% Move Speed',
    FIRE_RES = 'FR', FROST_RES = 'FrR', NATURE_RES = 'NR', SHADOW_RES = 'SR', ARCANE_RES = 'AR',
}

function EDB.FormatStats(rec)
    if not rec or not rec.st then return '' end
    local parts = {}
    for stat, val in pairs(rec.st) do
        if type(val) == 'number' and val ~= 0 then
            local lbl = SHORT_STAT[stat] or stat
            local numStr = (math.abs(val - math.floor(val + 0.5)) < 0.05) and tostring(math.floor(val + 0.5)) or string.format('%.1f', val)
            if lbl:sub(1, 1) == '%' then
                table.insert(parts, '+' .. numStr .. lbl)
            else
                table.insert(parts, '+' .. numStr .. ' ' .. lbl)
            end
        end
    end
    table.sort(parts)
    return table.concat(parts, ', ')
end

function EDB.GetSourceHint(rec)
    if not rec then return 'Enchanting' end
    local low = (rec.n or ''):lower()
    if rec.t == 14 or low:find('scope') then return 'Engineering (Scope)' end
    if low:find('amalgamation') or low:find('arcanum') or low:find('constitution') or low:find('voracity') or low:find('rumination') then
        return 'Libram (Burning Steppes / Dire Maul)'
    end
    if low:find('animist') or low:find('presence of sight') or low:find('prophetic') or low:find('syncretist')
       or low:find('hoodoo') or low:find('falcon') or low:find('vodou') or low:find("death's embrace") or low:find('zandalar') then
        return 'Zul\'Gurub (Idol / Rep)'
    end
    if low:find('scourge') then return 'Naxxramas (Sapphiron)' end
    if low:find('dawn') then return 'Argent Dawn (Reputation)' end
    if low:find('armor kit') or low:find('patch') then return 'Leatherworking (Armor Kit)' end
    return 'Enchanting'
end

function EDB.GetCurrentEnchant(link, slotID)
    local eid = EDB.GetEnchantIDFromLink(link)
    if not eid then return nil, nil end
    local stype = slotID and SLOT_TO_ETYPE[slotID]
    local rec = (stype and bySlotAndID[stype .. ':' .. eid]) or byEffectID[eid]
    return eid, rec
end

-- Spec -> primary spell school multipliers for school-specific enchants (e.g. Fire/Frost/Shadow Power)
local SPEC_SCHOOLS = {
    MAGE_FIRE          = { FIRE = 1.0 },
    MAGE_FROST         = { FROST = 1.0 },
    MAGE_ARCANE        = { ARCANE = 1.0 },
    WARLOCK_AFFLICTION = { SHADOW = 1.0, FIRE = 0.25 },
    WARLOCK_DEMONOLOGY = { SHADOW = 0.90, FIRE = 0.45 },
    WARLOCK_DESTRUCTION = { FIRE = 0.85, SHADOW = 0.85 },
    PRIEST_SHADOW      = { SHADOW = 1.0 },
    PRIEST_DISC        = { HOLY = 0.50 },
    PRIEST_HOLY        = { HOLY = 0.50 },
    DRUID_BALANCE      = { ARCANE = 0.65, NATURE = 0.65 },
    SHAMAN_ELEMENTAL   = { NATURE = 0.85, FIRE = 0.35 },
    SHAMAN_ENHANCEMENT = { NATURE = 0.45, FIRE = 0.35 },
    PALADIN_RET        = { HOLY = 0.70 },
    PALADIN_PROT       = { HOLY = 0.85 },
}

function EDB.ScoreEnchant(rec, weights, specCfg, mode, slotID, classFile, specKey)
    if not rec or not rec.st or not weights then return 0 end
    local cf = classFile or GSF.GetPlayerClass()
    if rec.cls and cf and rec.cls ~= cf then return 0 end
    local role = (specCfg and specCfg.weaponRole) or 'CASTER'
    local total = 0
    for stat, val in pairs(rec.st) do
        if stat == 'SPEED' then
            -- Minor Speed (+8% move speed): valued in Leveling & PvP modes
            if mode == 'LEVELING' or mode == 'PVP' then
                local isCaster = (role == 'CASTER')
                total = total + (isCaster and 14.0 or 26.0)
            else
                total = total + 4.0
            end
        elseif stat == 'WEAPON_DPS' then
            if role ~= 'CASTER' and role ~= 'RANGED_STATSTICK' and role ~= 'FERAL_CAT' and role ~= 'FERAL_BEAR' then
                local mult = (slotID == 17) and 0.55 or 1.0
                total = total + (val * (weights.WEAPON_DPS or 0) * mult)
            end
        elseif stat == 'RANGED_DPS' then
            if role == 'RANGED_STATSTICK' then
                total = total + (val * (weights.RANGED_DPS or 0))
            end
        else
            local w = weights[stat] or 0
            if stat == 'HIT' and slotID == 18 and role ~= 'RANGED_STATSTICK' then
                w = 0 -- Scopes only apply to ranged attacks
            end
            if stat == 'SP' and rec.sc then
                local cf = classFile or GSF.GetPlayerClass()
                local sk = specKey or GSF.GetActiveSpec()
                local scMap = SPEC_SCHOOLS[(cf or '') .. '_' .. (sk or '')]
                w = w * ((scMap and scMap[rec.sc]) or 0)
            end
            total = total + (val * w)
        end
    end
    return total
end

-- Return { currentRec, currentScore, best, budget } for an equipped slot
function EDB.GetRecommendationsForSlot(slotID, equipLoc, mode, specKey, currentLink)
    local stype = SLOT_TO_ETYPE[slotID]
    if not stype then return nil end
    local pool = bySlotType[stype]
    if not pool then return nil end

    local classFile = GSF.GetPlayerClass()
    mode = mode or GSF.GetActiveMode()
    specKey = specKey or GSF.GetActiveSpec()
    local specCfg = GSF.GetSpecConfig(classFile, specKey)
    local weights = GSF.GetWeights(classFile, specKey, mode)
    local pLvl = GSF.GetPlayerLevel()

    -- Non-hunters cannot use Ranged Scopes
    if slotID == 18 and (not specCfg or specCfg.weaponRole ~= 'RANGED_STATSTICK') then return nil end

    local is2H = (equipLoc == 'INVTYPE_2HWEAPON')
    local isShield = (equipLoc == 'INVTYPE_SHIELD')
    local isHoldable = (equipLoc == 'INVTYPE_HOLDABLE')

    local curID, curRec = EDB.GetCurrentEnchant(currentLink, slotID)
    local curScore = curRec and EDB.ScoreEnchant(curRec, weights, specCfg, mode, slotID, classFile, specKey) or 0

    local best, bestScore = nil, 0.25
    local budget, budgetScore = nil, 0.25

    local hideUnreleased = (not GearSimForeverDB) or (GearSimForeverDB.hideUnreleasedEnchants ~= false)
    for _, rec in ipairs(pool) do
        local ok = true
        if hideUnreleased and (rec.ph or 1) > 1 then ok = false end
        if rec.cls and rec.cls ~= classFile then ok = false end
        if stype == 13 then
            if isShield then
                ok = (rec.et == 2)
            elseif isHoldable then
                ok = (rec.et == 5)
            else
                if rec.et == 2 or rec.et == 5 then ok = false end
                if rec.et == 1 and not is2H then ok = false end
            end
        end
        if ok then
            local sc = EDB.ScoreEnchant(rec, weights, specCfg, mode, slotID, classFile, specKey)
            if sc > bestScore then
                bestScore = sc
                best = rec
            end
            if (not rec.eg or rec.eg == 0) and sc > budgetScore then
                budgetScore = sc
                budget = rec
            end
        end
    end

    if not best then return nil end
    if budget and budget.id == best.id then budget = nil end
    if pLvl >= 60 then budget = nil end

    return {
        currentID    = curID,
        currentRec   = curRec,
        currentScore = curScore,
        best         = best,
        bestScore    = bestScore,
        bestDelta    = bestScore - curScore,
        budget       = budget,
        budgetScore  = budgetScore,
        budgetDelta  = budget and (budgetScore - curScore) or 0,
    }
end

-- Subtle summary of worthwhile unenchanted slots (Rare+ items or Level 55+)
function EDB.GetMissingEnchantSummary(mode, specKey)
    local pLvl = GSF.GetPlayerLevel()
    local missingCount = 0
    local totalGain = 0
    local missingSlots = {}
    for slotID, _ in pairs(SLOT_TO_ETYPE) do
        local link = GetInventoryItemLink('player', slotID)
        if link and not EDB.GetEnchantIDFromLink(link) then
            local _, _, quality, _, _, _, _, _, equipLoc = GSF.API.GetItemInfo(link)
            if (quality and quality >= 3) or pLvl >= 55 then
                local recInfo = EDB.GetRecommendationsForSlot(slotID, equipLoc, mode, specKey, link)
                if recInfo and recInfo.best and recInfo.bestScore >= 1.0 then
                    missingCount = missingCount + 1
                    totalGain = totalGain + recInfo.bestScore
                    table.insert(missingSlots, { slotID = slotID, best = recInfo.best.n, pts = recInfo.bestScore })
                end
            end
        end
    end
    return missingCount, totalGain, missingSlots
end
