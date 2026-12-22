-- DingDong: the icons items and spells of the client use, one per line:
-- file name|names of some of them|words of the others. Written by docs/icon-data.py from the
-- client's data (build 1.60.1.71542); do not edit. Core/Icons.lua reads it.
local _, ns = ...
ns.IconData = [==[
10_2_RaidAbility_BurningRoots|Burn Stick; Burning Things; Burning Tent|
10_2_RaidAbility_FlamingTree|Scorched Bark|
10Prof_PortableTable_Alchemy01|Alchemy Laboratory|
10Prof_Table_Leatherworking01|Tanning|
10Prof_Table_Tailoring01|Spinning Wheel|
8XP_VulperaFlute|Tenn's Road-Worn Flute; Tallstrider Call|
9XP_Sigil_Ardenweald01||
Ability_Ambush|ggggfg; Summon Dalaran Serpent; Prowl; Humanoid Tracking|all eye feral heightened instinct passive quickness ryson's seeing senses shadowmeld vanish winterax wisdom
Ability_Argus_DeathFog|Unnerving Mist; Resurrection Tracker; Emanating Mist|
Ability_BackStab|Emblem of Dishonor; Dismember; Shred; Execute|deep wound fatal wounds bite claw devious exploit exsanguination fatality felstriker impale puncture puncturing rend shank strike tooth weakness windstriker
Ability_BossFelOrcs_Necromancer_Purple|Raise Khan|
Ability_BullRush|War Stomp; Challenging Shout; Enrage|rage stance battleground effect fortitude fury summon bestial def frenzied growl howl off pet regeneration tamed barkskin bear beast blessing break call copy damage demonic ended entering forceful gorilla gryphon
Ability_CheapShot|Cheap Shot; Shadowstalker Stab; Shadowstalker Slash|sapta sight attack cowardice expose murky permafear pet spotter summoned surprise
Ability_Creature_Cursed_01|Agent of Nozdormu; Incendius' Fury|
Ability_Creature_Cursed_02|Debuff; Hallow's End Candy; Curse of Vulnerability|bleed death kill maim mark
Ability_Creature_Cursed_03|Curse of the Firebrand; Corruption of the Earth; Curse of Despair|decay decomposition rapid ruination
Ability_Creature_Cursed_04|BM OFF; Drain Blood|
Ability_Creature_Cursed_05|Avatar; PvP Rules Enabled (HARDCODED); Spirit Chains|crushing curse despair frigid guarded ice power shame
Ability_Creature_Disease_01|Numbing Poison; Gordo's Report; Throw Food; You Smell Like Garbage; Digging|repairing
Ability_Creature_Disease_02|Toxic Vapors; Digestive Acid; Summon Poison Cloud|blight curse decay gas irradiated miasma nauseous plague radiation reeking sickness
Ability_Creature_Disease_03|Atrophic Poison; Decrepit Fever; Putrid Bite; High-Yield Radiation Bomb|fel fumes mycosis numbing scarred skunk spore spray thro
Ability_Creature_Disease_04|Emerald Nightmare; From the Firelands; Rabid Frenzy|fel lingering
Ability_Creature_Disease_05|Soul Essence; Blessing of Ji'zhi; Necrotic Aura|impair putrescent
Ability_Creature_Poison_01|Intoxicating Venom; Corrosive Bite; Devour|fetch miasma rabies reeking
Ability_Creature_Poison_02|Potent Anti-Venom; Mother's Milk; Maggot Goo; Larva Goo|activate vents breath catalyst slime acid blast caustic corrosive corruption cremation dive emerald explosive falling fists foul gunk hallowed hive'zara light over radiant rain rapid rocks roll shell siphon stinky
Ability_Creature_Poison_03|Enervate; Tranquilizing Poison; Necrotic Poison|
Ability_Creature_Poison_04|Putrid Vine; Dreamroot; Fel-Tainted Branch; Lucid Dreaming; Poisoned|
Ability_Creature_Poison_05|Disgusting Oozeling; Spirit of Zandalar; Summon Disgusting Oozeling; Oozeling's Disgusting Aura|hateful bite bolt chaos dreams lethargic paralyze resolve strike wanderer's
Ability_Creature_Poison_06|Bubbling Green Ichor; Viscous Venom; Sebacious Poison; Corrupted Blood of Eranikus; Slime; Gooped; Hellish Indigestion|goo irradiated summon toxic acidic astringent bolt burst caustic curse decay essence excitable highly malignancy mildly noxious overflow poisoned putrefaction silken spider strain tears tomb trap
Ability_CriticalStrike|Critical Strike; Recklessness; Power Stance II|strength wound armor lash tendon ankle cleave clenched crippling defias expose finesse juggernaut lethality low melee mortal pierce pinchers puncture reckless relentless restless rip slice swipe tail vicious vital weakness
ability_deathknight_boneshield|Intact Limbs|
ability_deathknight_hemorrhagicfever|Wrack|
ability_deathknight_pillaroffrost|Furious Smash|
ability_deathwing_grasping_tendrilsgreen|Emerald Lightning|
Ability_Defend|Block; Shield Block; Tough Shell|defensive state 100 blocking defense evade improved jang'thraze lightning redoubt reflexes skin thick
Ability_DemonHunter_ChaoticImprint_Arcane|Leyline Convergence; Elemental Convergence|
Ability_DemonHunter_ChaoticImprint_Fire|Demonic Brand|
Ability_DemonHunter_EmpowerWards|Marks of the Legion|
Ability_DemonHunter_FieryBrand|Chaos Brand|
Ability_Devour|Toughen Hide; Bear Hug; Silithid Swarm Passive|slam roar terrifying bile cowering gahz'ranka gahz'rilla head howl intimidation retcher smash sweeping
Ability_DragonRiding_HaltTheWinds01|Call the North Wind|
Ability_Druid_AquaticForm|Aquatic Form; Aquatic Form (Passive); Riptide Bubbles|
Ability_Druid_Bash|Brutal Impact|
Ability_Druid_Berserk|Empowered Roar|
Ability_Druid_CatForm|Cat Form; Cat Form (Passive); Feral Swiftness|dire feline focus idol life symbols unending
Ability_Druid_CatFormAttack|Claw of Shalla'kal; Skeletal Artifact; Shapeshifting Specialization; Feral Combat Specialization|increased
Ability_Druid_ChallangingRoar|Challenging Roar; Piercing Howl; Howling Blade|aspect berserk frenzy rage tender's thekal
Ability_Druid_Cower|Scare Beast; Trick; Deserter|coward danger
Ability_Druid_CresentBurn|Starfall; Lucent Beam; Lunar Rage|
Ability_Druid_Cyclone|Wild Offering; Emblem of the Wild Gods; Malleable Essence of Nature; Entangling Shot; Cyclonic Winds; Emerald Stasis|
Ability_Druid_Dash|Bestial Swiftness; On the Move|
ABILITY_DRUID_DEMORALIZINGROAR|Gray Bear Tongue; Kamuro's Head; Demoralizing Roar; Feral Aggression; Spirit Bond|cry howler's
Ability_Druid_Disembowel|Vicious Hook Talon; Rake; Debilitating Charge; Atal'ai Corpse Eat|consume mangle ruthlessness shred
Ability_Druid_Dreamstate|Dream Copy; Sleep; Manifesting Dreams|awaken emerald freed nightmare roar
Ability_Druid_Eclipse|Relic of the Fang; Relic of the Claw; Relic of the Silent Shadow; Prism of Duality|
Ability_Druid_EmpoweredRejuvination|Deeper Wilds; Rejuvenating|
Ability_Druid_EmpoweredTouch|Genesis; Bolstering Spores; Revitalize|
Ability_Druid_Enrage|Improved Enrage; Survival of the Fittest; Burning Ichor|webs
Ability_Druid_FerociousBite|Bestial Wrath; Ferocious Bite; Copy of Ferocious Bite|ally exposed rabid rend stalker's
Ability_Druid_FlightForm|Flight Form|
Ability_Druid_Flourish|Wild Growth; Bargain Bush|
Ability_Druid_FocusedGrowth|Commune; Revitalization; Recuperating|
Ability_Druid_ForceofNature|Poisoned Sapling; Force of Nature; Seed of Eternity|cenarius gift
Ability_Druid_FortifiedBark|Ironbark|
Ability_Druid_GaleWinds|Gale Winds; Boon of Air; Whirlwind Knockback|wind channeling cyclonic fetters scorching spike strike
Ability_Druid_GiftoftheEarthmother|Living Seed; Seed of Renewal|
Ability_Druid_HealingInstincts|Twin Howl|
Ability_Druid_ImprovedMoonkinForm|Moonkin Form|
Ability_Druid_ImprovedTreeForm|Mark of the Warden|
Ability_Druid_KingoftheJungle|King of the Jungle|
Ability_Druid_Lacerate||
Ability_Druid_LunarGuidance|Ancestral Guidance; Revive; Moonlit Curse|override
Ability_Druid_ManaTree|Hyjal's Wisdom; Healing Blossom; Seed of Renewal Effect; Planting Seed|collapse crown heavenly heavens
Ability_Druid_Mangle|Beast of the Unseen Path|
Ability_Druid_Mangle2|Mangle|
Ability_Druid_MasterShapeshifter|Power of the Wild; Power Shredder|
Ability_Druid_Maul|Scrawny Ursera Claw; Pet Aggression; Summon Wolfguard Worg; Savage Maul|
Ability_Druid_NaturalPerfection|Natural Guidance|
ABILITY_DRUID_NOURISH|Idol of Swiftness|
Ability_Druid_Overgrowth|Prismatic Affliction|
Ability_Druid_OwlkinFrenzy|Elune's Fires|
Ability_Druid_PredatoryInstincts|Natural Instinct|
Ability_Druid_PrimalAgression|Bloodbark Cleave; Rend and Tear|
Ability_Druid_PrimalTenacity|Animal Fury; Bloodlust Pursuit|
Ability_Druid_Prowl|Feline Blessing of the Silent Shadow|
Ability_Druid_Rake|Claw; Judgement of Wisdom Intermediate; Razormane Wolf|savannah bloodshot call cub cubs furious pounce swipes unrelenting
Ability_Druid_Ravage|Savage Fury; Lacerate; Rupture|
Ability_Druid_Replenish|Warden of Life; Warden of Spirit|
Ability_Druid_SkinTeeth|Savage Roar; Sustained Roar|
Ability_Druid_Starfall|Path of no Steps; Path of No Steps - Give Rune; Foul Breath|lunar bombardment cascade
Ability_Druid_StellarFlare|Lunar Effusion|
Ability_Druid_SupriseAttack|Summon Moonstalker Runt; Pounce; Pounce Bleed|blessed cat great light low prowl spirit vision
Ability_Druid_Swipe|Summon Tamed Hyena; Wild Strike; Wild Strikes|
Ability_Druid_TigersRoar|Survival Instincts|
Ability_Druid_TravelForm|Travel Form; Travel Form (Passive)|
Ability_Druid_TreeofLife|Tree of Life; Tree of Life (Passive); Duty of the Warden|force nature
Ability_Druid_TwilightsWrath|Drain Vitality|
Ability_DualWield|Knife Set; Dual Wield; Flourish; Dual Wield Specialization|aura edge fillet fish general holy icy josh's light phase power predator's righteous righteousness shield spell update veins vengeance zone
Ability_DualWieldSpecialization|Dual Wield Specialization|
Ability_Ensnare|Web; Linen Boots; Linen Cloak|gloves silk leggings robe shirt shoulders bag mageweave vest filigreed black circlet runecloth pants mooncloth red gown belt shadow cord cuffs flame pearly pristine shining silky woolen earthen earthenweave felcloth
Ability_Evoker_DiscerningEye|Eye of Drakkisath; Newborn Shriekling|
Ability_Evoker_DragonRage2|Red Eyes|
Ability_Evoker_DragonRage2_Blue|Blue Eyes|
Ability_Evoker_DragonRage2_Green|Green Eyes|
Ability_Evoker_EmeraldBlossom|Portal Effect: Emerald Dream|
Ability_EyeOfTheOwl|Great Horned Owl; Hawk Owl; Sentinel's Sight; Eagle Owl; Eyes of the Beast; Share Powers; Mighty Intellect|attack faster summon detection stealth slower companion iii agent beverage bird bloodsail elune eye far farsen's field gift halaan's hover improved minor pepe sentry snowy subtlety summit tamed vii wisp
Ability_FiegnDead|Play Dead; Thistlefur Death; Riverpaw Death|remorseless attacks chance crushridge cub frostsaber relentless second stromgarde
Ability_Fixated_State_Blue|Fixate|
Ability_Fixated_State_Red|Angry!; Command: Kill!; Fixate|mark raven
Ability_Fomor_Boss_Shout|Mugg's Fury|
Ability_Foundryraid_TrainDeath|Training Lesson|
Ability_GhoulFrenzy|Rip; Rooting Attack; Rooting Attack III|flurry double flesh frenzy agonizing blood claw eskhandar's ferocity pain pinch rake ravage ravenous rend rot savage shred slash speed strike tactical thrash tight triple
Ability_Gift_of_Earth|Crumbling Hearthstone|
Ability_GlaiveToss|Glaive Thrower; Fire Glaive; Launch Glaive|load
Ability_GolemStormBolt|Bombard; Fire II; Fire III|shot scatter head hip poultry precision rock throw cannon summon 800m bows crimson crossbows experiment gun guns mastery scarlet
Ability_GolemThunderClap|Gerenzo's Mechanical Arm; Unarmed; Skin of Rock; Crystal Gaze|stone intimidating shout knockdown strength cap combat divine emberseer feral fist giant gift growing improved magenta passive petrify proc repulsive roar sickness slayer spectral
Ability_Gouge|Rend; Lacerations; Muscle Tear|improved puncture wound bane bite blood bloodmail blow brain claw cooldown crushing damage decapitate dismember drain eagle fatal heart impale jeklik's lacerate lacerating mana offering phalanx pierce reduction rending rot
Ability_HeroicLeap|Defense Protocol: Goodbye|
Ability_Hibernation|Detect; Eye Peck; Glimpse of Instincts|form moonstalker tag agility bomb clear cloud coat covering deep dust idle invis jet mental panda pet recovery sleep slumber smoke soot steam thistlefur
Ability_Hunter_AimedShot|Viper Sting; Trueshot; Poultry Precision (Guns) - Viper Sting|800m aimed bows crossbows experiment improved shot
Ability_Hunter_AnimalHandler|Kestrel; Summon Hawk|
Ability_Hunter_AspectMastery|Improved Shifting Power|
Ability_Hunter_AspectoftheFox|Wave Fox Fur Tuft; Trickster's Dance|
Ability_Hunter_AspectoftheIronHawk|Seal of the Ranger|
Ability_Hunter_AspectOfTheMonkey|Aspect of the Monkey; Improved Aspect of the Monkey; Natural Reaction|aspects
Ability_Hunter_AspectoftheViper|Aspect of the Viper; Embrace of the Viper|
Ability_Hunter_Assassinate|Search Corpse|
Ability_Hunter_Assassinate2|Kill Shot; Wicked Shot; Poultry Precision (Guns) - Kill Shot|800m bows crossbows experiment
Ability_Hunter_BarbedShot|Serrated Barb|
Ability_Hunter_BeastCall|Prairie Dog Whistle; Orcish Orphan Whistle; Human Orphan Whistle; Bird Whistle; Call Pet; Summon Prairie Dog; Call Friends|ground squirrel brown red happy tallstrider thisalee's
Ability_Hunter_BeastCall02|Beast Training; Training Lesson|
Ability_Hunter_BeastSoothe|Revive Pet; Soothe Animal; Speak with Animals|improved
Ability_Hunter_BeastTaming|Taming Rod; Tame Beast; Tame Ice Claw Bear; Tame Large Crag Boar|crawler stalker adult annihilation armored dire galestrider golemagg's leopard lesson lurker mottled nightsaber plainstrider prairie scorpid screecher snow strigid surf swoop trust vuldren webwood wolf
Ability_Hunter_BeastTraining|Bag of Pet Treats; Feed Pet Effect; Fetch!; Pockets of Treats|kyle lunch
Ability_Hunter_BeastWithin|Improved Bestial Wrath; The Beast Within|
Ability_Hunter_BlackIceTrap|Freezing Trap|
Ability_Hunter_CatlikeReflexes|Catlike Reflexes; Stalker; Feral Dedication|
Ability_Hunter_ChimeraShot2|Chimera Shot; Poultry Precision (Bows) - Chimera Shot; Poultry Precision (Guns) - Chimera Shot|800m crossbows experiment
Ability_Hunter_CobraStrikes|Cobra Strikes|
Ability_Hunter_CriticalShot|Critical Shot; Scorpid Sting; Corrupted Shot|poultry precision 800m bows crossbows experiment guns
Ability_Hunter_DisarmingShot|Kill Shot|
Ability_Hunter_Displacement|Hit and Run|
Ability_Hunter_EagleEye|Eagle Eye; Ryson's Eye in the Sky; Peck|add companion druid mind summon summons talon vision
Ability_Hunter_ExplosiveShot|Poultry Precision (Guns) - Explosive Shot; Poultry Precision (Guns) - Explosive Shot Impact; Poultry Precision (Bows) - Explosive Shot|crossbows 800m experiment
Ability_Hunter_Fervor|Speak With Animals|
Ability_Hunter_FocusedAim|Improved Volley; Precision; Air Rifle Score|
Ability_Hunter_GoForTheThroat|Stalked|
Ability_Hunter_Harass|Primal Blessing; Enraged Regeneration; Flanking Strike|berserker discharge forecast wicked
Ability_Hunter_Harpoon||
ABILITY_HUNTER_HUNTERVSWILD|Thrill of Adventure|
ABILITY_HUNTER_INVIGERATION|Invigoration|
Ability_Hunter_KillCommand|Kill Command; Force Compliance|
Ability_Hunter_LockAndLoad|Lock and Load|
Ability_Hunter_LongShots|Sniper Training; Sniper's Aim|
Ability_Hunter_MarkedForDeath|Call Your Shot; Furnace Surge; Marked for Detonation|tracking
Ability_Hunter_MasterMarksman|Master Marksman; Locked In; Thirst of Vis'era|corrupted fury molten
Ability_Hunter_MasterTactitian|Resourcefulness; Spotted!; Tortuous Rebuke|ambition ambitious discipline pursuit survivalist's
Ability_Hunter_MendPet|Paw of Sin'Dall; Small Furry Paw; Mend Pet; Survival Instinct; Dark Restore|improved
Ability_Hunter_Misdirection|Ferocity|
Ability_Hunter_Pathfinding|Ghostly|
Ability_Hunter_Pet_Bat|Severed Bat Head; Deafened; Demoralizing Screech; Frenzied Dive|summon estelenn aspect blessing burst despawn hanging hir'eek jeklik siopi sonic zotl
Ability_Hunter_Pet_Bear|Ol' Sooty's Head; Elmpaw's Head; Kuroma's Head; Feral Charge (Bear); Defender of the Timbermaw; Strength of the Bear|barkskin
Ability_Hunter_Pet_Boar|Charge; Summon Snortsnout; Battle Snort|boar's conqueror corpsefeeder delight lucky shovelnose snout
Ability_Hunter_Pet_Cat|Predatory Strikes; Summon Zulian Guardians; Cheetah Sprint|heart lion speed
Ability_Hunter_Pet_CoreHound|Summon Core Hound; Core Hound's Call; Magmadar's Return|flame scale servant
Ability_Hunter_Pet_Crab|Pinch|
Ability_Hunter_Pet_Crocolisk|Ferocity of the Crocolisk; Dismember|
Ability_Hunter_Pet_Devilsaur|Ride Kaiju|
Ability_Hunter_Pet_DragonHawk|Aspect of the Falcon|
Ability_Hunter_Pet_Gorilla|Mechanical Yeti; Tranquil Mechanical Yeti; Mechanical Greench; Savage Pummel; Summon Mechanical Yeti; Thunderstomp|power
Ability_Hunter_Pet_Hyena|Ferocity; Tendon Rip|
Ability_Hunter_Pet_Owl|Head of Ossirian the Unscarred; Severed Owl Head; Intact Owl Body; Accuracy of the Owl|
Ability_Hunter_Pet_Raptor|Lar'korwi's Head; Venomhide Hatchling; Summon Venomhide Hatchling; Blood-crazed Spirit; Primal Instinct|agility clever rend savage strikes
Ability_Hunter_Pet_Scorpid|Mutate Bug|
Ability_Hunter_Pet_Silithid|Silithid Darter; Despawn Silithid Darter; Summon Tamed Silithid Tank|
Ability_Hunter_Pet_Spider|Severed Spider Head; Widow Bite; Blessing of Shadra; Summon Spawn of Shadra|mar'li aspect spinners subjugated
Ability_Hunter_Pet_TallStrider|Summon Tallstrider Hatchling; Strider Kick|
Ability_Hunter_Pet_Turtle|Riding Turtle; Shell Shield; Polymorph|
Ability_Hunter_Pet_Vulture|Demoralizing Screech|
Ability_Hunter_Pet_WindSerpent||
Ability_Hunter_Pet_Wolf|Wolfshead Trophy; Summon Scarlet Hound; Furious Howl; Spirit of the Alpha|prairie pup
Ability_Hunter_Pet_Worm|Bitter Baitling; Unorthodox Hex Stick; Summon Bitter Baitling|
ABILITY_HUNTER_POSTHASTE|Mod Creature Haste|
Ability_Hunter_PotentVenom|Poison Dart|
Ability_Hunter_Quickshot|Quick Shot; Serpent Sting; Improved Serpent Sting|poultry precision 800m bows crossbows experiment guns stings
Ability_Hunter_RapidKilling|Rapid Killing; Mark of Blood|
Ability_Hunter_RapidRegeneration|Rapid Recuperation|
Ability_Hunter_Readiness||
Ability_Hunter_Resourcefulness|Trap Launcher|
Ability_Hunter_RunningShot|Rapid Fire; Haste|
Ability_Hunter_SentinelOwl|Being Hunted|
ABILITY_HUNTER_SEPARATIONANXIETY|Fire Crown|
Ability_Hunter_SerpentSwiftness|Serpent Spread|
Ability_Hunter_SilentHunter|No Man's Land|
Ability_Hunter_SnakeTrap|Serpentine Spirit|
Ability_Hunter_SniperShot|Hunter's Mark; Sniper Shot; Improved Hunter's Mark|ranged hit chance increased bonus tag arlokk arrow attack bubbles charge crit didier elixir endless expose opportunity order refocus tactical watchman's weakness
Ability_Hunter_SteadyShot|Steady Shot; Poultry Precision (Guns) - Steady Shot; Poultry Precision (Bows) - Steady Shot|800m crossbows experiment
Ability_Hunter_SurvivalInstincts|Spirit Hunt|
Ability_Hunter_SwiftStrike|Mongoose Bite; Weapon Mastery; Raging Blow|expose prey retaliate
Ability_Hunter_ZenArchery|Careful Aim; Charged Shot|
Ability_ImpalingBolt|Arcane Shot; Improved Arcane Shot; Arcane Shot Mana Reduction|increase poultry precision cast damage duration pushback spike 800m barkskin blast bows chance cost critical crossbows decrease experiment guns holy hook judgement multi pointy shapeshift shock shove soul volley weakened
Ability_IronMaidens_BloodRitual|Drain Blood|
Ability_IronMaidens_CorruptedBlood|Boiling Scream; Dire Laceration; Blood Rite|
Ability_IronMaidens_WhirlofBlood|Rending Whirl|
Ability_Kick|Speed; Fall down; Snap Kick|punt amnennar's blade blow costume endless improved knockback mournful ninja retrieve scroll silenced surefooted wrath
Ability_Mage_ArcaneBarrage|Arcane Barrage; Enchanted Flare; Expelling Mana|bolt
Ability_Mage_ArcaneBarrage_nightborne|Expelling Mana|
Ability_Mage_ArcaneSurge|Focal Blast|
Ability_Mage_BrainFreeze|Fireball!; Brain Freeze;  Teach Living Bomb|
Ability_Mage_Burnout||
Ability_Mage_BurstOfCold||
Ability_Mage_ChilledToTheBone|Glaciate|
Ability_Mage_ColdAsIce|Frost Potency; Sleeting Snow|
Ability_Mage_ConjureFoodRank12|Vial of Earth Song Water; Stratholme Holy Water; Extinguish Woodwyrd|
Ability_Mage_ConjureFoodRank9|Slice of Carrie's Apple Pie|
Ability_Mage_DeepFreeze|Deep Freeze; Frost Tomb; Ice Blast|howling
Ability_Mage_FieryPayback|Infernalist; Bloodthirsty; Brilliant Conflagration|
Ability_Mage_FireStarter|Sunfire; Spreading Pain; Crimson Flare|blast forge
Ability_Mage_Freeze|Bitter Cold|
Ability_Mage_FrostFireBolt|Frostfire Bolt|
Ability_Mage_HotStreak|Hot Streak; Blazing Wounds|
Ability_Mage_ImprovedPolymorph|Shafety Sheep; Sheep Caught!|
Ability_Mage_IncantersAbsorbtion|Charged Inspiration; Stop!; Read Leyline|
Ability_Mage_LivingBomb|Living Bomb; Destroy; Miniaturized Combustion Chamber|
Ability_Mage_MassInvisibility|Translocate; Inexorable Advance|
Ability_Mage_MissileBarrage|Missile Barrage; Prismatic Bolt|
ABILITY_MAGE_MOLTENARMOR|Molten Armor; Boon of Fire; Demonic Aegis|skin
Ability_Mage_NetherWindPresence|Enchanted Gyrozephyr; Reintegration; Liminal Passage; Arcane Angling|mana bounding controlled displacement overflowing wrath
Ability_Mage_PotentSpirit|Spiritual Protection|
Ability_Mage_ShatterShield|Speed|
Ability_Mage_StudentOfTheMind|Gneurostatic Protection; Boosted Spirit|
Ability_Mage_TormentOfTheWeak|Fury of the Blood Loa|
Ability_Mage_WaterJet|Waterbolt Volley; Drench|
ABILITY_MAGE_WINTERSGRASP|Fingers of Frost|
Ability_Mage_WorldInFlames|Sweltering Heat; Flare; Divine Conflagration|blistering vent
Ability_Marksmanship|Volley; Longshot II; Shoot Bow|finesse gun power thrown crossbow iii precision rifle rifleman shot arrow aynasha's copy critical fake frost guns hit hold increased long machine marksman mortar poultry range silithus talented tauren unsheathe
Ability_MeleeDamage|One-Handed Swords; Two-Handed Swords; Sword Mastery|strike dagger iii evasive numbing shadow slash disabled weapon power sharp finesse nimble raptor reflexes slowing specialization copy corrupted damage increase melee overpower parry whetstone
Ability_Miling|Field Medicine Kit|
Ability_Monk_BreathofFire|Flame Roar|
Ability_Monk_ForceSphere_arcane|Unstable Elemental Core|
Ability_Monk_HealthSphere|hh10|
Ability_Monk_RenewingMists|Renewing Fog|
Ability_Monk_RideTheWind|Elemental Blessing|
ability_monk_roundhousekick|Knockdown Kick; Forceful Kick|
Ability_Monk_RushingJadeWind|Mark of Akir; Infusion of Wind; Wind Cleave|charged spike
Ability_Mount_BlackDireWolf|Horn of the Black Wolf; Horn of the Timber Wolf; Horn of the Red Wolf; Horn of the Brown Wolf; Large Timber Wolf; Black War Wolf; Swift Brown Wolf|beta blood epic general's ground guard's lieutenant loyal mod speed
Ability_Mount_BlackPanther|Reins of the Night saber; Reins of the Spotted Nightsaber; Reins of the Striped Nightsaber; Shadumbra's Head; Summon Panthers; Panther; Black War Tiger|sentinel swift mistsaber stormsaber trainee's
Ability_Mount_Charger|Summon Charger; Beatrix Spell 1; Thundering Hooves|forsaken
Ability_Mount_Drake_Bronze|Out of Bounds|
ABILITY_MOUNT_DREADSTEED|Summon Dreadsteed; Scarlet Steed|
Ability_Mount_FireRavenGodMountPurple|Decaying Spirit|
ABILITY_MOUNT_GOLDENGRYPHON|Flight Path|
Ability_Mount_JungleTiger|Reins of the Bengal Tiger; Reins of the Leopard; Reins of the Primal Leopard; Reins of the Tawny Sabercat; Aspect of the Cheetah; Tiger's Fury; Golden Sabercat|dawnsaber swift striped zulian blessing helm pathfinding shirvallah thekal wolfshead
Ability_Mount_Kodo_01|Gray Kodo; Great White Kodo; Lavender Kodo; Black War Kodo; Pack Kodo|
Ability_Mount_Kodo_02|Green Kodo; Teal Kodo|
Ability_Mount_Kodo_03|Brown Kodo; Black War Kodo; Great Brown Kodo; Reins of the Pack Kodo; Riding Kodo; Caravan Kodo|
Ability_Mount_MechaStrider|Red Mechanostrider; Blue Mechanostrider; Green Mechanostrider; Unpainted Mechanostrider; White Mechanostrider; Steel Mechanostrider; Purple Mechanostrider|swift battlestrider black fluorescent icy mod yellow
Ability_Mount_MountainRam|Gray Ram; Brown Ram; White Ram; Harness: Black Ram; Blue Ram; Frost Ram; Black War Ram|swift battle charger stormpike
Ability_Mount_NightmareHorse|Black War Steed Bridle; Black Stallion; Rushing Dark Riders|
Ability_Mount_PinkTiger|Reins of the Winterspring Frostsaber; Aspect of the Beast; Untrackable; Hunter Pet Scaling|shaman
Ability_Mount_Raptor|Whistle of the Mottled Red Raptor; Whistle of the Emerald Raptor; Whistle of the Turquoise Raptor; Whistle of the Violet Raptor; Summon Ivory Tallstrider; Obsidian Raptor; Summon Brown Tallstrider|swift black blood blue olive orange ravasaur venomhide war caked fury gray pink purple
Ability_Mount_Raptor_Black|Carnage's Head|
Ability_Mount_RidingHorse|Black Stallion Bridle; Palomino; Pinto Bridle; White Stallion; Brown Horse; Chestnut Mare; Swift Palomino|steed commander's ground knight lieutenant's mod speed standard
Ability_Mount_SpectralTiger|Reins of the Swift Spectral Tiger|
Ability_Mount_Undeadhorse|Horn of the Skeletal Mount; Red Skeletal Horse; Blue Skeletal Horse; Brown Skeletal Horse; Green Skeletal Warhorse; Rivendare's Deathcharger; Purple Skeletal Warhorse|steed reins black dark ochre deathcharger's faladiel's gryphon hitching kodo note post riding summon
Ability_Mount_WarHippogryph|Everlasting Bond|
Ability_Mount_WhiteDireWolf|Horn of the Winter Wolf; Horn of the Gray Wolf; Horn of the Dire Wolf; Horn of the Arctic Wolf; Summon Tracking Hound; Swift Timber Wolf; Frostwolf Howler|outrider pup snowy leader leap lone pack spirit trainee's
Ability_Mount_WhiteTiger|Reins of the Striped Frostsaber; Reins of the Spotted Frostsaber; Reins of the Nightsaber; Reins of the Swift Frostsaber; Aspect of the Pack; Blood-Caked Tiger|dawnsaber head leopard's mistsaber stormsaber
Ability_Paladin_ArtofWar|The Art of War; Righteous Inquisition; Sunlight|enraged light
Ability_Paladin_BeaconofLight|Beacon of Light; Anointed By Light; Anointed By Elune|beacon's companion darkness loa suppressing undeath
Ability_Paladin_BlessedHands|Helping Hand; Sun's Blessing; Enhanced Blessings; Dormant Rune|light torch
Ability_Paladin_BlessedMending|Sacred Shield; Divinity|
Ability_Paladin_BlindingLight2|Confounding Flash|
ABILITY_PALADIN_DIVINESTORM|Divine Storm; Blades of Light|
Ability_Paladin_EmpoweredSealsTruth|Seals|
Ability_Paladin_EnlightenedJudgements|Enlightened Judgements; Champion of the Light|
Ability_Paladin_GaurdedbytheLight|Sacred Shield; Holy Fortitude; Within Light|dwindling hope
Ability_Paladin_HammeroftheRighteous|Hammer of the Righteous; Righteous Reckoning|
Ability_Paladin_InfusionofLight|Infusion of Light; Empowered Renew; Condemnation|radiance ritual unleashed
Ability_Paladin_JudgementBlue|Sanctified Judgement|
Ability_Paladin_JudgementofthePure|Execution Sentence; Light's Vigil|
Ability_Paladin_JudgementoftheWise|Execution Sentence|
Ability_Paladin_JudgementRed|Judge Unworthy; Swift Judgement|
Ability_Paladin_LightoftheMartyr|Martyrdom|
Ability_Paladin_RighteousVengeance|Righteous Judgement; Righteous Vengeance|
Ability_Paladin_SacredCleansing|Libram of Holy Alacrity; Boundless Light|
Ability_Paladin_SanctifiedWrath|Improved Hammer of Wrath; Consecrated Weapon; Divine Hammer|
Ability_Paladin_SheathofLight|Radiant Divide|
Ability_Paladin_ShieldoftheTemplar|Templar; Templar's Bulwark|
Ability_Paladin_ShieldofVengeance|Shield of Righteousness; Shielded in Righteousness|
Ability_Paladin_SwiftRetribution|Seal of the Warrior|
Ability_Parry|Deflection; Spirit Weapons; Summon Rend Blackhand|blade dance deflecting
Ability_Physical_Taunt|Beast Lore; Growl; Darkshore Frenzy|hostility threat amnesia being calm chomp earth grace hunted incite mastery reduce terrify triple
Ability_PierceDamage|Spears; Mortal Shots|
Ability_PoisonArrow|Expired Poison; Poison Sting|
ABILITY_POISONS|Instant Poison; Instant Poison III; Toxin Extractor; Poisoned Harpoon; Fast Acting Poison; Poisoned Shot|bonescythe bracer gabbar grass improved jom killer parasite venomhide
ABILITY_POISONSTING|Crippling Poison; Scorpid Worker Tail; Grilled King Crawler Legs; Stonelash Flayer Stinger; Paralyzing Poison; Venom Sting; Summon Tamed Scorpid|blood bloodfly broodling debilitate poisonous proboscis
Ability_Priest_BindingPrayers|Dreamform|
Ability_Priest_Cascade_Shadow|Singularity|
Ability_Priest_SavingGrace|Divine Grace|
Ability_Priest_ShadowyApparition||
Ability_Priest_SoulWarding|Contingency Plan|
Ability_PVP_GladiatorMedallion|Roar of the Crowd|
Ability_Racial_Avatar|Toughness; Hunter's Will; Berserker Stance|aggression divine echoes general's giants lord mountain passive stoneform sword track vengeance
Ability_Racial_BearForm|Bear Form (Passive); Cat's Agility; Kinelory's Bear Form|dire plucky resumes add cat chicken combat curses druid feral forms human passive2 serpent summons
Ability_Racial_BloodRage|Frenzied Command; Battle Fury; Bloodtooth's Totum|rage crown fire frenzy improved kill malice roar savage soul strikes stromgarde trogg urge windsor's
Ability_Racial_Cannibalize|Daunting Growl; Crazed Hunger; Distracting Pain|bite blood consume consumption defense dire eating feast frenzy intimidating leech prey primal quick savage snap soul tap threatening vicious
Ability_Racial_Darkflight|Poised|
Ability_Racial_ForceShield|Impervious|
Ability_Racial_Regeneratin|Rapid Regeneration|
Ability_Racial_ShadowMeld|Defense; Quickness; Enveloping Shadows|out pool shadow
Ability_Racial_TailSwipe|Tail Lash|
Ability_Racial_Ultravision|Summon Tamed Tallstrider|
Ability_Repair|Summon Remote-Controlled Golem; Summon Explosive Sheep; Summon Rusty Chest|dragonling arcanite assistance bomb bounding control goblin lost mithril module shadow
Ability_Rogue_Ambush|Heroic Strike; Improved Heroic Strike; Precision|poison arcane backstab dead deadly feint greater heal missiles occult rejuvenation wake
ability_rogue_blackjack|Set of Maces; Quick Getaway|
Ability_Rogue_BloodSplatter|Carnage; Grievous Garrote|
Ability_Rogue_BloodyEye|Just a Flesh Wound; Watchful Eye; Blind|
Ability_Rogue_CheatDeath|Cheat Death; Avoidance; Preternatural Evasion|
Ability_Rogue_CutToTheChase|Cut to the Chase|
Ability_Rogue_DeadlyBrew|Mutilate; Deadly Brew|
Ability_Rogue_DeviousPoisons|Sludge; Toxic Pool|
Ability_Rogue_Disembowel|Envenom|
Ability_Rogue_Disguise|Venture Co Disguise; Defias Disguise; South Seas Pirate Disguise; Stonesplinter Trogg Disguise|costume illusion ogre perm transform 3000 angler bat bishop copy corpse cunning dalaran dark deceit dwarf exploded flip gathering gobmogrified gordok intelligence iron jeklik master out peasant peon purple scarlet
Ability_Rogue_Distract|Improved Distract|
Ability_Rogue_DualWeild|Deadly Poison; Deadly Poison III; Deadly Toxin IV; Venomhide Poison; Copy of Deadly Poison IV|blades serrated
Ability_Rogue_EnvelopingShadows|Umbral Slash; Bounding Shadow; Creeping Darkness|burst decree fire kharon's malady pool presence ruinous shadowy torrent vent
Ability_Rogue_Eviscerate|Cruelty; Coup de Grace; Ruthless|
Ability_Rogue_FanofKnives|Fan of Knives|
Ability_Rogue_FeignDeath|Feign Death; Vile Poisons; Improved Feign Death|cheating dead morale opening play unflinching
Ability_Rogue_Feint|Disengage; Feinting Strike; Sleight of Hand|
Ability_Rogue_FindWeakness|Expose Weakness; Indiscriminate Outburst|
Ability_Rogue_FleetFooted|Poised; Composure|
Ability_Rogue_FocusedAttacks|Focused Attacks|
Ability_Rogue_Garrote|Copy of Garrote|
Ability_Rogue_HonorAmongstThieves|Honor Among Thieves|
Ability_Rogue_HungerforBlood|Taste for Blood|
Ability_Rogue_KidneyShot|Kidney Shot; Improved Kidney Shot; Bruising Blow|unarmed
Ability_Rogue_MasterOfSubtlety|Master of Subtlety; Stalk; Stalking Shadows|enveloping shadow shadowstep trap
Ability_Rogue_PoisonedKnife|Poisoned Knife; Poisoned Blades|
Ability_Rogue_PreyontheWeak|Revealed Weakness|
Ability_Rogue_QuickRecovery|Rolling with the Punches; Demon Charge; The Thrill|
ability_rogue_restlessblades|Restless Blades; Flash of Steel|
Ability_Rogue_Rupture|Grand Marshal's Left Hand Blade; Premier Grand Marshal's Left Hand Blade; Lung Puncture; Improved Rupture; Thousand Cuts|blood splatter
Ability_Rogue_Shadowstep||
Ability_Rogue_Shadowstrike|Shadow Strike|
Ability_Rogue_ShadowStrikes|Mutilate|
Ability_Rogue_SinisterCalling|Strikes of the Sinister|
Ability_Rogue_SlaughterfromtheShadows|Slaughter from the Shadows; Cutthroat|
Ability_Rogue_SliceDice|Slice and Dice; Slow; Sweeping Strikes|blade bonescythe breastplate copy dance elixir endless flurry improved quick rapidity
Ability_Rogue_Sprint|Mithril Spurs; Running Speed; Improved Sprint; Intercept|flee defias escape plan scout attempt blessing coin cooldown duration effect flip glory increase marked melee mod reduction shot snack trail troll zephras
Ability_Rogue_Sprint_Blue|!deepS|
Ability_Rogue_StayofExecution|Cutthroat|
Ability_Rogue_Trip|Wing Clip; Improved Wing Clip; Escape Artist|beast crafted moment mother's shadows unleashed valor watch
Ability_Rogue_UnfairAdvantage|Unfair Advantage|
Ability_Rogue_Waylay|Critical Aim|
Ability_Rogue_WrongfullyAccused|Displaced|
ABILITY_SAP|Improved Sap; Stun Forever; Uppercut|dirty kick silenced tricks
ABILITY_SEAL|Scout Form; Pacified; Perm. Illusion Slime|summon snapjaw copy frog kitten panda snowman albino always baby blue bruised corrupted cottontail cub dart deathknight dreadlord dreaming faeling fatality felguard gustjumper hawksbill helper hunter injured island lashling leatherback
ABILITY_SEARINGARROW|Twirling Novastrike II; Fire Shot; Piercing Shot|arrow lethal scarlet arrows attacks hooves impale lost searing shots thundering time
Ability_Shaman_Lavalash|Lava Lash; Molten Armaments|
Ability_Shaman_ManaTideTotem|Tidal Totem|
Ability_Shaman_Stormstrike||
Ability_Shaman_TotemRelocation|Totemic Call; Totemic Resurgence|
Ability_Shaman_TranquilMindTotem|Twisted Water Totem|
Ability_Shaman_WaterShield|Water Shield|
Ability_Shaman_WindwalkTotem|Twisted Air Totem; Summon Wind Totem|
Ability_ShaWaterElemental_Reform|Elemental Attractor; Cooled|
Ability_ShaWaterElemental_Split|Violent Swell|
Ability_ShockWave|Savage Assault; Two-Hand Strike II; Two-Hand Strike III|axe reckless hamstring blow mighty defensive finesse mastery power specialization chew improved rage reduction skin snap thick
ABILITY_SHOOTWAND|Wands; Shoot; Summon RaidMageArcaneFR|
Ability_Skyreach_Four_Wind|Shen'dorei Windwell; Wind Bridge; Galeforce Wind; Furious Assault|
Ability_Skyreach_Lens_Flare|Skysight|
Ability_Smash|Hoof of Lakota'mani; Pulverize; Massive Tremor; Aspect of Mar'li|fel festering grubbis mad monstrous outburst putrid scarlet slam smashbringer strike timbers
Ability_Socererking_arcaneacceleration|Inexorable Advance|
Ability_Socererking_arcanefortification|Arcane Fury; Summon Arcane Wraith; Shrunk|
Ability_Socererking_arcanereplication|Lunar Strike|
Ability_Spy|Crude Map; Bloody Map; Detect Traps; Rapid Gallop|
Ability_Stealth|INVIS Only ON; Shadowstalker Stealth; Sneaky|camouflage phasing sneak ashenvale eavesdrop guard harvester hidden hide low lying outrunner periodic prowl quest reset shadowmeld shoddy sneaking standing summon swarm track uber
Ability_SteelMelee|Militia Sword; Daggers; Dagger Mastery; Dagger Specialization|power
Ability_Suffocate|Siren's Song; Drowning Shallows|
Ability_TheBlackArrow|Volley; Wounding Shot II; Wounding Shot III|echoes weapon arrow black cleaned corrupt critical damned depraved dragon dread fear hit insanity madness shadow shadowstrike shank slayer strike
Ability_Throw|Boulder; Impale; Flame Spear|poison
Ability_ThunderBolt|Staff Strike II (Disabled); Firestaff; Staff Strike III (Disabled)|mace shadow spirit holy righteousness finesse mastery power smash specialization aura blow concussion crack dark dominance echo effect encage head improved indignation judgement righteous seal seals soul steal stormbolt strikes
Ability_ThunderClap|Smashing Blow; Smashing Blow III; Stunning Smash|strike thunder clap divine furious hammer improved periodic thunderstomp wrath
Ability_ThunderKing_Thunderstruck|Storm Leap|
Ability_TownWatch|Longsight; Hawk Eye; Adventure Awaits|apple scope
Ability_Tracking|Pawprint Tracing; Track Beasts; Beast Tracking; Undead Tracker|demon dragon elemental giant humanoids spirit walk
Ability_TrueShot|Bow Mastery; Crossbow Mastery; Shadow Shot|aura
Ability_UpgradeMoonGlaive|Silver Star; Iron Star; Holy Flurry; Holy Flurry III; Multi-Shot|poultry precision 800m away barrage bows crossbows dual experiment glaive guns knock mastery passive periodic shots shuriken smite's thrown toss trick wield
Ability_Vanish|Twin Empathy; INVIS Only OFF; Illusion Passive|death teleport arantir's arlokk aspect beseech black bomb burrow clean copy deception eats enshrouding escape experience fog ghost improved into lathoric memory mists near polly purge renataki return rift shroud
Ability_Vehicle_DemolisherFlameCatapult|Molten Obsidian Core; Coin Flip; Incendiary Bomb; Molten Obsidian Core Proc Effect|boulder caladbolg explosive polish shell
Ability_Vehicle_DemolisherRam|Bulky Protective Ironweave|
Ability_Vehicle_ElectroCharge|Charged; Overloaded; Lightning|blessing heaven's innovation nature's overcharged recharging unleashed wrath
Ability_Vehicle_LaunchPlayer|Off Balanced|
Ability_Vehicle_LiquidPyrite|Kerosene Kick; Ground Stomp; Burning Oil|blasting powder seaforium
Ability_Vehicle_OilJets|Goblin Degreaser; Oil Spill|
Ability_Vehicle_PowertoWheels|Ride Vehicle Hardcoded|
Ability_Vehicle_ShellShieldGenerator|Widget Fortress; Scooty's Not-Quite-Divine Shield|
Ability_Vehicle_ShellShieldGenerator_Green|Blackthorne's Ward|
Ability_Vehicle_SiegeEngineCannon|Cannon Fire; Explosive Shell; EXPERIMENT-8OOM!!!|cannonfire combat load mortar
Ability_Vehicle_SonicShockwave|Shock and Awe; Sonic Blast; Sonic Screech|
Ability_Warlock_Backdraft|Fiery Strength; Pull of the damned|
ability_warlock_baneofhavoc|Bane of Havoc|
Ability_Warlock_ChaosBolt|Chaos Bolt|
Ability_Warlock_DemonicEmpowerment|Grimoire of Synergy; Destructor's Devastation|
Ability_Warlock_DemonicPower|Demonic Grace; Abysmal Aura; Mark of the Master|calamity dread
Ability_Warlock_EmpoweredImp|Explorer Imp; Impish Delight|
Ability_Warlock_Eradication|Tortured Soul; Dance of the Wicked; Torment|
Ability_Warlock_EverlastingAffliction|Everlasting Affliction; Shadowy Chains; Mind Flay|flames nether shadow trap twisting violet
Ability_Warlock_FireandBrimstone|Brimstone Carving; Shadowflame Fury; Molten to the Core|
Ability_warlock_fireandbrimstonegreen|Activated Brimstone Carving|
Ability_Warlock_Haunt||
Ability_Warlock_ImprovedDemonicTactics|Vengeance; Insanity; Malevolence|
Ability_Warlock_ImprovedSoulLeech|Zila Amanemodas; Soul of the Demon; Torment|
Ability_Warlock_Incubus|Summon Incubus; Teach Summon Incubus; Summoned Incubus|ravus reverer
ABILITY_WARLOCK_INFERNO|Smoldering Smash; Chain Lightning; Thorns|
Ability_Warlock_MoltenCore|Obsidian Power Core; The Molten Core|
Ability_Warlock_RandomizeSuccubusIncubus|Improved Sayaad; Seduction of the Shadows; Eternal Bondage|
Ability_Warlock_ShadowFlame|Burn|
ability_warlock_shadowfurytga|Umbral Venting; Mark of Doom|
Ability_Warrior_BattleShout|Battle Shout; Improved Battle Shout; Empower Will|enrage give inspire laps
Ability_Warrior_Bladestorm|Flurry of Blades|
Ability_Warrior_BloodBath|Offering of Flesh; Open Wound; Bigger Rock to the Face|
Ability_Warrior_BloodFrenzy|Blood Frenzy; Feast of Blood; Idol of Exsanguination (Bear)|grove harder punch reckless swings
Ability_Warrior_BloodNova|Blood Magic Essence; Blood Corruption; Blood Barrier; Bloodflame|
Ability_Warrior_Bloodsurge|Blood Surge|
Ability_Warrior_BullRush|Defender's Resolve; Extra Strength; Trihorn Charge|
Ability_Warrior_Challange|Arantir's Rage; Improved Challenging Shout; Riposte|battle counterattack forecast jurgens memories retaliation signal storm swords
Ability_Warrior_Charge|Improved Charge; Charge Rage Bonus Effect; Shield Charge|primer stinger surge berserker blade dance eruption fight highest move pillow quest rampage savage slam tactical target threat wild
Ability_Warrior_Cleave|Swoop; Diving Sweep; Wide Slash|arcing blades copy flaying holy improved serrated smash spinning strong vine warlord
Ability_Warrior_CommandingShout|Rallying Cry; Deafening Screech|
Ability_Warrior_CriticalBlock|Stalwart Block; Terrestris; Libram of the Devoted|stabilized
Ability_Warrior_DecisiveStrike|Slam; Decisive Strike; Improved Slam|relentless strikes armor badwind bash corrupted crush effect flaw malown's raging revealed slammin' storms totem unbalancing
Ability_Warrior_DefensiveStance|Defensive Stance; Defensive Stance Passive; Armor|echoes gladiator
Ability_Warrior_Devastate|Victory Rush; Victorious|
Ability_Warrior_Disarm|Dropped Weapon; Grab Weapon; Improved Disarm|disarmed riptide sticky tar
Ability_Warrior_EndlessRage|Endless Rage; Mortal Combo|
Ability_Warrior_FocusedRage|Focused Rage; Incite Madness; Burning Madness|cost crimson flare gaze reduced shield slam solistrasza's tactician
Ability_Warrior_ImprovedDisciplines|Sudden Death|
Ability_Warrior_Incite|Single-Minded Fury; Furious Precision|
Ability_Warrior_InnerRage|Full Speed; Gathering Speed; Inner Rage|command quick azeroth defiance echo improved judgement mighty seal shots strikes valor
Ability_Warrior_IntensifyRage|Flagellation; Ambition; Bloodfury|elixir endless power
Ability_Warrior_OffensiveStance|GM Only OFF; Battle Stance; Offensive Stance|echoes mauls passive set stances
Ability_Warrior_PunishingBlow|Mocking Blow; MHTest01; Blade Flurry|effect mhtest02 axe guillotine peregrine thrash typhoon
Ability_Warrior_RallyingCry|Commanding Shout; Orders complete!; Retrieve the Blade|battle cry
Ability_Warrior_Rampage||
Ability_Warrior_Revenge|Improved Revenge; Avoidance; Revealed Flaw|rhythm vengeance war
Ability_Warrior_Riposte|Expose Armor; Improved Expose Armor; Recycle|pierce
Ability_Warrior_Safeguard|Broodmother's Block|
Ability_Warrior_SavageBlow|Savage Blow; Mortal Strike; Cleave Armor|copy crippling dragonbane warrior's wrath
Ability_Warrior_SecondWind|Resilient; Lingering Rage|
Ability_Warrior_ShieldBash|Shield Bash; Shield Slam; Improved Shield Bash|silenced
Ability_Warrior_ShieldBreak|Degrade; Puncture|
Ability_Warrior_ShieldCharge|Vanguard|
Ability_Warrior_ShieldGuard|Master of Defense; Shield Mastery|
Ability_Warrior_ShieldMastery|Nutty Shield; Defensive Forecast; Smoldering Aegis|gri'lek's guard
Ability_Warrior_ShieldReflection|Reflection Field; Spell Reflection; Reflect Magic|
Ability_Warrior_ShieldWall|Shield Wall; Improved Shield Wall|
Ability_Warrior_Shockwave||
Ability_Warrior_Sunder|Broken Weapon; Sunder Armor; Improved Sunder Armor; Sundering Cleave|crunch crush
Ability_Warrior_SwordandBoard|Sword and Board|
Ability_Warrior_TitansGrip|The Claw!; Wrecking Ball; Fetch!|grasp scarlet
Ability_Warrior_Trauma|Wrecking Crew; Demolishing Smash|
Ability_Warrior_UnrelentingAssault|Frenzied Assault|
Ability_Warrior_VictoryRush|Intervene|
Ability_Warrior_Vigilance||
Ability_Warrior_Warbringer||
Ability_Warrior_WarCry|Demoralizing Shout; Rage; Great Rage|battlegear call command demoralize echoing help hopeless improved incapacitating might opportunity roar sundering
Ability_Warrior_WeaponMastery|Blade of Malice; Summon Weapon|
Ability_WarStomp|Zhevra Hooves; Cloven Hoof; Large Hoof; Felstalker Hoof; Stomp; Kodo Stomp; Rushing Charge|ground azrethoc's fel heavy plainsrunning satyr shadow shadowhorn slam smite stomping summon tamed transform uncloven war
Ability_Whirlwind|Colossal Parachute; White Bone Shredder; Auto Shot; Shockwave; Wide Sweep|poultry precision anger arantir's 800m backfire bladestorm bows cast cropchop crossbows deterrence effect experiment fist guns improved primer propellerstorm rapid savagery shahram spiritstorm
Achievement_Arena_5v5_7|Summon Troops; Class Call|
Achievement_BG_KillFlagCarriers_grabFlag_CapIt|Centaur Banner Deployment Device; Deploy Centaur Banner|
Achievement_BG_killingblow_30|Drained of Blood|
Achievement_BG_killingblow_berserker|Shatterspear Offering; Blood Moon; Blood Moon Copy|
Achievement_BG_killingblow_most|Back to Work!; Back to Work Timeout|
Achievement_BG_killingblow_startingrock|Curse of Despair; Anvilmar's Curse|
Achievement_BG_KillXEnemies_GeneralsRoom|Fervor of the Temple Explorer|
Achievement_BG_most_damage_killingblow_dieleast|Dedication|
Achievement_BG_takeXflags_AB|Plant Banner of Ironforge|
Achievement_BG_tophealer_AB|Leper Toss!; Credit Granter; Refilling Drinking Gourd|
Achievement_BG_winEOS|Convalescence; Wrath of Wray; Stock Break|
Achievement_BG_winWSG|For Great Honor|
Achievement_BG_winWSG_underXminutes||
Achievement_Boss_Bazil_Akumai|Boon of Blackfathom|
Achievement_Boss_CThun|Pulsating Eye; Vibrating Eye; Baleful Eye; Glowing Eye; Dark Protection; Curse of Madness|burning oozing piercing
Achievement_Boss_EdwinVancleef|Humanoid Slaying; Alcaz Operative|
Achievement_Boss_FourHorsemen|Marching Orders; War; Conquest|death famine
Achievement_Boss_GrandWidowFaerlina|Impatient|
Achievement_Boss_Hakkar|Blessing of the Blood Loa; Blood Loa's Blessing; Power of Hakkar|
Achievement_Boss_Harbinger_Skyriss|Qiraji Prophets; Visions of the Prophet; Censer of the False Prophet|
Achievement_Boss_Hodir_01|Giant Slaying|
Achievement_Boss_KelThuzad_01|Undead Slaying; Authority of the Frozen Wastes|
ACHIEVEMENT_BOSS_KILJAEDAN|Infernal Armor; Infernalist Armor|
Achievement_Boss_kingdred|Beast Slaying|
Achievement_Boss_Loatheb|Fungal Contagion; Loatheb's Reflection|
Achievement_Boss_LordMarrowgar|Spirit Chains|
Achievement_Boss_maexxna|Abhorrent Infestation|
Achievement_Boss_Magtheridon|Pit Lord Siphoned|
Achievement_Boss_Mimiron_01|Portable Repair Bot|
Achievement_Boss_Onyxia|Dragon Slaying; Rage of the Suzerain|
Achievement_Boss_Prince_Malchezaar|Demon Slaying|
Achievement_Boss_Ragnaros|Survivor of the Firelord; Elemental Slaying; Molten Heat|
Achievement_Boss_thaddius|Overcharged|
Achievement_Boss_trollgore|Atal'alarion's Enchanted Boulder; Voodoo Frenzy; Memory of Gri'lek|oath undying
Achievement_Boss_Warlord_Kalithresh|Krellian's Head|
Achievement_Character_Bloodelf_Female|Head of Magus Rimtori|
Achievement_Character_Bloodelf_Male|Saving Fillion Flamebreeze; RP Summon|
Achievement_Character_Human_Female|Subjects|
Achievement_Character_Human_Male|Subjects|
Achievement_Character_Nightelf_Female|Everlasting Bond; Summon Troops - Huntress; Summon Troops - Dryad|druid add archer claw sentinel spirits summons talon treant vengeance
Achievement_Character_Orc_Male|Summon Imp|
Achievement_Character_Troll_Male|Zandalari Ward; Remove Zandalari Ward|
Achievement_Cooking_MasteroftheOven|Iron Oven|
Achievement_Dungeon_BlackrockCaverns|Dark Iron Brazier|
Achievement_Dungeon_ClassicRaider||
Achievement_Dungeon_CoABlackDragonflight|Drakonid Form|
Achievement_Dungeon_GloryoftheHERO|Conquering Hero|
Achievement_Dungeon_Gundrak|Keen Eyes|
Achievement_Dungeon_Icecrown_Frostmourne|Authority of the Frozen Wastes; Regicide|
Achievement_Dungeon_Naxxramas|Skull-Shaped Geode; Cracked Skull-Shaped Geode; Authority of the Frozen Wastes|
Achievement_Dungeon_Naxxramas_25man|Authority of the Frozen Wastes|
Achievement_Dungeon_Naxxramas_Normal|Authority of the Frozen Wastes|
Achievement_Dungeon_Outland_DungeonMaster|Destination: Vosh'Aranas; Destination: Cen'gar; Destination: Niskara|evasilier
Achievement_Dungeon_Skywall|Zephras Isle|
Achievement_Dungeon_TheVioletHold|Emblem of the Violet Eye|
Achievement_Dungeon_TheVioletHold_25man|Curious Dalaran Relic|
Achievement_Dungeon_TheVioletHold_Normal|Expanded Intellect|
Achievement_Dungeon_UlduarRaid_IronGolem_01|Head of the Obliterator|
Achievement_Dungeon_UnboundAbomination|Wild Form|
Achievement_FeatsOfStrength_Gladiator_02|Gladiator's Cunning|
Achievement_FeatsOfStrength_Gladiator_08|Gladiator Stance; Gladiator Stance Passive; Gladiator Stance Shield Passive|
Achievement_GarrisonFollower_LevelUp|Level Up|
Achievement_General|Learn a Second Talent Specialization; Activate Secondary Spec; Activate Primary Spec|marker raid changing talents
Achievement_General_HordeSlayer|Scrap of Horde Heraldry|
Achievement_Guild_RideLikeTheWind|Frequent Flier|
ACHIEVEMENT_GUILDPERK_BOUNTIFULBAGS|Supply Bundle; Growing Herb; Rock Garden|
Achievement_GuildPerk_EverybodysFriend|Body Swap; Mod Scale 90-110%|
ACHIEVEMENT_GUILDPERK_HAPPYHOUR|Sip of Lemonale|
ACHIEVEMENT_GUILDPERK_MOBILEBANKING|Personal Banking; Craft From Bank|
ACHIEVEMENT_GUILDPERK_MOUNTUP|Summon Random Favorite Mount|
Achievement_Halloween_Cat_01|Summon Maine Coon; Brilliance of Mr. Bigglesworth|
Achievement_Halloween_Ghost_01|Phase Shift; Unknown Phantasm|
Achievement_Halloween_Smiley_01|Tease|
Achievement_Halloween_Worms_01|Tom's Gift; Smite; Writhing Mass|
Achievement_Profession_ChefHat|Master Chef; Chef's Hat|
Achievement_PVP_A_06|Knight|
Achievement_PVP_A_10|Lieutenant Commander; Soul of Stromgarde|
Achievement_PVP_A_11|Commander|
Achievement_PVP_A_12|Marshal|
Achievement_PVP_A_13|Field Marshal|
Achievement_PVP_G_01|Carrion Swarm|
Achievement_PVP_H_06|Stone Guard|
Achievement_PVP_H_10|Champion|
Achievement_PVP_H_11|Lieutenant General|
Achievement_PVP_H_12|General|
Achievement_PVP_H_13|Warlord|
Achievement_PVP_P_01|Beatrix Ability Cycle - Step 01|
Achievement_PVP_P_02|Beatrix Ability Cycle - Step 02|
Achievement_PVP_P_03|Beatrix Ability Cycle - Step 03|
Achievement_PVP_P_04|Beatrix Ability Cycle - Step 04|
Achievement_Quests_Completed_03|Legacy of Valor|
Achievement_RaidPrimalist_WindElemental|Elemental Insight|
Achievement_rat|Conjure Swarm|
Achievement_Reputation_01|Concord of the Challenger; Armistice|
Achievement_Reputation_05|Gift of Gob|
Achievement_Reputation_ArgentChampion|Knight's Seal of the Dawn; Squire's Seal of the Dawn; Initiate's Seal of the Dawn; Aspirant's Seal of the Dawn; Resilience of the Dawn|
Achievement_Reputation_ArgentCrusader|Aspirant's Seal of the Dawn; Initiate's Seal of the Dawn; Squire's Seal of the Dawn; Knight's Seal of the Dawn; Summon Squire; Argent Dawn; Summon Ancient|
Achievement_Reputation_KirinTor|Evoker; Banished|
Achievement_Reputation_Ogre|Chogg's Head; Zac's Head; Champion of the Bloodmaster's Ring; Ogre Dominance|
Achievement_Reputation_Tuskarr|Primitive Key; Troll Form|
Achievement_WorldEvent_Lunar|Lunar Lantern; Festival Lantern|
Achievement_WorldEvent_Valentine|Perceive; Lots of Love|
Achievement_WorldEvent_XmasOgre||
Achievement_Zone_Barrens_01|Plainsrunning|
Achievement_Zone_Blackrock_01|Might of Blackrock|
Achievement_Zone_Durotar|WoW Variety Show - Back to Razor Hill!|
Achievement_Zone_ElwynnForest|House Prop; WoW Variety Show - Back to Goldshire!; Lobby|
Archaeology_5_0_CarvedBronzeMirror|I'lalai Fetish|
Archaeology_5_0_WarlordsBrandingIron|Frying Pan|
artifactability_BalanceDruid_Fullmoon|Lunar Suffusion|
artifactability_BalanceDruid_MoonandStars|Starfall; Call the Moon; Eclipse|
artifactability_BalanceDruid_NewMoon|Umbral Mark; Umbral Suffusion|
artifactability_UnholyDeathKnight_Flagellation|Unnatural Resilience|
ClassIcon_Paladin|Holy Strike; Improved Holy Strike|
ClassIcon_Rogue|Cutthroat|
Creature_SporeMushroom|Summon Dread Fungus; Summon Dread Seed; Summon Dread Lasher|curative enchanted mushroom spores
Creatureportrait_Bubble|Crawler Spittle; Embrine|
Creatureportrait_Goblin_Rocket|Brimstone Flare; Set Sentinel|
Creatureportrait_infernal_ball_02|Chaotic Attack|
DRUID_STAGSTATUE01|Token of the Wild King|
flightstone-blue|Windstone; Pilfered Windstone|
Garrison_Building_Armory|Dragonmaw Armaments; Stolen Weapon|
Garrison_WeaponUpgrade|Weaponmaster|
Hunter_PVP_SniperShot|Multi-Shot; Sniper Shot|
INV-Sword_53|Thousand Blades|
INV_10_Alchemy2_QuenchingFluid_Color1|Powerful Poultice|
INV_10_Alchemy2_QuenchingFluid_Color2|Simple Poultice|
INV_10_Alchemy2_QuenchingFluid_Color3|Superior Poultice|
INV_10_Alchemy2_QuenchingFluid_Color4|Clever Poultice|
INV_10_Alchemy_Bottle_Shape4_Violet|Bottle of Whispers|
INV_10_Alchemy_IncenseHolder_Color1|Plague Doctor's Laboratory|
INV_10_Alchemy_IncenseHolder_Color4|Throw Incense|
INV_10_Blacksmithing_CraftedBar_BloodyAlloy|Bloody Heirloom|
INV_10_DungeonJewelry_Dragon_Trinket_1ArcaneMagical_Blue|Seals of the Sin'dorei|
INV_10_DungeonJewelry_Dragon_Trinket_2ArcaneMagical_Blue|Magical Awareness|
INV_10_DungeonJewelry_Titan_Ring_1_Color4|Shadowsong Family Signet|
INV_10_ElementalCombinedFoozles_Blood|Bloodbolt|
INV_10_ElementalCombinedFoozles_Frost|Avala's Core|
INV_10_ElementalCombinedFoozles_Lightning|Crystallized Lightning|
INV_10_ElementalShardFoozles_Blood|Splatter|
INV_10_ElementalShardFoozles_Fire|Fragment of the Firelands|
INV_10_Enchanting2_MagicSwirl_Bronze|Enchanted Lute|
INV_10_Engineering_ManufacturedParts_Gear_Firey|Overdrive|
INV_10_Engineering_ManufacturedParts_Spring_Uprez|Golem Isospring|
INV_10_Fishing_Bait_Color1|"Secret" Bait|
INV_10_Fishing_DragonIslesCoins_Gold|Heads!; Lucky Doubloon|
INV_10_Herb_Seed_MagicColor1|Frosty Lashling Bud; Seed of the World Tree|
INV_10_Herb_Seed_MagicColor2|Viridian Lashling Bud|
INV_10_Herb_Seed_MagicColor3|Wilted Lashling Bud|
INV_10_Herb_Seed_MagicColor4|Flowery Lashling Bud|
INV_10_Inscription2_RepContracts_Scroll_02_Uprez|Scroll of Cryoblast; Scroll of Imbue Chillknife; Scroll of Imbue Frost; Scroll of Imbue Iceknife|greater balefrost
INV_10_Inscription2_RepContracts_Scroll_02_Uprez_Color1|Scroll of Rat Familiar; Scroll of Frog Familiar; Scroll of Cat Familiar|
INV_10_Inscription2_RepContracts_Scroll_02_Uprez_Color2|Scroll of Imbue Lesser Flame; Scroll of Imbue Baleflame; Scroll of Imbue Spark; Scroll of Imbue Greater Flame|spellbreak
INV_10_Inscription2_RepContracts_Scroll_02_Uprez_Color3|Scroll of Liminal Passage; Scroll of Minor Evocation; Scroll of Comprehension; Scroll of Khadgar's Unlocking|
INV_10_Inscription2_RepContracts_Scroll_02_Uprez_Color4|Scroll of Polymorph: Odd Melon; Scroll of Confuse Beast; Scroll of Imbue Striking; Scroll of Rebuke Elemental|accuracy manablade precision quickening
INV_10_Inscription2_RepContracts_Scroll_02_Uprez_Color5|Scroll of the Blade; Forged Delivery Receipt; Scroll of the Saber; Scroll of Wit; Forge Delivery Receipt|
INV_10_Inscription_RunedWrithebark_Color1|Wild Leather Armor Kit|
INV_10_Misc_DragonOrb_Color1|Twisting Essence Jar|
INV_10_Misc_WinterpeltFurbolg_Totem|Totem of Ursoc|
INV_10_Misc_WinterpeltFurbolg_Trinket02|Totem of Ursol; The Allfur|
INV_10_Skinning_Leather_RareHide_Color1|Rough Wolf Pelt; Savannah Lion Hide; Tanning Rack|
INV_10_Specialization_ProfessionBook_Alchemy_Color2|Olvek's Guide to Tinctures, Tonics, and Toxins|
INV_10_Specialization_ProfessionBook_Engineering_Color1|Anarchist's Workbench|
INV_10_Specialization_ProfessionBook_Herbalism_Color1|Wild Harvest; Herbalism Skill|
INV_10_Specialization_ProfessionBook_Inscription_Color1|The Lost Magic of the Runemasters|
INV_10_Specialization_ProfessionBook_Jewelcrafting_Color1|Zarla's Journal|
INV_10_Specialization_ProfessionBook_Mining_Orig|Mining for Dummies; Mining Skill; Herbalism Skill; Skinning Skill|
INV_10_Specialization_ProfessionBook_Skinning_Color1|Pelt Collecting for Beginners; Skinning Skill|
INV_10_SpecialReagentFoozles_TuskClaw_Brown|Furious Breach|
INV_10_Tailoring2_Banner_White|Placing|
INV_10_Tailoring2_Tent_Color3|Adventurer's Tent|
INV_10_Tailoring_EmbroideryThread_Color2|Spool of Moonthread; Weave Spool of Moonthread|
INV_10_WorldDropLevelingOptionalReagent_archaeology_trolltooth_Color2|Souvenir Ogre Tooth|
INV_111_Hunter_Ability_DoubleKnock|Multi-Shot|
INV_111_RedButton_Bilgewater|Pushing the Button|
INV_12_Skinning_SunlessCarapace1|Iridescent Insect Carapace|
INV_12_Tailoring_Reagent_Bag_Violet_Reagent_Bag|Pouch of Violet Dust|
INV_1H_HaremMatron_D_01|Saber Slash|
INV_2H_Auchindoun_01|Rapid Cutting|
INV_60PVP_Trinket1A|Warden's Signet of Brilliance|
INV_60PVP_Trinket1B|Warden's Signet of Ferocity|
INV_60PVP_Trinket1C|Warden's Signet of Caution|
INV_60PVP_Trinket1D|Warden's Signet of Recovery|
INV_7_0Raid_Necklace_13B|Twilight Bangle|
INV_Ability_DarkRangerHunter_BlackArrow|Ricochet|
INV_Ability_ElunesChosenDruid_BoundlessMoonlight|Lunar Rage|
INV_Ability_HeraldoftheSunPaladin_Dawnlight|Scorching Sun|
INV_Ability_HolyFire_Beam|Holy Smite|
INV_Ability_HolyFire_Missile|Sunfire|
INV_Ability_Hunter_DeathChakram|Orbiting Chakram|
INV_Ability_Mage_RadiantSpark|Arcane Geometry; Short Out|
INV_Ability_Poison_GroundState||
INV_Ability_Poison_Missile|Glade Viper Venom; Paralyzing Venom|
INV_Ability_Poison_Orb|Gloomrise Toxin Sample; Create Toxin; Ruinous Blight|
INV_Ability_SoulHarvesterWarlock_DemonicSoul|Demonic Pact|
INV_Ability_SpellslingerMage_SplintersPurple|Unstable Amethyst|
INV_Ability_TotemicShaman_SurgingTotem|Totem of Urgency|
INV_Ability_Web_Beam|Crystalline Silk|
INV_Ability_Web_Orb||
INV_Alchemy_70_Cauldron|Lavaforged Crucible|
INV_Alchemy_80_Potion02Blue|Potion of Elemental Purging; Concoction of Cleansing; Sprinkle Concoction; Sprinkle Refined Concoction|
INV_Alchemy_80_Potion02Green|Improved Concoction of Cleansing|
INV_Alchemy_80_Potion02Orange|Altered Concoction of Cleansing; Sprinkle Concoction|
INV_Alchemy_80_Potion02Yellow|Potion of Beast Slaying; Refined Concoction of Cleansing; Neutralizing Concoction|
INV_Alchemy_83_AlchemistStone01|Stone Heart of the Watcher|
INV_Alchemy_90_Cauldron|Fermenter|
INV_Alchemy_CrystalVial|Ashen Crystal Vial|
INV_Alchemy_Elixir_01|Satyrweed Tincture; Bramblesnap's Panacea|
INV_Alchemy_Elixir_06|Essence Bottle; Capture Essence; Demonic Essence Captured|
INV_Alchemy_Elixir_Empty|Invisibility Potion|
INV_Alchemy_EndlessFlask_01|Vial of Crystal Water|
INV_Alchemy_EndlessFlask_03||
INV_Alchemy_EndlessFlask_04|Elemental Salve; Mixture; Cleanse Corruption; Flask of Ancient Knowledge|
INV_Alchemy_EndlessFlask_05|Odd Dalaran Relic; Flask of the Old Gods|
INV_Alchemy_EndlessFlask_06|Flask of Madness|
INV_Alchemy_Potion_02|Atal'ai Mojo of War|
INV_Alchemy_Potion_03|Atal'ai Mojo of Life; Revitalizing Waters|
INV_Alchemy_Potion_05|Major Healing Potion; Atal'ai Mojo of Forbidden Magic; Revitalize|
INV_Alchemy_Potion_06|Abandoned Experiment|
INV_Ammo_Arrow_01|Broken Arrow; Stone Arrowhead; Steel Arrowhead; Shield Spike; Tower Capture; Tower Buff|arrows rain
INV_Ammo_Arrow_02|Rough Arrow; Depricated Sharp Arrow; Depricated Whipwood Arrow; Razor Arrow; Bow Specialization; Crossbow Specialization; Summon Peddlefeet|shafted explosive feathered headed silver smitten thorium truesilver
INV_Ammo_Arrow_06|Swiftfeather Arrow|
INV_Ammo_Bullet_01|Explosive Rocket; Hi-Impact Mithril Slugs; Mithril Gyro-Shot; Accurate Slugs; Cannon|cannonball scarlet
INV_Ammo_Bullet_02|Light Shot; Heavy Shot; Solid Shot; Exploding Shot; Cannon Ball; Throw Rock; Heavy Leather Ball|crafted flash fun gun happy machine pebble pellet rumbleshot's smooth
INV_Ammo_Bullet_03|Party Grenade; Seaforium Booster; Modified Seaforium Booster; Thorium Shells; Shoot Rocket; Shoot Missile|
INV_Ammo_Bullet_06|Swiftstrike Shot|
INV_Ammo_FireTar|Burning Pitch; Fire Tar; Giant Clam Scorcho; Grime-Encrusted Object; Lesser Firestone Attack; Greater Firestone Attack; Major Firestone Attack|core ember embers emberseer improved leather slag sticky super
INV_Ammo_Snowball|Hardpacked Snowball; Snowball Resistant; Snowman; Snowmaster 9000|arrow azure bolt freezing reindeer scooping snow snowlder super toss
INV_Archaeology_70_Highborne_InertLeystoneCharm|Al'Aketh Windstone Charm|
INV_Archaeology_Ogres_MortarPestle|Craft Incense; Give Potion|
INV_Archaeology_Orcclans_Metalworkershammer|Scrap Item|
INV_Armor_MurlocOnesie_C_01_Chest|Green Snugglefin Murloc Romper|
INV_Armor_Pirate_D_01_Boot|Keelhauler's Curse|
INV_Armor_Shield_Naxxramas_D_02|Survivor of the Damned; Splintered Shield|
INV_Artifact_PoweroftheDarkSide|Umbral Collapse; Power Overwhelming|
INV_Axe_01|Lumberjack Axe; Thistlewood Axe; Francisca; Battleworn Axe; One-Handed Axes|warrior green agamand defender epic family haggard's heft hornbeam thun'grim's woodworker's
INV_Axe_02|High Warlord's Cleaver; Premier High Warlord's Cleaver; Melee Specialization; Savage|
INV_Axe_03|Bearded Axe; Blue Glittering Axe; Melee Specialist; Quick Strike; Axe Specialization|
INV_Axe_04|Sharp Axe; Tabar; Elunite Axe; Two-Handed Axes; Axe Toss; Forsaken Skill: Axes|call matron's rock sentinel
INV_Axe_05|Dawn's Edge; Master Axesmith|
INV_Axe_06|Crescent of Forlorn Spirits; Skullsplitter; Edge of Winter; Weaponmaster; Axe Flurry; One-Handed Axes|
INV_Axe_08|Throw Axe|
INV_Axe_09|Worn Battleaxe; Arcanite Reaper; Two-Handed Weapon Specialization|
INV_Axe_10|Large Axe; Beastslayer; Grand Marshal's Sunderer; Premier Grand Marshal's Sunderer; Two-Handed Axes and Maces; Treant Slayer|
INV_Axe_11|Worn Axe; Hatchet; Skull Hatchet; Broad Axe; Hedgecutter|bloodhoof chopper hand hefty logsplitter striking thelsamar war wood
INV_Axe_12|Grunt Axe; Bleeding Crescent; Whirlwind Axe; Force of the Hippogryph; Armor Shatter; Two-Handed Axes|annihilator dark destroyer drake ebon handaxe iron nightfall ornate thorium
INV_Axe_14|Blurred Axe; Heavy Mithril Axe; Curly's Chopper|
INV_Axe_15|Scythe of the Unseen Path|
INV_Axe_16|Warsong Saw Blades|
INV_Axe_17|Frostmane Hand Axe; Bronze Axe; Shadow Crescent Axe; Barreling Reaper; Wide Swipe; Wide Swipe Passive; Forsaken Skill: 2H Axes|claim encroacher's great heirloom merciless midnight scarlet umbral waveslicer
INV_Axe_18|Shiny War Axe; Will of the Mountain Giant|
INV_Axe_19|Trogg Hand Axe; Small Tomahawk; Crude Throwing Axe; Abandoned Training Weapon|
INV_axe_1h_6miningpick|Vindael's Spectral Pickaxe; Excavation Tools; Mining|
INV_Axe_1h_DraenorCrafted_D_02_C_Alliance|Pendulum of Doom|
INV_Axe_1h_DraenorCrafted_D_02_C_horde|Pendulum of Doom|
INV_Axe_1H_MiningPick_A_01|Copper Lode; Tin Lode; Silver Lode|thorium iron dark gold heavy mithril rich truesilver
INV_Axe_1H_RaidBarrowc60_D_01|Riftbite; Sift Soil|
INV_Axe_1H_Spirit_D_01|Arsenal: Spirit-Touched Collection|
INV_Axe_1H_Spring_C_01|Yngwe's Axe|
INV_Axe_20|Stone War Axe|
INV_Axe_21|Double Axe; Vile Fin Battle Axe; Guerrilla Cleaver; Callous Axe; Corpse Chopper|high warlord's battleaxe bronze premier raider's
INV_Axe_22|Fish Gutter; Frostbite|
INV_Axe_23|Meat Cleaver; Copper Axe; Deadman Cleaver; Keen Axe|gutterblade marauder skullchipper
INV_Axe_24|Bleakwood Hew; Grand Marshal's Handaxe; Dark Edge of Insanity; Premier Grand Marshal's Handaxe|
INV_AXE_26|Blessed Qiraji War Axe|
INV_Axe_2H_RaidHyjalc60_D_01|Forest Defender's Axe; Rotcleaver|
INV_Axe_2H_UndeadGuitar_C_01|Undeath Engine|
INV_Axe_66|Wardcleaver|
INV_Axe_70|Crystalline Axe|
INV_BabyFireflyPet_Blue|Serenity|
INV_Banner_01|Garrett Family Treasure; Big Voodoo Mask; Primal Hakkari Tabard; Battle Standard Spawn|
INV_Banner_02|Symbol of Lost Honor; Stormpike Banner; Lordaeron Tower; Battle Standard|
INV_Banner_03|Dragonmaw War Banner; Kadrak's Flag; Piece of Krom'zar's Banner; Scourge Banner; Goblin Racer Cheer; Gnome Racer Cheer; Battle Standard|faction aura battlefield command dropped frostwolf inspiration karang's recently
INV_BannerPVP_01|Horde Battle Standard; Frostwolf Battle Standard; Horde Commendation Signet; Horde Warbanner; Echoes of Lordaeron; Warsong Flag; Horde Flag Drop|banner blademaster's diplomat diplomatic give immunity might reputation ring
INV_BannerPVP_02|Alliance Battle Standard; Stormpike Battle Standard; Alliance Commendation Signet; Echoes of Lordaeron; Silverwing Flag; Alliance Flag Drop|despawn 2388 diplomatic honor horde immunity might points reputation
INV_BannerPVP_03|Darkspear Islands Flag; BG Honor Gain Increase; Rank Points|capturing
INV_Battery_01|An'Alleum Power Stone; Goblin Transponder; Techbot's Memory Core; Kodo Kombobulator|
INV_Battery_02|Dentrium Power Stone; Gold Power Core; Unstable Package; Mindtap|
INV_BearMountBlizzard|Reins of the Spectral Bear|
INV_Belt_01|Gem-studded Leather Belt; Binding Girdle; Imperial Plate Belt; Zandalar Haruspex's Belt|
INV_Belt_02|Copper Chain Belt; Crochet Belt; Twill Belt; Raptor Hide Belt|sash cord beaded disciple's grassland man's murloc scale shoelace simple tharg's warsong wise
INV_Belt_03|Chainmail Belt; Battered Leather Belt; Augmented Chain Belt; Brigandine Belt|girdle rogue darkmantle green ancestral barbaric battle blackened brocade cinch cinched clasp clasped cloth copper cord dark epic flax frostfire guardian heavy invoker's metal patchwork plagueheart runed scorpid serpent soft
INV_Belt_04|Belt of the People's Militia; Dirty Leather Belt; Scalemail Belt; Polished Scale Belt|cloth girdle animal beastmaster's burnt crimson dirtwood dreamer's durability fine frayed frostwolf handstitched interlaced journeyman's old ratty silk skin spellbinder squealer's stormpike tribal
INV_Belt_05|Veteran Girdle; Bristleback Belt; Nomadic Belt; Linen Belt; Summon Panda|caretaker's chef's collar cord leather screecher
INV_Belt_06|Worn Mail Belt; Laced Mail Belt; Linked Chain Belt; Reinforced Chain Belt|premier legionnaire's girdle dragonhide waistband leather cloth general's kodohide light shadowhide wyrmhide blades brightscale calico canvas cord crusader cured double dryweed dusky flimsy gnomish harm hillman's infused knitted latched loose
INV_Belt_07|Bloodfeather Belt; Primal Hakkari Sash; Vindicator's Belt|
INV_Belt_08|Embroidered Belt; Brantwood Sash; Zandalar Confessor's Bindings; 90 Epic Frost Belt|green sorcerer's faith waist
INV_Belt_09|Royal Frostmane Girdle; Laminated Scale Belt; Barbaric Belt; Deviate Scale Belt; Summon Poley|waistband warrior green legionnaire's mortarplate plate premier timbermaw bear cinch collar deftkin den epic excavator's general's jackseed might polar utility watcher wisdom
INV_Belt_10|Meditative Sash; Shackled Girdle; Azure Sash; Breakwater Girdle|virtuous cinch stitched turquoise waist waistband windsong wool
INV_Belt_11|Kolkar Hunter's Belt; Teacher's Sash; Radiant Belt; Praetorian Girdle|soulforge dawn ogre's redeemer's regenerating thick vek'nilash waist waistcord
INV_Belt_12|Skull Ring; Scorpashi Sash; Keeper's Cord; Pridelord Girdle; Hyjal Speed; Mount Speed|deathmist hakkari heads primal shriveled waist
INV_Belt_13|Voodoo Charm; Shaman Voodoo Charm; War Torn Girdle; Legionnaire's Silk Belt|premier sash satin cinch general's dreadweave felweave heads magus chain fiery molten shrunken silken tiny
INV_Belt_14|Legionnaire's Mail Cinch; Legionnaire's Chain Girdle; General's Chain Girdle; General's Mail Waistband|premier captain's knight defiler's flatmail highlander's lamellar linked linkmail plate ringmail scalemail heads preserved runed stygian
INV_Belt_15|Mesh Belt; Windborne Belt; Platemail Belt; Runecloth Belt|feralheart cord elunite waist
INV_Belt_16|Reinforced Leather Belt; Ceremonial Leather Belt; Light Plate Belt; Ghostweave Belt|five girdle heavy obsidian thunders cord daewyn's mail seared shifter's timbermaw waist windseeker's
INV_Belt_17|Shepherd's Girdle; Belt of Corruption; Green Leather Belt; Vinehedge Cinch|defiler's highlander's cloth lizardhide bramblewood cadet grappler's ketharas' linked
INV_Belt_18|Tarnished Silver Necklace; Thorium Shackles; Frostwolf Mail Belt; Stormpike Mail Girdle; Judge's Gavel; Chains of Kel'Thuzad; Meathook|break chain death grip hogger lasso lich
INV_Belt_19|Zandalar Augur's Belt; Zandalar Predator's Belt|
INV_Belt_20|Highlander's Chain Girdle; Highlander's Mail Girdle; Defiler's Chain Girdle; Murkborn Girdle|
INV_Belt_21|Hunting Belt; Jadefire Belt; Bracesteel Belt|
INV_Belt_22|Smooth Leather Belt; Infantry Belt; Azure Silk Belt; Girdle of Thero-shan|sash premier captain's knight dreadweave cord marshal's mooncloth satin voidcloth charger's cryptstalker dreamwalker earthshatter gold link miner's redemption silken waistcord warleader's worn
INV_Belt_23|Patched Leather Belt; Tanned Leather Belt; Foreman Belt; Thick Leather Belt|premier captain's knight girdle waistguard beasthide cinch dragonhide dreamhide lunarhide marshal's hunter primal relic runic
INV_Belt_24|Ragged Leather Belt; Worn Leather Belt; Rawhide Belt; Tough Leather Belt|sash cloth corehound cuirboulli earthen headband lilac native nightscape silk tattered woven
INV_Belt_25|Heavy Weave Belt; Spider Belt; Brackwater Girdle; Pioneer Belt; Summon Mr. Wiggles|collar headdress nomad piglet's ranger's sash wild
INV_Belt_26|Warped Leather Belt; Rough Leather Belt; Cracked Leather Belt; Cross-stitched Belt|girdle agony aquarius assassin's ending frostwolf hardened insight never nightwind russet shadowy stormpike stronghorn waistguard
INV_Belt_27|Girdle of Reprisal; Knight-Captain's Plate Girdle; Knight-Captain's Lamellar Cinch; Marshal's Lamellar Belt|premier chevalier legionnaire's luminous scaled waistguard bonescythe dreadnaught emboldened seal
INV_Belt_28|Knight-Captain's Chain Girdle; Marshal's Chain Girdle; Beastmaster's Belt; Beastmaster's Waist|chainmail premier
INV_Belt_29|Wizard's Belt; Lord of Shadowfang Keep|
INV_Belt_30|Searing Collar; Example Collar; Thorium Belt|
INV_Belt_31|Ring of Iron Will; Belt of the Archmage; Grasp of the Old God; Royal Qiraji Belt|virtuous bracers wrists
INV_Belt_32|Band of Elven Grace; Lava Belt; Zandalar Vindicator's Belt; Zandalar Freethinker's Belt|emperor fallen grasp
INV_Belt_33|Clergy Ring; Silver Piffeny Band; Reedknot Ring; Nightscale Girdle|bracelet gearforge shiny stormseeker's valiant's waistguard
INV_Belt_34|Heavy Notched Belt; Ringtail Girdle; Belt of the Fallen Emperor; Belt of Heroism|waist
INV_Belt_35|Ogremind Ring; Frostwolf Plate Belt; Stormpike Plate Girdle|
INV_Belt_37B|Belt of Shadows; Penitent's Cinch|
INV_Belt_39|Scarlet Uniform Belt|
INV_Belt_43|Prophet's Waistcord|
INV_Belt_Armor_Skybornec60_D_01|Hunter's Cord; Wolfhide Belt|
INV_Belt_Cloth_Skybornec60_B_01|Smooth Waistband|
INV_Belt_Leather_Skybornec60_B_02|Thendal Ranger's Belt|
INV_Belt_Mail_Skybornec60_B_01|Skychain Belt; Cilice of Regret|
INV_Belt_Plate_RaidPaladinHyjalc60_D_01|Living Granite|
INV_Bijou_Blue|Blue Hakkari Bijou|
INV_Bijou_Bronze|Bronze Hakkari Bijou|
INV_Bijou_Gold|Gold Hakkari Bijou|
INV_Bijou_Green|Green Hakkari Bijou|
INV_Bijou_Orange|Orange Hakkari Bijou|
INV_Bijou_Purple|Purple Hakkari Bijou|
INV_Bijou_Red|Red Hakkari Bijou|
INV_Bijou_Silver|Silver Hakkari Bijou|
INV_Bijou_Yellow|Yellow Hakkari Bijou|
INV_BLACKSMITH_ANVIL|Igthar's Mighty Anvil; Create Anvil; Place Anvil|
INV_Blacksmith_LeystoneHoofplates_Orange|Hoof-Shaped Foot Pedal|
INV_Blacksmithing_70_DemonsteelBar|Legionite Bar; Transmute: Legionite|
INV_BlacksmithingAlloys_Red|Molten Foundry|
INV_Boot_Cloth_Skybornec60_B_01|Fur-Lined Shoes; Farmer's Field Boots; Empyrean Shoes|
INV_Boot_Leather_Skybornec60_B_01|Wind-Worn Boots|
INV_Boot_Leather_Skybornec60_B_02|Thendal Ranger's Shoes; Empyrean Treads|
INV_Boot_Mail_Skybornec60_B_01|Cult Hunter's Boots; Hiking Boots|
INV_Boots_01|Squire's Boots; Acolyte's Shoes; Scalemail Boots; Chainmail Boots; Ornate Mithril Boots|chain mail scale bronze gnomish greaves light militia polished abandoned augmented boot brigandine cliff crustacean cryptwalker darkspear decomposed device double dredge flimsy floatation gold golden green inventor iron ironheel laced
INV_Boots_02|Hellion Boots; Boots of the Maharishi; Encarmine Boots; Gnomish Rocket Boots; Charged; Flame Walker|frost dreadweave green epic greaves knight lieutenant's premier running shoes sorcerer's torn war worn
INV_Boots_03|Cured Leather Boots; Weather-worn Boots; Thick Leather Boots; Strapped Boots|buckled draftsman farmer's rainwalker rambling sandcomber silk slippers spider stable trailblazer tundra
INV_Boots_04|Neophyte's Boots; Brawler's Boots; Handstitched Leather Boots; Flax Boots|bloody boot hive tunneler's wormhide
INV_Boots_05|Footpad's Shoes; Thug Boots; Tattered Cloth Boots; Thick Cloth Shoes; Mooncloth Boots; Tailoring Pattern - Mooncloth Boots; Water Walking|premier walkers blood guard's leather knight lieutenant's satin silk chain centurion's dreadweave general's black deathmist felweave footwraps gray greaves magus sandals silken virtuous agile ancestral archaeologist's battle bloodsail bog booties
INV_Boots_06|Recruit's Boots; Rugged Trapper's Boots; Dirty Leather Boots; Ragged Leather Boots|thendal apprentice's baby booties cracked dark durtfeet fine forgotten grove iron novice's rawhide scoundrel's stompers survivalist's trompers warrior's worn
INV_Boots_07|Cuirboulli Boots; Mariner Boots; Crochet Boots; Excelsior Boots|premier knight walkers footwraps champion's greaves lieutenant's mail sandals blood dreadweave guard's marshal's mooncloth satin voidcloth beasthide chain chainmail charger's chimeric corehound darkstalker dragonhide dreamhide dusky flatmail handcrafted leather linked
INV_Boots_08|Studded Boots; Reinforced Leather Boots; Tribal Boots; Red Leather C03 Boots|premier dragonhide treads knight centurion's champion's rogue black blood d02 footguards general's green guard's kodohide marshal's wyrmhide beasthide darkmantle deathdealer's dirt dreamhide drudge dunestalker's epic feralheart freedom gray hide lieutenant's
INV_BOOTS_09|Apprentice's Boots; Soft Fur-lined Shoes; Rough Leather Boots; Frayed Shoes|linen sandals woolen anglin' beaded burnt canvas cloth disciple's extreme interlaced journeyman's kodo nat native padded pagle's patchwork red rustler simple soled spellbinder thin tough twill veteran viny woven wrappings
INV_Boots_Chain_02|Highlander's Chain Greaves; Highlander's Mail Greaves; Defiler's Chain Greaves|
INV_Boots_Chain_04|Skirmisher's Mail Boots|
INV_Boots_Chain_05|Redemption Boots; Cryptstalker Boots; Earthshatter Boots; Dreamwalker Boots|
INV_Boots_Chain_07|Stormcaller's Footguards; Avenger's Greaves|
INV_Boots_Chain_08|Dark Iron Boots; Striker's Footguards; Wormscale Stompers|
INV_Boots_Chain_10|Heavy Timbermaw Boots|
INV_Boots_Christmas01|Winter Boots|
INV_Boots_Cloth_02|Bloodvine Boots; Doomcaller's Footwraps; Deadly Swiftness; Foreststalker|
INV_Boots_Cloth_03|Marshal's Silk Footwraps; Argent Boots; Enigma Boots; Premier Knight-Champion's Silk Footwraps|
INV_Boots_Cloth_04|Highlander's Lizardhide Boots; Defiler's Lizardhide Boots; Bramblewood Boots; Rootbinder's Will|
INV_Boots_Cloth_05|Highlander's Leather Boots; Defiler's Leather Boots; Boots of Epiphany|
INV_Boots_Cloth_07|Highlander's Cloth Boots; Defiler's Cloth Boots; Footwraps of the Oracle; Genesis Boots|recomposed
INV_Boots_Cloth_08|Dawn Treaders|
INV_Boots_Cloth_12|Stillwater Striders|
INV_Boots_Cloth_15|Leap|
INV_Boots_Cloth_17|Krol'dok Speed|
INV_Boots_Cloth_19|Rime-encrusted Boots|
INV_Boots_Fabric_01|Knitted Sandals; Cross-stitched Sandals; Junglewalker Sandals; Nomad Sandals|faith frostfire gamemaster's plagueheart slippers tattered
INV_Boots_Mail_12|Premier Emboldened Feet Seal|
INV_Boots_Plate_01|Infantry Boots; Barbaric Iron Boots; Heavy Mithril Boots; Rushridge Boots|greaves cadet eschewal imperial jungle mail runic sabatons savage shieldplate steelsmith
INV_Boots_Plate_02|Crystal Encrusted Greaves; Crystal Lined Greaves; Depleted Thorium Sabatons|
INV_Boots_Plate_03|Radiant Boots; Knight-Lieutenant's Lamellar Sabatons; Boots of Heroism; Soulforge Boots; Increased Stamina|premier blessed chevalier luminous scaled
INV_Boots_Plate_04|General's Plate Boots; Highlander's Plate Greaves; Highlander's Lamellar Greaves; 90 Epic Warrior Sabatons|defiler's green centurion's mortarplate premier
INV_Boots_Plate_05|Conqueror's Greaves; Right Foot of the Obliterator; Left Foot of the Obliterator; Fallen Grove Walker|
INV_Boots_Plate_06|General's Chain Sabatons; General's Mail Boots; Dreadnaught Sabatons; Bonescythe Sabatons|premier centurion's champion's knight flatmail linked linkmail ringmail scalemail
INV_Boots_Plate_07|Shinkicker Boots; Gnomish Water Sinking Device; Boots of Zua'tec; Marshal's Chain Boots; Froststrider; Snowrunners|beastmaster's chainmail champion's knight lost premier sabatons veteran's
INV_Boots_Plate_08|Warrior's Boots; Light Plate Boots; Platemail Boots; Cragplate Greaves|mourning plaguecrusher thorium
INV_Boots_Plate_09|PVP Plate Boots Alliance; Knight-Lieutenant's Plate Boots; Marshal's Lamellar Boots; Blood Guard's Plate Boots|premier champion's centurion's greaves black chevalier dragonscale luminous mortarplate scaled
INV_Boots_Wolf|Tanned Leather Boots; Patched Leather Boots; Battered Leather Boots; Hunting Boots; Snowrunners|enormous five ogre thunders
INV_Bow_1H_Skybornec60_B_01|Bow of Hours|
INV_Bow_1H_WarfrontsNightElf_D_01||
INV_Box_01|Sturdy Lunchbox; Smotts' Chest; Small Chest; Sturdy Locked Chest; Gnomish Garbage; Destroy|set belt boots chestpiece gloves helm legs shoulders crate kit astral corrupted dawn divine equipment eruption's feline guardian's immoveable impact's mender's merciful pursuer's radiant relief's thrill's trunk twilight unstoppable will
INV_Box_02|Mok'Morokk's Strongbox; Filled Containment Coffer; Thaumaturgy Vessel Lockbox; Box of Spells|sealed blood container purity reliquary black bound case chocolates crate crimson dragonflight festival fireworks gear gift hoard hunting intercepted lunar mithril mysterious pack shipment trunk vaelan's venom
INV_Box_03|Oslow's Toolbox; Small Locked Chest; Dolanaar Delivery; Iron Lotterybox|supplies waylaid heavy mithril silk bars bracers elixirs emerald gloves greater junkbox leather potions purple shirts turtle white agility axes bandages bandit barbaric belts big bisque blunderbuss bombs boots cloaks
INV_Box_04|Lucius's Lockbox; Mithril Lotterybox; Heavy Mithril Lotterybox; Box of Goodies|supplies waylaid thorium bars chest leather belts bracers mageweave potions rugged truesilver armor bandages black bombs chowder clam coifs crate darkmoon deputy dreamfoil enchanted explosive felix's gauntlets gniodine grenades headbands
INV_Box_Birdcage_01|Smolderweb Carrier; Compact Critter Carrier; Summon Smolderweb|
INV_Box_PetCarrier_01|Cat Carrier (Bombay); Cat Carrier (Cornish Rex); Cat Carrier (Orange Tabby); Cat Carrier (Silver Tabby); Summon Bombay; Summon Siamese; Summon White Kitten|pup worg cage black caged collect common corrupted critter empty prairie rat specimen trap winna's wolf
INV_Bracer_01|Tough Leather Bracers; Thick Leather Bracers; Reloading Assist Armbands|
INV_Bracer_02|Rawhide Bracers; Rough Leather Bracers; Battered Leather Bracers; Studded Bracers|wristguards captain's knight premier armsplints beasthide dragonhide five marshal's thunders binding bindings cryptstalker defiler dreamhide dreamwalker earthshatter feral grimtoll hive interlaced lunarhide redemption rock tranquil tribal wrists
INV_Bracer_03|Worn Mail Bracers; Laced Mail Bracers; Linked Chain Bracers; Reinforced Chain Bracers|premier armguards dragonhide armsplints legionnaire's copper general's kodohide leather light scale wristguards wyrmhide beastial bindings brigandine brocade clamshell cloth demonhide double dreamhide elven first flimsy fortified ironwrought journeyman's knitted laminated
INV_Bracer_04|Gnoll Kindred Bracers; Wolfmane Wristguards; Dirty Leather Bracers; Cured Leather Bracers|d02 black c03 cuirboulli dirt gray heavy light owl red strapped subterfuge wolf
INV_Bracer_05|Worn Leather Bracers; Rusted Chain Bracers; Light Chain Bracers; Rough Bronze Bracers|bindings crochet cuffs flight glutton hakkari hide lupine mesh murloc primal scale shackle spitfire swift veteran vuldren wolfskin
INV_Bracer_06|Heavy Weave Bracers; Spellbinder Bracers; Green Iron Bracers; Tempered Bracers|armguards berserker chain chainmail chelonian cuffs major's premier scale sergeant turtle whelp
INV_Bracer_07|Brass-studded Bracers; Warped Leather Bracers; Chainmail Bracers; Scalemail Bracers|premier cuffs legionnaire's elemental satin general's rogue silk wraps zandalar armguards chain darkmantle dreadweave felweave first green magus major's sergeant sergeant's wristguards wrists armsplints augmented banded batskin battle bear bindings
INV_Bracer_08|Ice-covered Bracers; Patched Leather Bracers; Tanned Leather Bracers; Burnt Hide Bracers|bands ceremonial aboriginal ancestral ankleguards barbaric centaur cloth feathered handstitched haruspex's hunting lined native silver skin torn war zandalar zombie
INV_Bracer_09|Water Elemental Bracers; Darkspear Armsplints; Blacklash's Bindings; Ambassador Infernus' Bracer; Summon Cinder Elemental|cuffs premier captain's knight dreadweave silk marshal's feralheart mooncloth satin scorpid voidcloth arathi armbands armguards battered binding bladebane chains charger's corrupt durability flarecore heavy hematus intact lotwil's manifestation's rider seadog's
INV_Bracer_10|Elastic Wristguards; Ragged Leather Bracers; Gallan Cuffs; Burnt Leather Bracers|bands binding broken darkspear dull elemental flax frayed golden guardian knife owlbeard polishing rag ridgeback scale simple smooth tabitha's twill woven
INV_Bracer_11|Bracers of the People's Militia; Quilted Bracers; Padded Bracers; Thick Cloth Bracers|armguards bangles fallen harpy leather runic son timberland
INV_Bracer_12|Cracked Leather Bracers; Ivy-weave Bracers; Green Leather Bracers; Green Linen Bracers; Sporebloom|cuffs bands stromgarde wristguards beaded cadet disciple's firwillow forest hope nomad nomadic pioneer primal rockfury sandrunner sandstalker stalker's stemleaf wild wristbands
INV_Bracer_13|Calico Bracers; Canvas Bracers; Cross-stitched Bracers; Embroidered Bracers|bindings deathmist binding bloodband bracelets breezecloud burrower cord cuffs dryad's earth eldritch execution faith frostfire plagueheart qiraji redemption royal shackles silkstream thorium wrist wrists
INV_Bracer_14|Infantry Bracers; Auric Bracers; Platemail Bracers; Ornate Bracers|armguards zandalar soulforge elemental first freethinker's fury hakkari madcap's mate's primal stanchion vindicator's wristguards wrists
INV_Bracer_15|Barbaric Bracers; Zandalar Augur's Bracers; Blackrock Bracer; Dreadnaught Bracers|bonescythe
INV_Bracer_16|Legionnaire's Chain Bracers; First Sergeant's Mail Wristguards; General's Chain Wristguards; Freebooter's Armband|premier captain's knight flatmail linked linkmail ringmail scalemail projectile redirectors
INV_Bracer_17|Runesteel Vambraces; Seaspray Bracers; Knight-Captain's Chain Armguards; Marshal's Chain Bracers|beastmaster's bindings chainmail premier wrists
INV_Bracer_18|Arcane Runed Bracers; Shining Armplates; Knight-Captain's Plate Wristguards; Knight-Captain's Lamellar Armsplints|premier armguards qiraji jewel chevalier heroism legionnaire's luminous marshal's scaled armsplint blessed circlet diadem drape encased engraved eternal glyphed hakkari major's predator's primal reckoning regal sergeant vek'lor's vek'nilash's wrists zandalar
INV_Bracer_19|Imperial Plate Bracers; Legionnaire's Plate Bracers; General's Plate Armguards; First Sergeant's Plate Bracers|bracelets warrior green mortarplate premier bangle blessed brilliantly castigation epic polished wristguards
INV_Bracer_24|Premier Emboldened Wrist Seal|
INV_Bracer_25A|Phoenix Bindings|
INV_Bracer_Cloth_Skybornec60_B_01|Skysilk Wristguards; Windsong Bangles; Elegant Cuffs|
INV_Bracer_Mail_Skybornec60_B_01|Scuffed Cuffs|
INV_BRD_Banner|Incomplete Banner of Provocation|
INV_Camelot_Camping_CampBenefits|Camp Benefits|
INV_Camelot_Camping_CampfireNearby|Campfire Nearby|
INV_Camelot_Camping_WelcomingCampfire|Journeyman Campfire Kit; Expert Campfire Kit; Basic Campfire Kit|
INV_Cape_Leather_Skybornec60_B_01|Hunter's Simple Cloak; Adventurer's Cloak|
INV_Cask_01|Cask of Merlot; Barrel of Barleybrew Scalder; Cask of Evershine; Barrel of Shimmer Stout; Place Toxic Fogger; The Drunken Dwarf; Gadgetzan|area dun garok jorell's lab lost lure mudskunk plagueland shipment stoley's supplies termites weegli's
INV_Cask_02|Keg of Thunderbrew; Jug of Badlands Bourbon; Barrel of Thunder Ale; Keg of Shindigger Stout|powder collection eastsea empty equipment firewater fuel goblin molasses port powderfuse rocket suspicious tainted
INV_Cask_03|Empty Barrel; Mok'Morokk's Snuff; Dran's Ripple Delivery; Encased Corrupt Ooze; Keg Trap; Auxiliary Anti-Tamper Mechanism; Inanimate|fish arrow crate crude drum fling oil shoot summon supply
INV_Cask_04|Chen's Empty Keg; Fool's Stout|
INV_CatSkyBorne_c60_Blue|Blessed by the Great Windborne Cat Spirit|
INV_CatSkyborneMount_c60_Blue|Cerulean Prideclaw|
INV_CaveFish_Blue|Rare Fishing|
INV_Chest_Armor_Skybornec60_A_01|Thendal Apprentice's Shirt; Thendal Novice's Shirt; Thendal Survivalist's Shirt; Thendal Warrior's Shirt|blouse
INV_Chest_Armor_Skybornec60_A_02|Elder's Tunic; Airy Magister's Shirt; Airy Peacekeeper's Shirt; Airy Skyseer's Shirt|windseeker's
INV_Chest_Chain|Chainmail Armor; Deputy Chain Coat; Worn Mail Vest; Laced Mail Vest|copper light barkmail brigade chestpiece double flimsy frostmane green hauberk iron ironforge ironheart jagged linked loose mountaineer orcish reinforced rough rugged rusted siege tarnished war watcher's wildwood
INV_Chest_Chain_03|Field Marshal's Chain Breastplate; Beastmaster's Tunic; Premier Field Marshal's Chainmail Breastplate|
INV_Chest_Chain_04|Violet Scale Armor; Blue Dragonscale Breastplate; Legionnaire's Chain Breastplate; Striker's Hauberk|captain's knight premier
INV_Chest_Chain_05|Laminated Scale Armor; Mail|
INV_Chest_Chain_06|Golden Scale Cuirass; Green Dragonscale Breastplate; Red Dragonscale Breastplate; Knight-Captain's Chain Hauberk|chainmail premier
INV_Chest_Chain_07|Kolkar Marauder Chain; Fire Hardened Hauberk; Brutal Hauberk; Dragonscale Breastplate|invulnerable mail prismscale
INV_Chest_Chain_08|Rough Bronze Cuirass|
INV_Chest_Chain_09|Scalemail Vest; Polished Scale Vest; Silvered Bronze Breastplate; Green Whelp Armor|
INV_Chest_Chain_10|Frostsaber Tunic|
INV_Chest_Chain_11|Warlord's Chain Chestpiece; Warlord's Mail Armor; Vest of The Five Thunders; Icebane Breastplate|premier field marshal's flatmail linked linkmail ringmail scalemail
INV_Chest_Chain_12|Murloc Scale Breastplate; Thick Murloc Armor; Explorer's Vest; Turtle Scale Breastplate|aegis hakkari mail primal wildthorn
INV_Chest_Chain_13|Overlinked Chain Armor; Seared Mail Vest; Stormcaller's Hauberk|
INV_Chest_Chain_14|Barbaric Iron Breastplate; Gordok Ogre Suit; Bloodsoul Breastplate|
INV_Chest_Chain_15|Heavy Scorpid Vest; Redemption Tunic; Cryptstalker Tunic; Earthshatter Tunic|dreamwalker
INV_Chest_Chain_16|Blackwater Tunic; Dawnrider's Chestpiece; Warforged Chestplate; Dark Iron Mail|premier hauberk warlord's breastplate dragonhide legionnaire's band chosen den flatmail kodohide leather linked linkmail ringmail scalemail shadowhide vest watcher willow wyrmhide
INV_Chest_Chain_17|Obsidian Mail Tunic; Thick Obsidian Breastplate|
INV_Chest_Christmas01|Green Winter Clothes|
INV_Chest_Christmas02|Red Winter Clothes|
INV_Chest_Cloth_01|Harlequin Robes|
INV_Chest_Cloth_02|Robe of Power; Widow's Clutch; Field Marshal's Satin Vestments; Premier Field Marshal's Voidcloth Vestments|mooncloth
INV_Chest_Cloth_03|Frostweave Robe|
INV_Chest_Cloth_04|Shimmering Silk Robes; White Linen Robe; Wedding Dress; Astral Knot Robe|runecloth easter friar's hex juju light mooncloth tunic
INV_Chest_Cloth_05|Reinforced Leather Vest; Earth Warder's Vest|
INV_Chest_Cloth_06|Green Silk Armor; Wild Leather Vest; Earthpower Vest; Kurzen Fighter's Uniform|
INV_Chest_Cloth_07|Cindercloth Vest; Field Marshal's Dragonhide Breastplate; Field Marshal's Leather Chestpiece; Bloodvine Vest|premier beasthide dreamhide lunarhide
INV_Chest_Cloth_08|Stormcloth Vest; Frostweave Tunic; Mooncloth Vest; PVP Cloth Robe Horde|glacial polar
INV_Chest_Cloth_09|Felcloth Robe; Field Marshal's Dreadweave Robe; Premier Field Marshal's Dreadweave Robe|
INV_Chest_Cloth_10|Efflorescent Robe; Vestments of the Oracle|
INV_Chest_Cloth_11|Knight-Captain's Satin Robes; Enigma Robes; Virtuous Robe; Premier Voidcloth Robes|mooncloth
INV_Chest_Cloth_12|High Councillor's Robe; Field Marshal's Silk Vestments; Zandalar Demoniac's Robe; Zandalar Illusionist's Robe|doomcaller's premier robes
INV_Chest_Cloth_13|Harvester's Robe; Gray Woolen Robe; Novice's Robe; Neophyte's Robe|black mageweave
INV_Chest_Cloth_14|Fen Keeper Robe; Azure Silk Cloak|
INV_Chest_Cloth_15|Cloak of Blight|
INV_Chest_Cloth_16|Acolyte's Robe; Crimson Silk Cloak; Everglowing Robe|
INV_Chest_Cloth_17|Solstice Robe; Lesser Wizard's Robe; Royal Highmark Vestments; Twilight Cultist Robe|devastation dress fiery lovely purple robes
INV_Chest_Cloth_18|Red Linen Robe; Scarlet Initiate Robes; High Robe of the Adjudicator; Lesser Spellfire Robes|flarecore
INV_Chest_Cloth_19|Robe of Crystal Waters; Acolyte's Sacrificial Robes|
INV_Chest_Cloth_20|Nether-lace Robe|
INV_Chest_Cloth_21|Frayed Robe; Robe of the Keeper; Apprentice's Robe; Neophyte's Robe|black brown dress linen simple
INV_Chest_Cloth_22|Light Magesmith Robe; Apprentice's Robe; Green Woolen Robe; Woodland Robes|hanbok wedding
INV_Chest_Cloth_23|Apprentice's Robe; Gamemaster's Robe; Blue Linen Robe; Dark Green Wedding Hanbok|dress guardian lovely robes saint
INV_Chest_Cloth_24|Acolyte's Robe; Well-stitched Robe; Double-Stitched Robes; Greater Adept's Robe; Scarlet Initiate's Uniform|red apprentice bristle dress gnollblood gown hanbok hills lovely mystic narain's traditional wizard's
INV_Chest_Cloth_25|Inferno Robe; Enchanted Gold Bloodrobe; Crimson Silk Robe; Big Voodoo Robe|robes frost dreadweave green sorcerer's captain's cindercloth epic knight premier
INV_Chest_Cloth_26|Brightcloth Robe|
INV_Chest_Cloth_28|Legionnaire's Silk Robes; Legionnaire's Silk Tunic; Knight-Captain's Silk Tunic; Premier Magus Robes|
INV_Chest_Cloth_29|Mage Dragon Robe; Robes of Arcana; Formal Dangui; Knight-Captain's Silk Raiment|premier
INV_Chest_Cloth_30|Royal Dangui|
INV_Chest_Cloth_31|Truefaith Vestments; Darkwater Robes|
INV_Chest_Cloth_32|Silver Dress Robes; Dustfall Robes|
INV_Chest_Cloth_33|Snowy Robe; Plain Robe; Neophyte's Robe|
INV_Chest_Cloth_34|Spider Web Robe; Novice's Robe|
INV_Chest_Cloth_36|Dalaran Wizard's Robe; Manaweave Robe; Sleeping Robes; Moon Robes of Elune|
INV_Chest_Cloth_37|Azure Silk Vest; Blue Linen Vest|
INV_Chest_Cloth_38|Robe of Apprenticeship; Chromatic Robe; Violet Robes; Robes of Antiquity|archmage shadoweave
INV_Chest_Cloth_39|Green Woolen Vest; Baroque Apron|
INV_Chest_Cloth_40|Burning Robes; Robe of Solomon; Interlaced Vest; Red Linen Vest|
INV_Chest_Cloth_41|Warm Winter Robe|
INV_Chest_Cloth_42|Dreamweave Vest|
INV_Chest_Cloth_43|Frostfire Robe; Plagueheart Robe; Robe of Faith|
INV_Chest_Cloth_45|Black Whelp Tunic; Engrave Chest - Deadly Brew; Engrave Chest - Just a Flesh Wound; Engrave Chest - Quick Draw|cobra mastery strikes burnout dual flagellation handed lone marksman master shadows shield slaughter slayer specialization two wield wild wolf
INV_Chest_Cloth_46|Wizardweave Robe|
INV_Chest_Cloth_47|Antiquated Nobleman's Tunic|
INV_Chest_Cloth_49|Robe of Winter Night; Deathmist Robe|
INV_Chest_Cloth_50|White Traditional Hanbok; Lovely Black Dress; Premier Emboldened Chest Seal|
INV_Chest_Cloth_51|Robe of the Void|
INV_Chest_Cloth_52|Festive Blue Pant Suit|
INV_Chest_Cloth_53|Festive Black Pant Suit|
INV_Chest_Cloth_54|Festive Teal Pant Suit|
INV_Chest_Cloth_55|Festival Suit|
INV_Chest_Cloth_56|Festival Dress|
INV_Chest_Cloth_57|Festive Green Dress|
INV_Chest_Cloth_58|Festive Pink Dress|
INV_Chest_Cloth_59|Festive Purple Dress|
INV_Chest_Fur|Barbaric Linen Vest; Black Night Elf Breastplate; White Night Elf Breastplate; Red Leather C03 Breastplate|d02 augur's d03 gray hauberk zandalar
INV_Chest_Leather_01|Raptorbane Armor; Light Scorpid Armor; Trapper's Shirt; Buckled Harness|premier warlord's satin tunic dreadweave legionnaire's robe robes captain's felweave knight raiment silken vestments brawnhide grunt's magus panther silk studded
INV_Chest_Leather_02|Bone-studded Leather; Tough Scorpid Breastplate; Blazewind Breastplate; Brindlethorn Tunic; Krol'dok Speed|bristlepelt gnollhide spitfire vest
INV_Chest_Leather_03|Dark Leather Tunic; Dusky Leather Armor; Armor of Thero-shan; Nightscape Tunic|batskin black charred jerkin mageweave primal scavenger vest
INV_Chest_Leather_04|Battered Leather Harness; Strapped Armor; Raptor Hide Harness; Bound Harness|barbaric battle brawler's warbear
INV_Chest_Leather_05|Chestplate of Kor; Surveyor's Tunic; Legionnaire's Leather Hauberk; Legionnaire's Leather Chestpiece|captain's knight premier shadowhide
INV_Chest_Leather_06|Feathered Armor; Nomadic Vest; Feathered Breastplate; Ironfeather Breastplate|tunic crowfeather fernpulse haruspex's jerkin zandalar
INV_Chest_Leather_07|Raptor Hunter Tunic; Adventurer's Tunic; Plainstalker Tunic; Volcanic Breastplate|chestpiece dragonhide premier armor rogue captain's darkmantle green knight legionnaire's blood chimeric epic handcrafted kodohide pratt's rebel runic tiger vest wyrmhide
INV_Chest_Leather_08|Camouflaged Tunic; Green Leather Armor; Guardian Armor; Boulderskin Breastplate|vest deathdealer's genesis handcrafted jangdor's stormshroud
INV_Chest_Leather_09|Layered Tunic; Rawhide Tunic; Cuirboulli Vest; Embossed Leather Vest|armor breastplate fine footman hardened moonglow ribbed smooth woodland
INV_Chest_Leather_10|Cured Leather Armor; Tough Leather Armor; Lumberjack Jerkin; Toughened Leather Armor|tunic premier beasthide captain's dark doublet dragonhide dreamhide ghansurok hide hillman's iron knight lunarhide madcap's snapbrook studded vest zandalar
INV_Chest_Leather_Skybornec60_B_01|Prideclaw Hide Armor; Martyr's Armor; Bandit's Jerkin|
INV_Chest_Leather_Skybornec60_B_02|Skywatcher's Vestments; Exterminator's Vest|
INV_Chest_Mail_Skybornec60_B_01|Highlander's Chain Vest; Peacekeeper's Mail|
INV_Chest_Plate01|Sterling Chain Armor; Plate Mail|
INV_Chest_Plate02|PVP Plate Breastplate Alliance; Dreadnaught Breastplate; Bonescythe Breastplate|
INV_Chest_Plate03|Runed Copper Breastplate; Savage Mail Tunic; Knight-Captain's Lamellar Breastplate; Field Marshal's Lamellar Chestplate|premier plate armor chevalier heroism luminous scaled soulforge warlord's avenger's blessed
INV_Chest_Plate04|Truesilver Breastplate; Light Plate Chestpiece; Platemail Armor; Unforged Rune Covered Breastplate; Armorsmith|dwarven
INV_Chest_Plate05|Ironforge Breastplate; Steel Breastplate; Armor Proficiency|
INV_Chest_Plate06|Black Dragonscale Breastplate; Wicked Leather Armor; Onyxia Scale Breastplate; Darkrune Breastplate|feralheart vest
INV_Chest_Plate07|Forest Chain; Living Breastplate; Zandalar Vindicator's Breastplate; Zandalar Freethinker's Breastplate|sandstalker sylvan vest
INV_Chest_Plate08|Blood-tinged Armor; Dark Iron Plate; Thorium Armor; Darksoul Breastplate|dreamscale
INV_Chest_Plate09|Icy Scale Breastplate|
INV_Chest_Plate10|Heavy Mithril Breastplate; Ornate Mithril Breastplate; Imperial Plate Chest; Enchanted Thorium Breastplate|ceremonial general's
INV_Chest_Plate11|Runic Breastplate|
INV_Chest_Plate12|Augmented Chain Vest; Conqueror's Breastplate; Warplate of Burden; Weight of Duty|
INV_Chest_Plate13|Brigandine Vest|
INV_Chest_Plate15|Shining Silver Breastplate|
INV_Chest_Plate16|Honorguard Chestpiece; Hyperion Armor; Radiant Breastplate; Knight-Captain's Plate Chestguard|premier warrior green hauberk legionnaire's mortarplate warlord's embrace epic ursa's
INV_Chest_Wolf|Rough Leather Vest; Tanned Leather Jerkin; Patched Leather Jerkin; Frostmane Leather Vest|handstitched white
INV_Chicken2_Black|Ancona Chicken; Summon Ancona|
INV_Collections_Armor_BrewfestSkirt_C_01|Plain Skirt; Windblown Kilt|
INV_Collections_Armor_FlowerBracelet_A_01|Nordrassil's Hope; Performing a Ritual|
INV_Collections_Armor_FlowerBracelet_B_01|Corrupted Felbloom|
INV_Cooking_80_MajorFeast|Cookie's Feast|
INV_Cooking_80_MeatyHaunch|Lowlands Galestrider Tenderloin|
INV_Cooking_80_RavenberryTart|Falorne's Homemade Tart|
INV_Cooking_80_WildBerries|Sweetberry|
INV_Cooking_81_WildBerryBread|Fresh Gustberry Bread|
INV_CraneSkyborne_c60_Blue|Stormy Galestrider|
INV_CraneSkyborne_c60_Gray|Regal Galestrider|
INV_CraneSkyborne_c60_Green|Umber Galestrider|
INV_CraneSkyborneMount_c60_Blue|Stormy Galestrider|
INV_CraneSkyborneMount_c60_Gray|Regal Galestrider|
INV_CraneSkyborneMount_c60_White|Empyrean Galestrider|
INV_CraneSkyborneSwiftMount_c60_Blue|Swift Stormy Galestrider; Swift Umber Galestrider|
INV_CraneSkyborneSwiftMount_c60_Gray|Swift Regal Galestrider|
INV_CraneSkyborneSwiftMount_c60_Green|Swift Umber Galestrider|
INV_CraneSkyborneSwiftMount_c60_White|Swift Empyrean Galestrider|
INV_Crate_01|Crate of Horseshoes; Crate of Lightforge Ingots; Shipment of Iron; Tomes of Alterac; Mechanical Squirrel; Camp Chair; Gatehouse Shipment Placed|supplies waylaid copper box leather linen rough brown healing meat minor pants potions supply alarm arathi arms axe baked bandages bars belts bombs boomsticks brilliant buccaneer's carton chest coffers container
INV_Crate_02|Leftwitch's Package; Box of Supplies; Rabbit Crate (Snowshoe); Tree Frog Box; Summon Snowshoe Rabbit|shipment arctic blackrock brown chest coldtooth compound courier's curio document gatehouse karazhan marked neutralizing rog'mar strangely supply suspicious wood
INV_Crate_03|Kravel's Parts; Shipment to Nethergarde; Sealed Crate; Package of Empty Ooze Containers; Summon Speedy; Stock Ore|supply apprentice artisan bars box copper damaged elite expert farholde fool ghost heavy journeyman keep love magnets osric's relic ridgewell's stolen treats turtle undermine whelgar
INV_Crate_04|Crate of Inn Supplies; Gadgetzan Water Co. Care Package; A Carefully-packed Crate; Shipment to Galvan|bag large case eggs felnok's foodstuffs frozen gordon's homebrew reasonably very
INV_Crate_05|Crate of Crash Helmets; Crate With Holes; Dented Crate; Thieven' Kit; Summon Arctic Hare; Intercept Supplies; Crate Item|waylaid bronze silver bars cloaks heavy leather mana read smoked bandages bear bombs boots brown bruiseweed clams clasped dark deviled drums elixir firepower goblin gray grimtotem hillman's horns jaron's keys
INV_Crate_06|Abercrombie's Crate; Crate of Power Stones; Waterlogged Crate; Jordan's Ore Shipment|bundle goods shipping blacksmithing friz's lost materials overdue package scavenged scuffed secret stash winterfall
INV_Crate_07|Waterlogged Toolbox; Waylaid Crate: Apprentice Herbs; Waylaid Crate: Apprentice Ore; Waylaid Crate: Apprentice Textiles|artisan expert journeyman curiosities fabrics ingots parts earthly flowering
INV_Crate_08|Box of Scarlet Dye; Sealed Apprentice Crate; Sealed Journeyman Crate; Sealed Expert Crate|artisan elite
INV_Crate_09|Impounded Goods; Sealed Apprentice Crate; Sealed Journeyman Crate; Sealed Expert Crate|abandoned artisan belongings elite kit packaged sample tonics water well
INV_Crown_01|Perenolde Tiara; Laminated Scale Circlet; Dreamweave Circlet; Radiant Circlet|virtuous council discarded faith frostfire glade helm plagueheart prairie sylvan
INV_Crown_02|Crown of Will; 90 Epic Frost Crown; 90 Green Frost Crown; Sorcerer's Crown; King of the Gordok; Terenas' Wisdom|helm
INV_Crown_13|Reborn Inspiration|
INV_Crystallized_Earth|Corrupted Core|
INV_DataCrystal01|Hypnotic Crystal|
INV_DataCrystal02|Memory Crystal; Demonic Energy Crystal Shard; Fel Crystal Shard|
INV_DataCrystal07|Geode Pulse|
INV_DiabloFunSized_c60_Red|Diablo Stone; Summon Diablo|
INV_DiabloStone|Diablo Stone; Uber Diablo Stone; Summon Diablo; Conjure Burning Conduit|
INV_Dragonhawk2_cyan|Shriekling Matriarch's Head|
INV_Drink_01|Thunderbrew's Boot Flask; Empty Hip Flask; Mirror Lake Water Sample; Jennea's Flask; Diamond Flask; CHUG! CHUG! CHUG! CHUG!; Taking Moonwell Sample|collection leaden phial corrupt cuergo's gold shurome's canteen deino's full heavy rum volatile worm xavian
INV_Drink_02|Moonberry Juice; Burning Blood; Toasting Goblet|
INV_Drink_03|Cherry Grog; Krom Stoutarm's Treasure; Disciple's Stein; Rumsey Rum; Gordok Green Grog; Warmed Rumsey with Cream|darkmoon reserve special
INV_Drink_04|Stormstout; Raptor Punch; Bartleby's Mug; Seer's Fine Stein; Watered-down Beer; Drunken Stupor; Rumsey Rum Dark|black label ale cream durnan's egg empty festive harvest iron mornbrew nectar nog nori's scalding warmed
INV_Drink_05|Flagon of Dwarven Honeymead; Black Claw Stout; Mug of Shimmer Stout; Johaan's Special Drink; Thunderbrew; Barleybrew Scalder; Drinking Barleybrew Scalder|beatdown kreeg's lager aetherstill booze cup dark festive filled frothing john's lightheaded neverending ragged resting seasalt spirits spit
INV_Drink_06|Bottled Spirits; Conjured Water; Empty Vial Labeled #1; Thunder Applejack; Conjure Water; Acid Splash|
INV_DRINK_07|Refreshing Spring Water; Flask of Oil; Skin of Sweet Rum; Conjured Fresh Water; Green Tea; Conjure Water; Raptor Punch|alterac blessed juice sunfruit
INV_Drink_08|Southshore Stout; Water Pitcher; Ritual Stein; Cheap Beer; Rumsey Rum Light|balmy brew
INV_Drink_09|Melon Juice; Pupellyverbos Port; MacKreel's Moonshine; Junglevine Wine; Trogg Ale; Conjure Water; Weak Alcohol|conjured grog mineral mok'morokk's moonglow potent standard strong
INV_Drink_10|Bottle of Dalaran Noir; Conjured Spring Water; Gray Dye; 99-Year-Old Port; Conjure Water; Conjure Ocean Water|dagger rogue green spirits broken dwarven epic hinterlands holiday homebrew honey ripple spectral wine
INV_Drink_11|Full Moonshine; Bottle of Moonshine; Conjured Sparkling Water; Stoley's Bottle; Conjure Water|alterac bottled case evermurky fallrook flame port powderfuse spring varietal
INV_Drink_12|Sweet Nectar; Bleach; Message in a Bottle; Blackmouth Oil; Bubbly Refreshment|cocktail juice lung beverage permanent
INV_Drink_13|Thunder Ale; Rhapsody Malt; Trogg Brew; Watered-down Beer; Stormstout|dark delight greatfather's iron winter zraedus's
INV_Drink_14|Wizbang's Special Brew; Curative Animal Salve; Hyjal Nectar; Powerful Anti-Venom|freshly lemonade squeezed
INV_Drink_15|Goldthorn Tea; Tea with Sugar; Blended Bean Brew; Peace Tea; Well-Rested|root royal sage's sunny triage
INV_Drink_15_color01|Calcified Smoothie|
INV_Drink_15_color03|Slimy Smoothie|
INV_Drink_15_color04|Wicked Smoothie|
INV_Drink_16|Blessed Sunfruit Juice; Winter Veil Eggnog; Galvinquam's Drinking Gourd|
INV_Drink_17|Cenarion Plant Salve; Jungle Stew; Dragonbreath Chili; Frostwhisper's Embalming Fluid|soup bean broth chowder clam lobster nightfin rich undermine
INV_Drink_18|Conjured Crystal Water; Spraggle's Canteen; Bottled Winterspring Water; Conjure Water|
INV_Drink_19|Mystery Stew; Heavy Kodo Stew; Baby Shark|
INV_Drink_21|Venomous Smoothie|
INV_Drink_21_color01|Mrrggl Smrrthle|
INV_Drink_21_color04|Spicy Smoothie; Arcane Wine|
INV_Drink_28_GilneanFortifiedBrandy|Slushberry Brandy|
INV_Drink_29_SunkissedWine|Silvermoon Shimmerwine|
INV_Drink_31_EmbalmingFluid_color03|A Little Somethin'|
INV_Drink_33_BloodRedAle|Message in a Bottle|
INV_Drink_Milk_01|Ice Cold Milk|
INV_Drink_Milk_02|Conjured Purified Water; Skin of Dwarven Stout; Wastewander Water Pouch; Conjure Water|
INV_Drink_Milk_05|Elven Cup Relic; Thistle Tea; Green Garden Tea|
INV_Drink_Waterskin_01|Filled Blue Waterskin; Crisp Spring Water; Full Blue Waterskin; Water Sample|
INV_Drink_Waterskin_02|Empty Blue Waterskin; Unfilled Blue Waterskin|
INV_Drink_Waterskin_04|Essene's Waterskin|
INV_Drink_Waterskin_05|Filled Brown Waterskin; Full Brown Waterskin; Barkskin Purification Tonic; Water Sample|
INV_Drink_Waterskin_06|Empty Brown Waterskin; Unfilled Brown Waterskin|
INV_Drink_Waterskin_09|Filled Red Waterskin; Filled Hyjal Waterskin; Full Red Waterskin; Water Sample|
INV_Drink_Waterskin_10|Empty Red Waterskin; Unfilled Red Waterskin|
INV_Drink_Waterskin_11|Mountain Spring Water; Conjure Water|
INV_DwarfBearMount_c60|Veteran Adventurer's Loyal Companion|
INV_Egg_01|Small Egg; Ordinary Egg; Bad Egg; Rotten Eggs|boiled hard
INV_Egg_02|Taillasher Egg; Webwood Egg; Hippogryph Egg; Unhatched Sprite Darter Egg; Summon Chicken Egg; Summon Sprite Darter Hatchling; Give loot|turtle wild broken dragon dream fragile highperch loggerhead mysterious olive spider spire touched wyvern
INV_Egg_03|Raptor Egg; Silithid Egg; Deepmoss Egg; Herb Baked Egg; Summon Murky; Summon Baby Murloc (White); Summon Terky|turtle albino ancient blue extraordinary fine giant gryphon hakkar hawksbill hyjal jubling leatherback lost march murlocs orange owl pink unhatched
INV_Egg_04|Curiously Tasty Omelet; Cracked Egg Shells; Hatched Egg Sac; Sunscorched Shell|eggshells home jubling's pottery shattered tiny
INV_Egg_05|OOX-17/TN Distress Beacon; Filled Egg of Hakkar; Salt Shaker; Field Repair Bot 74A; Mechanical Dragonling|
INV_Egg_06|Star-Touched Dragonegg|
INV_Egg_08|Unhatched Green Dragon Egg|
INV_Egg_09|M'grrgl's Protection|
INV_Elemental_Crystal_Air|Glowing Fragment of Air|
INV_ELEMENTAL_CRYSTAL_EARTH|Glowing Fragment of Earth; Boon of Earth; Sand Bomb|
INV_Elemental_Crystal_Fire|Glowing Fragment of Fire; Burning Keystone|
INV_Elemental_Crystal_Life|Wild Magic Essence; Necrotic Crystal Fragment; Tear of the Dreamer|
INV_Elemental_Crystal_Water|Glowing Fragment of Water|
INV_Elemental_Eternal_Air|Air Elemental Core|
INV_Elemental_Mote_Air01|Zephyr; Tempest Summons; Mirage|
INV_Elemental_Mote_Earth01|Mote of Seismic Rage|
INV_Elemental_Mote_Fire01|Mote of Infernal Rage; Dreampyre Fire; Flame of Life; Fire Crown; Crimson Smite; Immolation Trap|dry ignition
INV_Elemental_Mote_Mana|Mote of Magic; Leyline Attunement; Mana Leak|
INV_Elemental_Mote_Nether|Elemental Core; Worldcore Fragment; Emblem of the Worldcore|
INV_Elemental_Mote_Shadow01|Orbs of Shadow; Bounding Shadow; Incendiary Orb|ash fel
INV_Elemental_Mote_Water01|Mote of Torrential Rage; Torrential Rain|
INV_Elemental_Primal_Air|Tendrils of Air; Tempest; Walk on Air|
INV_Elemental_Primal_Earth|Crushing Stone; Earth Volley|
INV_Elemental_Primal_Fire|Firelands Ember; Flame; Spell Specialization; Heating Up|enkindle torrent wall
INV_Elemental_Primal_Life|Idol of Synthesis; Corrosion; Spell Specialization; Enervate|
INV_Elemental_Primal_Mana|Elemental Essence; Mote of Unstable Magic; Spell Specialization; Hailstone; Mana-Infused Wisp|
INV_Elemental_Primal_Shadow|Dispel Phantasm; Shadow Seep; Pool of Shadow|cleansed harvest instability soul specialization spell
INV_Elemental_Primal_Water|Cleansing Pool; Water of Elune'ara; Spell Specialization|conjure crushing domain duke's frost heart ocean primeval splash wake waters
INV_Ember|Burning Shell|
INV_Ember_Fel|Fel Timbers|
INV_Enchant_AbyssCrystal|Glowing Crystal|
INV_Enchant_Disenchant|Enchanting Sign|
INV_Enchant_DreamShard_01|Brilliance of the Grand Crusader; Crystal Selection|
INV_Enchant_DreamShard_02|Brilliance of the Grand Inquisitor|
inv_enchant_dust|Flutterfly Dust|
INV_Enchant_DustDream|Dream Dust|
INV_Enchant_DustIllusion|Illusion Dust|
INV_Enchant_DustSoul|Soul Dust; Cenarion Moondust; Cenarion Lunardust; Dark Iron Residue; 1.50 Sound - Sound Squisher - Interior Zone Tone Obliterator|miniaturization
INV_Enchant_DustStrange|Strange Dust|
INV_Enchant_DustVision|Vision Dust|
INV_Enchant_EssenceArcaneLarge|Nether Nova; Arcane Vulnerability|
INV_Enchant_EssenceArcaneSmall|Unstable Mana Rift|
INV_Enchant_EssenceAstralLarge|Greater Astral Essence; Gadgetzan Transporter; Gadgetzan Transporter Failure; Bronze Breath|teleport desolace azshara bay booty hyjal mount mountain tanaris altar alterac batol bell blackrock burning cliffs dam duke feralas goliaths gorge grim horn hydraxis ironforge isle monastery mushroom overlook purgation
INV_Enchant_EssenceAstralSmall|Lesser Astral Essence; Fiery Flux; Living Bomb; Fun Bomb; Channel the Flames|
INV_Enchant_EssenceCosmicGreater|Maker's Spark; Channel Insight|
INV_Enchant_EssenceEternalLarge|Greater Eternal Essence; Expansive Mind; Spirit of Redemption; Spirit of the Redeemer|brooch forging
INV_Enchant_EssenceEternalSmall|Lesser Eternal Essence; Redeemed|
INV_Enchant_EssenceMagicLarge|Greater Magic Essence; Invisibility; Depth Charge; Knockback|
INV_Enchant_EssenceMagicSmall|Lesser Magic Essence; Hailstone|
INV_Enchant_EssenceMysticalLarge|Greater Mystic Essence; Rapid Regeneration; Mass Regeneration|
INV_Enchant_EssenceMysticalSmall|Lesser Mystic Essence; Regeneration|
INV_Enchant_EssenceNetherLarge|Greater Nether Essence; Speed; Power Surge|
INV_Enchant_EssenceNetherSmall|Lesser Nether Essence; Lesser Deathstone|
INV_Enchant_FormulaEpic_01|Deciphered Warlock Notes|
INV_Enchant_FormulaSuperior_01|Formula: Enchant Off Hand - Superior Intellect; Formula: Enchant Off Hand - Excellent Spirit; Formula: Enchant Off Hand - Wisdom; Formula: Enchant 2H Weapon - Spellblasting; Boosted Disenchanting|shield agility bracer cloak critical gloves greater spellpower stamina strength strike
INV_Enchant_ShardBrilliantLarge|Large Brilliant Shard|
INV_Enchant_ShardBrilliantSmall|Small Brilliant Shard; Shard of Light; The Human Spirit|
INV_Enchant_ShardGleamingSmall|Orb Fragments; Crystallized Starlight; Brilliance of the Grand Arcanist; Mote of Possibility|
INV_Enchant_ShardGlimmeringLarge|Large Glimmering Shard|
INV_Enchant_ShardGlimmeringSmall|Small Glimmering Shard; Thornling Seed|
INV_Enchant_ShardGlowingLarge|Essence of the Elements; Large Glowing Shard; Araj's Phylactery Shard; Vessel of Rebirth|
INV_Enchant_ShardGlowingSmall|Small Glowing Shard; Filled Crystal Catalyst; Channeling|
INV_Enchant_ShardNexusLarge|Nexus Crystal; Mannoroc Orb Fragments|
INV_Enchant_ShardPrismaticSmall|Brilliance of the Grand Sorcerer|
INV_Enchant_ShardRadientLarge|Large Radiant Shard|
INV_Enchant_ShardRadientSmall|Small Radiant Shard; Corrupted Soul Shard; Felvine Shard|
INV_Enchant_ShardShadowfrostLarge|Ice Blast|
INV_Enchant_VoidCrystal|Soul of the Void|
INV_Enchant_VoidSphere|Void Zone; Attuned to the Void; Void-Touched|
INV_Enchanting_80_ShadowDust|Throw Violet Dust|
INV_Enchanting_Crystal_Color1|Channeling Crystal|
INV_Enchanting_Crystal_Color3|Channeling Crystal|
INV_Enchanting_Crystal_Color4|Channeling Crystal|
INV_Enchanting_ModifiedCraftingReagent_Indigo|Arcane Forge|
INV_Enchanting_WOD_crystal|Ashen Infused Crystal|
INV_Enchanting_WOD_crystalbundle|Stolen Enchanting Supplies|
INV_Enchanting_WOD_crystalshard4|Glowing Crystal Fragment|
INV_Eng_BottledElements|Arcane Salvager|
INV_Eng_Crate|Suspicious Industrial Supplies|
INV_Eng_Crate2||
INV_Eng_MechanicalBoomerang|Loot-A-Rang|
INV_Engineering_90_Blackhole|Singularity; Umbral Collapse|
INV_Engineering_90_LightningBox|Adaptive Combat Assistant|
INV_Engineering_90_Scope_Blue|Moongazer's Lens; SAF-T Ultra Precision Scope|
INV_Engineering_90_Toolbox_Orange|Abandoned Supplies|
INV_Engineering_LooseTrigger||
INV_EverburningIgnition_Yellow|Pouch of Smoldering Incense; Carrying Smoldering Incense|
INV_ExplorerGyrocopter|Quadcopter|
INV_Fabric_Celestial_cloth|Shroud of Stars|
INV_Fabric_Felcloth_Ebon|Zila Gular|
INV_Fabric_FelRag|Felcloth|
INV_Fabric_Linen_01|Linen Cloth; Thick Kodo Hair; Scrap of Torn Cloth|
INV_Fabric_Linen_02|Bolt of Linen Cloth; Fine Gold Thread|
INV_Fabric_Linen_03|Coarse Thread|
INV_Fabric_Mageweave_01|Mageweave Cloth|
INV_Fabric_Mageweave_02||
INV_Fabric_Mageweave_03|Bolt of Mageweave|
INV_Fabric_MoonRag_01|Mooncloth|
INV_Fabric_Netherweave_Bolt_Imbued|Eternity Cloth; Runecloth Soak|
INV_Fabric_PurpleFire_01|Runecloth|
INV_Fabric_PurpleFire_02|Bolt of Runecloth|
INV_Fabric_Silk_01|Silk Cloth; Canvas Scraps; Folded Handkerchief|
INV_Fabric_Silk_02|Silken Thread; Heavy Silken Thread; Spool of Light Chartreuse Silk Thread; Enchanted Scarlet Thread; Tenderized|aranasi frayed
INV_Fabric_Silk_03|Bolt of Silk Cloth; Wrapping Paper (PT); Wrapped Item (PT)|
INV_Fabric_Spellfire|Dawnwoven Fabric; Burning Webs|
INV_Fabric_Wool_01|Wool Cloth; Pocket Lint; Padded Lining; Luffa|
INV_Fabric_Wool_02|Fine Thread|
INV_Fabric_Wool_03|Bolt of Woolen Cloth|
Inv_Farm_GoldenSeed|Regurgitated Seed Pod|
Inv_Farm_HerbSeed|Rousing Seed Pod; Seed Hybridizer|
Inv_Farm_LeatherSeed|Lumber Tree Seed|
Inv_Farm_PumpkinSeed|Commonplace Herb Seeds; Plant Seeds; Hybridize Seeds|
Inv_Farm_PumpkinSeed_Blue|Zephyrseed; Scarce Herb Seeds; Mysticbloom Seed; Hybridize Seeds; Plant Seeds|
Inv_Farm_PumpkinSeed_Green|Untainted Seed; Unusual Herb Seeds; Hybridize Seeds; Plant Seeds|
Inv_Farm_PumpkinSeed_Purple|Hybridize Seeds|
Inv_Farm_PumpkinSeed_Yellow|Uncommon Herb Seeds; Hybridize Seeds; Plant Seeds|
Inv_Farm_SeedofHarmony|Cleansed; Strangulated; Slimy Pinecone|
INV_Feather_01|Black Feather Quill; Ruffled Feather; Sunscale Feather; Elder Raptor Feathers; Safe Fall; Feline Grace|owlbeast pristine
INV_Feather_02|Jet Black Feather; Feather of Jai'vhanel|
INV_Feather_03|Long Tail Feather; Hyjal Owl Feather; Wormwing Pinfeather; Winterspring Owl Feather; Summon Cockatoo; Safe Fall 10|
INV_Feather_04|Light Feather|
INV_Feather_05|Plainstrider Feather; Ironfeather|
INV_Feather_07|Elegant Writing Tool|
INV_Feather_08|Gryphon Feather Quill; Undamaged Hippogryph Feather; Summon Cockatiel; Summon Hyacinth Macaw|
INV_Feather_09|Tattered Ursera Feather|
INV_Feather_10|Delicate Feather|
INV_Feather_11|Huge Feather; Summon Senegal|
INV_Feather_12|Vibrant Plume; Large Ruffled Feather; Blue-feathered Amulet; Green Voodoo Feather; Summon Green Wing Macaw|grand hippogryph
INV_Feather_13|Strigid Owl Feather; Azure Feather; Moontouched Feather; Skylord Plume|blue deadwood headdress voodoo
INV_Feather_14|Bronze Feather; Wildkin Feather; Amber Voodoo Feather; Strong Harpy Feather|pristine shriekling
INV_Feather_15|Hakkari Summoning Token; Classy Quill|
INV_Feather_16|Plucked Feather|
INV_FelHound3_Shadow_Fire|Extremely Loud Bark|
INV_Firstaid_Bandage|Makeshift Bandages; Apply Bandage|
INV_Fishing_Innards_Bones|Half-Eaten Fish; Bone Burrow|
INV_Fishing_Innards_Guts|Fresh Chum|
INV_Fishing_Lure_Worm|Lucky Lure|
INV_Fishing_NetLinen02|Fox-Catching Net|
INV_FISHINGCHAIR|Fishing Hut; Field Guide|
INV_Fishingpole_01|Big Iron Fishing Pole; Nat Pagle's Extreme Angler FC-5000; Arcanite Fishing Pole; Master Angler!|
INV_Fishingpole_02|Fishing Pole; Strong Fishing Pole; Blump Family Fishing Pole; Pagle's Point Cast - Create Mudskunk Lure; Pagle's Point Cast - Create Splash and Quake|
INV_Fishingpole_06|Bundle of Dried Cedar Twigs|
INV_Food_ChristmasFruitCake_01|Graccu's Mince Meat Fruitcake|
INV_FoxWyvernMountBlack|Vulgara's Head|
INV_Frog2_Blue|Musical Gustjumper|
INV_Frog2_Green|Frog Familiar|
INV_Garrison_Blueprints3|Blueprint: Fermenter; Blueprint: Anvil; Blueprint: Journeyman Campfire; Blueprint: Repair Bot|arcane fishing forge laboratory rack workbench alchemy anarchist's cookie's doctor's expert feast field foundry garden greenhouse guide hut hybridizer iron loom machine master molten oven plague rock salvager seed sewing
INV_Garrison_Cargoship|Navis Mortis|
INV_Garrison_Hearthstone|Pouch of Chipped Hearthstones; Second Home; Toss Hearthstone|
INV_Gauntlets_01|Prowler Claws|
INV_Gauntlets_02|Rabbit's Foot; Wooly Mittens; Duskwing Gloves; Severed Wendigo Paw|
INV_Gauntlets_03|Gloves of Kapelan; Fiery Plate Gauntlets; Hand of Iruxos; Hand of Sulfuron; Burning Adrenaline; Grip of the Legion|
INV_Gauntlets_04|Scalemail Gloves; Chainmail Gloves; Bridgeworker's Gloves; Worn Mail Gloves; Pummel; Crowd Pummel; Improved Pummel|chain brass knuckles fist handed light scale augmented boar braced brazen brigandine brutal butt claw cold copper covered digging double fire flimsy handguards handler hardened head hedgeseed hunter laced laminated
INV_Gauntlets_05|Tanned Leather Gloves; Riding Gloves; Lion-stamped Gloves; Stormwind Chain Gloves; Backhand; Rhahk'Zor Slam; Smite Slam|black heavy scale antu'sul archery away barbaric battleworn beerstained bingles' blast blow brawn bronze butt cindercloth copper crimson dark deviate double dusty elf embossed fine fingerless flax fletcher's flying frostweave
INV_Gauntlets_06|Rabbit Handler Gloves; Salma's Oven Mitts; Insulated Sage Gloves; Gemmed Gloves; Slap!|handwraps silk blood guard's brewer's durability glacial knight lieutenant's magus mastery polar premier slaying spell undead wayfaring
INV_Gauntlets_07|Right-Handed Claw; Right-Handed Blades; Left-Handed Claw; Ursangous's Paw; Ursine Rage|
INV_Gauntlets_08|Owlbeast Hide Gloves; Ferocious Idol|
INV_Gauntlets_09|Valdred's Hands; Hand of Dextren Ward; Shadoweave Gloves; Palestrider Gloves; Force Imbued|sandspire
INV_Gauntlets_10|Dragonscale Gauntlets; Knight-Lieutenant's Chain Gauntlets; Marshal's Chain Grips; General's Plate Gauntlets|premier warrior chainmail green beastmaster's champion's commander's epic gloves lieutenant mortarplate
INV_Gauntlets_11|Infantry Gauntlets; Blood Guard's Mail Grips; General's Chain Gloves; Sandstalker Gauntlets|premier vices champion's commander's lieutenant five flatmail handguards linked linkmail ringmail scalemail thunders desertstalkers's fallen mourning prophet slaying spitfire undead wastewalker's
INV_Gauntlets_12|Cadet Gauntlets; Oilrag Handwraps; Green Dragonscale Gauntlets|
INV_Gauntlets_14|Marshal's Silk Gloves; Marshal's Dreadweave Gloves; Marshal's Satin Gloves; Gloves of the Immortal|commander's lieutenant premier mooncloth virtuous voidcloth
INV_Gauntlets_15|Gnomish Mechanic's Gloves; Hands of Thero-shan; Pardoc Grips; Knight-Lieutenant's Leather Gauntlets|blood guard's premier vices alterac assassin's hide murloc shadowhide warsong witherseed
INV_Gauntlets_16|Truefaith Gloves; Frostsaber Gloves; Greenleaf Handwraps; Gloves of Undead Cleansing; Gathering|miner's pilot rocket workgloves
INV_Gauntlets_17|Black Whelp Gloves; Azure Silk Gloves; Stormcloth Gloves; Grotslab Gloves|blood chain guard's premier satin frost handwraps knight lieutenant's green vices bloom dark desert enforcement epic faith feralheart frostfire messiah mooncloth plagueheart sandworm silken skin sorcerer's storm
INV_Gauntlets_18|Dirty Leather Gloves; Knitted Gloves; Rough Leather Gloves; Heavy Weave Gloves|ancestral battered beaded brocade burnt calico canvas charger's cloth cracked cross dreamweave driving earthen embroidered evergreen frayed handwraps hardened herbalist's moon operating patchwork power ragged rawhide russet shredder smooth stitched
INV_Gauntlets_19|Tribal Gloves; Phoenix Gloves; Red Mageweave Gloves; War Torn Handgrips; Increased Agility|dreadweave premier handwraps blood champion's felweave general's guard's handguards knight lieutenant's soulforge everwarm felcloth hidden inferno magus silk temple
INV_Gauntlets_20|Zodiac Gloves|
INV_Gauntlets_21|Thick Cloth Gloves; Cured Leather Gloves; Cuirboulli Gloves; Journeyman's Gloves|commander's lieutenant premier handgrips marshal's beasthide brightcloth disciple's dragonhide dreamhide greatfather insight jutebraid luggers lumber lunarhide pathfinder shadow shepherd's simple spellbinder strapped
INV_Gauntlets_22|Hands of Darkness; Skilled Handling Gloves; Gauntlet of Gordok Might; Slagplate Gauntlets|handwraps chromatic dark iron raider theramore
INV_Gauntlets_23|Padded Gloves; Woven Gloves; Interlaced Gloves; Crochet Gloves|handcrafted plate chimeric earthen heavy jangdor's knight lieutenant's pratt's premier rustler seawolf twill
INV_Gauntlets_24|Mesh Gloves; Thick Leather Gloves; Toughened Leather Gloves; Tough Scorpid Gloves|rogue green darkmantle earth epic gauntlet heavy warder's
INV_Gauntlets_25|Studded Gloves; Brackwater Gauntlets; Mud's Crushers; Quintis' Research Gloves|premier dragonhide champion's handguards grips blood general's guard's kodohide leather mitts wyrmhide agent's blight braidfur cryptstalker dreamwalker earthshatter ironforge knight lieutenant's redemption runecloth shadowhide
INV_Gauntlets_26|Stormfire Gauntlets; Maddening Gauntlets; Radiant Gloves; Devilsaur Gauntlets|premier plate blood guard's heroism knight lieutenant's beasthide brawlers champion dragonhide dreamhide flarecore hand kalimdor lucifron lunarhide mortarplate punchers punchy's righteous runed timbermaw
INV_Gauntlets_27|Tattered Cloth Gloves; Heavy Mithril Gauntlet; General's Satin Gloves; Darkrune Gauntlets|champion's premier silken
INV_Gauntlets_28|Warrior's Gloves; Light Plate Gloves; Desert Wind Gauntlets; Dreadnaught Gauntlets|bonescythe heavy icebane icy scale thorium
INV_Gauntlets_29|Battle Chain Gloves; Truesilver Gauntlets; Platemail Gloves; Golden Scale Gauntlets; Vindicator|premier plate lamellar commander's lieutenant champion's chevalier luminous marshal's scaled alliance blessed bricksteel dawn gauntlet granite grips knight lieutenant's pvp raider slaying theramore undead unfired
INV_Gauntlets_30|Gauntlets of the Sea; Storm Gauntlets; Stronghold Gauntlets; Emerald Mist Gauntlets|gloves premier knight lieutenant's mooncloth satin voidcloth
INV_Gauntlets_31|Barbaric Iron Gloves; Mithril Plate Gloves; Ornate Mithril Gloves; Wicked Leather Gauntlets; Force Punch; Spice Shockwave|annihilation batskin black bloodsoul destroyer determination grasp primal runic steadfast
INV_Gauntlets_32|Shadowskin Gloves; Deathmist Wraps; Oversized Ogre's Mittens|
INV_Gauntlets_71|Right Arm of the Obliterator; Left Arm of the Obliterator|
INV_Gauntlets_84|Demonic Gauntlet|
INV_Gauntlets_85|Goo-Covered Demonic Gauntlet|
INV_GiantSnake_Green|Transform|
INV_Gizmo_01|Flame Deflector; Ice Deflector; Gnomish Cloaking Device; Samophlange; Target Lock; Adjust Attitude; Lock Down|broken detonator remote artificial battered blue console control dead essential gear gizmonitor gnoam gyrostabilizer harvester kit kobold krakle's link mage red scrimshank's sprecklesprocket surveying tastic thermometer tracking triangulate triangulation using
INV_Gizmo_02|Whirring Bronze Gizmo; Delicate Car Parts; Gaffer Jack; Robo-mechanical Guts; Universal Remote; Mobility Malfunction; Tune Up|mech pilot transform boosts nitro prototype arming blue complicated engineer gnomish gray green handful harvester lag land mine override reaper red signalcaster spare
INV_Gizmo_03|Copper Modulator; Rocket Car Parts; Bingles' Cog Inverter; Mechanical Repair Kit; Control Machine; Destroy Rocket Boots; Mechanical Patch Kit|bracket broken busted lock metal phylactery shattered
INV_Gizmo_04|Ingenious Toy; Thorium Widget|
INV_Gizmo_05|Nubless Pacifier; Gyroscopic Acceleration|
INV_Gizmo_06|Goblin Bomb Dispenser; Research Equipment; Unloaded Zapper; Geologist's Transcription Kit; Install Engine|prototype
INV_Gizmo_07|Minor Recombobulator; Bloodpetal Zapper; PX83-Enigmatron; Draco-Incarcinatrix 900; Control Shredder|arcanite buoy converter delicate energized sparkplug turbocharger
INV_Gizmo_08|Gnomish Death Ray; Hypercapacitor Gizmo; Syndicate Man Tracker (MURP); Precessive Autocognition Assembly; Overdrive; Summon Alarm-o-Bot|
INV_Gizmo_09|Gnomish Shrink Ray; Eggscilloscope; Eggscilloscope Prototype; Umi's Mechanical Yeti; Alarm-o-bot|microfilament shrinker ultra unstable zorbin's
INV_Gizmo_BronzeFramework_01|Bronze Framework; Alex's Ring of Audacity|
INV_Gizmo_ElectrifiedEther|Ultrasafe Rechargeable Battery; Reliquary of Tyr; 9-60 Battery Pack|
INV_Gizmo_FelIronBolts|Scrap Toss|
INV_Gizmo_FelIronCasing|Vertically Composited Patch Hampler|
INV_Gizmo_FelStabilizer|GG12-082 Cartridge Fuse; Demagnetized|
INV_Gizmo_FuelCell|Desert Debris|
INV_Gizmo_GoblinBoomBox_01|Collectronic Module|
INV_Gizmo_GoblingTonkController|Gift of Gob; Distant Communication Device; Harvester Override Signalcaster; Signal Jurgens|
INV_Gizmo_HardenedAdamantiteTube|Prototype Magnet; SAF-T Tube; Reveal Metal|
INV_Gizmo_KhoriumPowerCore|Pristine G-7 C.O.R.E. Processor; Hardened to the Core|
INV_Gizmo_MithrilCasing_01|Mithril Casing|
INV_Gizmo_MithrilCasing_02|Low-Background Truesilver Plates; SAF-T Casing|
INV_Gizmo_NewGoggles|Creepy Censor Sensors; Safety Goggles|
INV_Gizmo_Pipe_01|Bronze Tube|
INV_Gizmo_Pipe_02|Copper Tube; Gold-capped Troll Tusk; Copper Plated Pipe|
INV_Gizmo_Pipe_03|Scrapper's Salvage|
INV_Gizmo_Pipe_04|Twitching Antenna; Thorium Tube; Rusty Crowbar; Glaive Thrower Muffler|
INV_Gizmo_Poltryiser_01|Poultryizer; Poultryized!|
INV_Gizmo_RocketBoot_01|Goblin Rocket Boots|
INV_Gizmo_RocketBoot_Destroyed_02|Scorched Rocket Boots|
INV_Gizmo_RocketBootExtreme|SAF-T Nitro Boosts; Thunder Stomp|
INV_Gizmo_SuperSapperCharge|Self Explosion; Doomsday; Catastrophe|meteor repressurization smoking
INV_Gizmo_ZapThrottleGasCollector|Extinguish Fire|
INV_Glaive_1H_WarfrontsNightElf_D_01|Seal of the Warden; Vengeance; Spinning Glaive|
INV_Glove_Cloth_Skybornec60_B_01|Sorrowsong Gloves; Traveler's Wraps|
INV_Glove_Leather_Skybornec60_B_02|Thendal Ranger's Gloves; Highlander Gloves; Nightclaw Gloves; Broken Cultist Gloves|
INV_Glove_Mail_Skybornec60_B_01|Valanaar Chain Gloves; Breaker's Gauntlets; Ex-Commander's Gauntlets|
INV_Glyph_MinorMage|Cryoblast; Greater Cryoblast|
INV_Glyph_MinorWarlock|Parchment of Darkness|
INV_GnomeToy|Eureka!|
INV_Hammer_01|Gryphon Rider's Stormhammer; Taelan's Hammer; Storm Bolt; Mace Specialization|
INV_Hammer_02|The Velvet Hammer; Radiant Relic Hammer; Grand Marshal's Warhammer; High Warlord's Battle Mace|premier
INV_Hammer_03|War Hammer; Grand Marshal's Battle Hammer; Ornate Warhammer; Komuk's Warmaul; Forsaken Skill: 2H Maces|premier
INV_Hammer_04|Mighty Iron Hammer; Golden Iron Destroyer; Servomechanic Sledgehammer; Ryedol's Hammer; Two-Handed Weapon Specialization|broken earthshaker masterwork stormhammer
INV_Hammer_05|Iridescent Hammer; Verigan's Fist; Enchanted Battlehammer; Simone's Cultivating Hammer; One-Handed Maces|whisper
INV_Hammer_06|Diamond Hammer; Volcanic Hammer; Thane's Hammer|
INV_Hammer_07|Maul; Solid Iron Maul; Black Water Hammer; Gillsbane|
INV_Hammer_08|Compact Hammer; Whirlwind Warhammer; Haggard's Hammer; Battlesmasher|persuader
INV_Hammer_09|Stone Gnoll Hammer; Kobold Mining Mallet; Cracked Sledge; Bulky Bludgeon; Authoritative Slam; Artisan's Precision|rock blacksmith's dark heavehammer inlaid iron jordan's large mace maul pulverizer pyrewood skorn's skullbasher smithing thorium titans
INV_Hammer_10|Belgrom's Hammer; High Warlord's Pulverizer; Doomulus Prime; Executioner's Mace|premier
INV_Hammer_11|Hammer of the Northern Wind; Bloodied Longmace|
INV_Hammer_12|Heirloom Hammer|
INV_Hammer_13|The Unstoppable Force|
INV_Hammer_15|Carpenter's Mallet; Heavy Hammer; Wooden Maul; Small Wooden Hammer|smasher warhammer anvilmar battleworn club coldridge driftwood goblin militia putrid sledge stonewood thicket trogg
INV_Hammer_16|Rusty Warhammer; Battered Mallet; Frostmane Club; Wooden Mallet; Two-Handed Maces|maul ironwood brute bulky cragwood crushing dark demolition destroyer forsaken hearted key krol'dok northshire ogre thistlewood
INV_Hammer_17|War Maul; Rock Pulverizer; Runed Mithril Hammer; Fist of Stone; Geode Hammer; Geode Hammer Proc Effect; Seeping Willow|broken rot
INV_Hammer_18|Heavy Copper Maul; The Shatterer; Bronze Warhammer|
INV_Hammer_19|Mallet of Zul'Farrak; Sacred Mallet; Ebon Hand|
INV_Hammer_20|Fist of the People's Militia; Anvilmar Hammer; Light Hammer; Engineer's Hammer; Strike Gong|blacksmith bludgeon high warlord's arcanite bingles' cracked elunite mithril peacekeeper's pickhammer premier roofing
INV_Hammer_21|Stormstrike Hammer|
INV_Hammer_22|Cold Forged Hammer|
INV_Hammer_23|Spirit of the Faerie Dragon; Ironfel; Beastsmasher; Fist of Cenarius; Master Hammersmith|demolisher grand marshal's premier
INV_Hammer_24|Hammer of Expertise; Gong of Dethmoora; Summon Smithing Hammer|
INV_Hammer_25|The Scepter of the Shifting Sands|
INV_Hammer_Unique_Sulfuras|Sulfuras, Hand of Ragnaros; Sulfuron Hammer; Purged by Fire|
INV_HearthstoneBronze|Hearthstone of the Dawn|
INV_Helm_Armor_BuckledHat_B_01_Black|Fishing Hat Lure|
INV_Helm_Armor_BuckledHat_B_01_Brown|Robbie's Hat|
INV_Helm_Armor_Dwarfc60_D_02|Ensemble: Veteran Adventurer's Outdoor Wear; Ensemble: Gilded Blademaster's Armor|
INV_Helm_Armor_Fungarian_D_01_Red|Spore Explosion|
INV_Helm_Armor_PirateEyepatch_B_01_LightBrown|Blind|
INV_Helm_Armor_Skybornec60_D_01|Ensemble: Shen'dorei Magister's Garb; Ensemble: Shen'dorei Peacekeeper's Garb; Ensemble: Shen'dorei Skyseer's Garb; Ensemble: Al'Aketh Zealot's Garb|
INV_helm_crown_C_01_silver|Royal Defiance|
INV_Helm_DrustMask_D_01|Kuramaa's Mask|
INV_Helm_Misc_Candle_A_01|Scholomance Ritual Candle|
INV_Helmet_01|Conservator Helm; Creeping Vine Helm|
INV_Helmet_02|Sparkmetal Coif; Brutal Helm; Enchanted Thorium Helm; Helm of Heroism; Scarlet Phalanx; Out of Bounds; Theramore Marine Disguise|kit soldier toy
INV_Helmet_03|Green Iron Helm; Augmented Chain Helm; Brigandine Helm; Steel Plate Helm|champion's light platemail runic
INV_Helmet_04|Black Night Elf Helm; Demon Hunter Blindfold; Wolfshead Helm; Deathdealer's Helm|five thunders coif polar
INV_Helmet_05|Lieutenant Commander's Plate Helm; Lieutenant Commander's Lamellar Headguard; Field Marshal's Chain Helm; Field Marshal's Lamellar Faceguard|premier chevalier luminous scaled warlord's chainmail
INV_Helmet_06|Champion's Silk Hood; Doomcaller's Circlet; Enigma Circlet; Tiara of the Oracle|cowl commander's devourer genesis guise helm icebane lieutenant magus premier
INV_Helmet_07|Spiked Collar; PVP Cloth Helm Horde|
INV_Helmet_08|Compact Harvest Reaper Kit; Helm of Fire; Warlord's Silk Cowl; Molten Helm; Unholy Aura|premier dreadweave hood champion's felweave satin commander's crown festival lieutenant magus silken soulforge
INV_Helmet_09|Champion's Dragonhide Helm; Champion's Leather Headguard; Champion's Plate Headguard; Champion's Mail Helm|premier warlord's commander's field lieutenant marshal's warrior chain flatmail green headpiece kodohide linked linkmail mortarplate ringmail scalemail shadowhide wyrmhide dreamhide epic lunarhide protector wormhide
INV_Helmet_10|Heavy Mithril Helm; Ornate Mithril Helm; Wild Leather Helmet; Darkrune Helm|pathfinder
INV_Helmet_104|Conqueror's Helm|
INV_Helmet_11|Thick Leather Hat; Lordrec Helmet; Durability Hat|
INV_Helmet_12|Smooth Leather Helmet; Dragonslayer's Helm|
INV_Helmet_13|White Drakeskin Cap; Whitesoul Helm; Sanctified Leather Helm|
INV_Helmet_14|Dread Mage Hat|
INV_Helmet_15|Reinforced Leather Cap; Cap of Harmony; Comfortable Leather Hat; Hardened Leather Helm|headpiece crochet cryptstalker dreamwalker earthshatter redemption reservist's undercity
INV_Helmet_17|Spirit Hunter Headdress; Drakefire Headguard; Champion's Satin Cowl; Champion's Satin Hood|premier commander's lieutenant mooncloth silken
INV_Helmet_19|Sentinel's Guard; PVP Plate Helm Alliance; Krol'dok Speed|
INV_Helmet_20|Studded Hat; Tough Scorpid Helm; Heavy Scorpid Helm; Southsea Head Bucket|coif icy scale
INV_Helmet_21|Lieutenant Commander's Chain Helmet; Lieutenant Commander's Chain Helm; Premier Chainmail Helmet; Vitality|
INV_Helmet_22|Imperial Plate Helm; Dark Iron Helm|
INV_Helmet_23|Thorium Helm; Hardiness|
INV_Helmet_24|Helm of the Great Chief; Lieutenant Commander's Crown; Field Marshal's Coronet; Lieutenant Commander's Headguard|premier headdress beastmaster's coronal diadem silk voidcloth cap dreadweave latent mooncloth power
INV_Helmet_25|Barbaric Iron Helm; Goblin Mining Helmet|
INV_Helmet_27|Shadow Hood; Shadoweave Mask; Twilight Cultist Cowl; Feralheart Cowl|helm
INV_Helmet_28|Interlaced Cowl|
INV_Helmet_29|Azure Silk Hood; Admiral's Hat; Gamemaster Hood; Deathmist Mask|helm
INV_Helmet_30|Stormcloth Headband; Moonshadow Hood|
INV_Helmet_31|Enchanter's Cowl; Worn Fishing Hat; Shawn's Super Special Swami Hat|
INV_Helmet_33|Russet Hat; Embroidered Hat; Twill Cover|
INV_Helmet_34|Hooded Cowl; Felcloth Hood|
INV_Helmet_35|Mithril Coif|
INV_Helmet_36|Golden Scale Coif; Lionheart Helm|
INV_Helmet_39|Fire Hardened Coif; Double Mail Coif; Overlinked Coif|
INV_Helmet_40|Turtle Scale Helm|
INV_Helmet_41|Mask of Thero-shan; Lieutenant Commander's Dragonhide Shroud; Field Marshal's Dragonhide Helmet; Field Marshal's Leather Mask; Ninja Costume|premier cap rogue beasthide darkmantle green dreamhide emboldened epic head helm lunarhide seal
INV_Helmet_42|Lieutenant Commander's Leather Veil; Premier Leather Veil|
INV_Helmet_44|Craftsman's Monocle; Green Lens; Bloodvine Lens|
INV_Helmet_46|Pirate's Eye Patch; Scoutmaster's Eyepatch; Hallow's End Candy|
INV_Helmet_47|Flying Tiger Goggles; Shadow Goggles; Green Tinted Goggles; Goggles of Gem Hunting|spellpower xtreme bloodvine bright bronze catseye colored engineer's eye fire gnomish master narain's plus polished racer rose safety scrying speedy ultra
INV_Helmet_48|Embossed Leather Cloak; Hardened Cloak; Tribal Cloak; Handstitched Leather Cloak|
INV_Helmet_49|Gahz'ridian Detector; Deepdive Helmet; Goblin Rocket Helmet; Gnomish Mind Control Cap|
INV_Helmet_50|Bad Hat|
INV_Helmet_51|Zorbin's Water Resistant Hat; Don Rigoberto's Lost Hat|
INV_Helmet_53|Glacial Headdress|
INV_Helmet_56|Clayridge Helm; Phantomspeaker Mask|
INV_Helmet_58|Dreadnaught Helmet; Bonescythe Helmet; Bramblewood Helm|
INV_Helmet_59|Twilight Mine Light|
INV_Helmet_60|Goblin Construction Helmet; Explorers' League Mining Helmet|
INV_Helmet_63|Wizardweave Turban; Narain's Turban; Gnomish Turban of Psychic Might|
INV_Helmet_66|Bloodsail Admiral's Hat; Southsea Pirate Hat; Summon Blood Parrot|
INV_Helmet_67|Red Winter Hat|
INV_Helmet_68|Green Winter Hat|
INV_Helmet_72|Conqueror's Crown; Avenger's Crown|
INV_Helmet_73|Striker's Diadem; Stormcaller's Diadem|
INV_HELMET_99|Transmog UI Trim Head Item|
INV_HERBALISM_70_NightmareDreamleaf|Stranglevine|
INV_Hippogryph2Azsuna|Summon Hippogryph; Ride Hippogryph|
INV_HOLIDAY_BEERFEST_DARKIRON|Short Stout|
INV_Holiday_Christmas_Present_01|Green Ribboned Holiday Gift; Smokywood Pastures Special Gift; Carefully Wrapped Present; Smokywood Pastures Extra-Special Gift; Summon Helper; Festive Mystery Gift|box gaily gently red shaken ticking veil winter
INV_Holiday_Christmas_Present_02|Purple Ribboned Holiday Gift; Smokywood Pastures Sampler; The Friz Special; Darnassus Gift of Friendship; Festive Mystery Gift|
INV_Holiday_Christmas_Present_03|Blue Ribboned Holiday Gift; Green Helper Box; Summon Helper|
INV_Holiday_Christmas_Wrapping_01|Green Ribboned Wrapping Paper|
INV_Holiday_Christmas_Wrapping_02|Purple Ribboned Wrapping Paper|
INV_Holiday_Christmas_Wrapping_03|Blue Ribboned Wrapping Paper|
INV_Holiday_Summerfest_Petals|Fearful|
INV_Holiday_ToW_SpiceBandage|Acolyte's Note; Fury of the Land|
INV_Holiday_ToW_SpiceBowl|Exquisite Spices|
INV_Holiday_ToW_SpicePotion02|Pine Salve; Pine Nut Butter; Draught of the Sands|
INV_Holiday_ToW_SpicePotion03|Draught of the Sands|
INV_Hydrasbite|Hydra Shot|
INV_Icon_Feather01a|Forger's Quill; Store Quill; Forge Craftsman's Writ|
INV_Icon_Feather01b|Forge Artisan Writ|
INV_Icon_Feather01d|Forge Expert Writ|
INV_Icon_Feather01e|Forge Journeyman Writ|
INV_Icon_Feather03c|Hippogryph Down|
INV_Icon_Feather10d|Raani's Lucky Feather|
INV_Icon_wing03d|Torn Insect Wing|
INV_Icon_wing07a|Duskbat Wing Membrane|
INV_Icon_WingBroken05c|Mirrorscale's Wing|
INV_Imp3_Purple|Imps!!|
INV_Ingot_01|Silver Bar; White Punch Card; Yellow Punch Card; Red Punch Card|blue prismatic
INV_Ingot_02|Copper Bar|
INV_Ingot_03|Gold Bar; Transmute: Iron to Gold|
INV_Ingot_04|Lightforge Ingot; Silver Contact; Security DELTA Data Access Card|
INV_Ingot_05|Tin Bar|
INV_Ingot_06|Mithril Bar|
INV_Ingot_07|Thorium Bar|
INV_Ingot_08|Truesilver Bar|
INV_Ingot_Bronze|Bronze Bar|
INV_Ingot_Eternium|Enchanted Thorium Bar|
INV_INGOT_GHOSTIRON|Enchanted Silver Ingot|
INV_Ingot_Iron|Iron Bar; Khaz Modan Iron|
INV_Ingot_LivingSteel|Azerothium Bar|
INV_Ingot_Mithril|Forged Steel Bars; Dark Iron Bar; Anvilrage Armor|
INV_Ingot_Platinum|Krol'dok Moulding|
INV_Ingot_Steel|Steel Bar; Transmute: Mithril to Truesilver|
INV_Ingot_Thorium|Elementium Bar|
INV_Ingot_Titansteel_red|Tyr's Return|
INV_Inscription_ArmorScroll03|Silverwing Battle Hymn|
INV_Inscription_InkCerulean01|Cerulean Dye|
INV_Inscription_InkGreen01|Viridian Dye|
INV_Inscription_InkOrange01|Smuggler's Spice Blend|
INV_Inscription_InkPurple01|Zukk'ash Resin|
INV_Inscription_InkPurple02|Magenta Dye|
INV_Inscription_Modified_CraftingReagent03|Disease Ward - Fel Ash Experimentation Notes|
INV_Inscription_Modified_CraftingReagent04|Slime Ward - Fel Ash Experimentation Notes|
INV_Inscription_Modified_CraftingReagent06|Alchemy Ward - Fel Ash Experimentation Notes|
INV_Inscription_Modified_CraftingReagent07|Vessel Ward - Fel Ash Experimentation Notes; Dark Binding|
INV_Inscription_Papyrus|Singed Message; Farraki Papyrus; Shredded Parchment; Sandpaper|
INV_Inscription_Parchment|Engineering Exchange Ticket|
INV_Inscription_ParchmentVar01|Stoneshaper's Notes|
INV_Inscription_Pigment_Bug04|Weevil K. Neevil; Summon Weevil K. Neevil; Galestrider Chick|
INV_Inscription_Scroll|Basilisks: Should Petrification be Feared?|
INV_Inscription_TarotUndeath|Decay|
INV_Jewelcrafting_70_CutGem03_Blue|The Jewel of the Horizon|
INV_Jewelcrafting_70_SongCrystal|Radiant Power Crystal|
INV_Jewelcrafting_90_Reagent_Purple|Phasic Rend|
INV_Jewelcrafting_AzureOwl|Symbol of the Third Owl; Unsullied Owl Statuette; Twin Owl Aura|
INV_Jewelcrafting_AzureSerpent|By'zaali's Favor; Summon Child of By'zaali|
INV_Jewelcrafting_BlackPearlPanther|Moonstalker Fury; Blessing of Bethekk; Aspect of Arlokk|
INV_Jewelcrafting_CrimsonBoar|Profane Bulwark|
INV_Jewelcrafting_CrimsonSpinel_01|Fiery Crystal; Red Coalescence|
INV_Jewelcrafting_DelicateCopperWire|Frayed Wire; EZ-Thro Fireproof Fuse|
INV_Jewelcrafting_DragonsEye02|Deadwood Tribal Beads; Glowing Kaleidoscope; Rainbow Generator|
INV_Jewelcrafting_EmeraldHare|Dreamscape|
INV_Jewelcrafting_EmpyreanSapphire_01|Humongous Crystal; Moist Crystal; Blue Coalescence|
INV_Jewelcrafting_EmpyreanSapphire_02|Lethal Convergence|
INV_Jewelcrafting_Gem_01|Feralas Leycryst|
INV_Jewelcrafting_Gem_02|Flamestone Cluster|
INV_Jewelcrafting_Gem_03|Hinterlands Leycryst|
INV_Jewelcrafting_Gem_04|Blackrock Leycryst|
INV_Jewelcrafting_Gem_05|Eye of the Tempest; Azshara Leycryst; Summon Dark Blue Qiraji Battle Tank|
INV_Jewelcrafting_Gem_10|Corrupted Chillhowl Shard|
INV_Jewelcrafting_Gem_16|Imbued Essence of Fire|
INV_Jewelcrafting_Gem_17|Imbued Essence of Frost|
INV_Jewelcrafting_Gem_19|Summon Light Green Qiraji Battle Tank|
INV_Jewelcrafting_Gem_20|Summon Orange Qiraji Battle Tank|
INV_Jewelcrafting_Gem_23|Summon Twilight Qiraji Battle Tank|
INV_Jewelcrafting_Gem_24|Summon Light Blue Qiraji Battle Tank|
INV_JEWELCRAFTING_GEM_34|Torbernite|
INV_JEWELCRAFTING_GEM_42|Corrupted Sorrowful Shard|
INV_Jewelcrafting_GoldenOwl|Symbol of the First Owl; Twin Owl Reward|
INV_Jewelcrafting_IceDiamond_01|Pylon Fragment|
INV_Jewelcrafting_IceDiamond_02|Pylon Shard|
INV_Jewelcrafting_JadeOwl|Symbol of the Second Owl; Elunar Relic|
INV_Jewelcrafting_JadePanther|Corrupted Cat Figurine|
INV_Jewelcrafting_JadeSerpent|Heretic Idol; Statue Empowerment; Sunken Hex|
INV_Jewelcrafting_Lionseye_01|Splinter of Crystallized Light; Charged Crystal; Yellow Coalescence|
INV_Jewelcrafting_Lionseye_02|Shard of Crystallized Light|
INV_Jewelcrafting_Nightseye_01|Soul Vessel; Neverending Soul Vessel|
INV_Jewelcrafting_Nightseye_02|Amethyst Attunement|
INV_Jewelcrafting_NobleTopaz_01|Explorer's Soul|
INV_Jewelcrafting_Pyrestone_01|Cubic Draconia; Orange Coalescence|
INV_Jewelcrafting_SeasprayEmerald_01|Noxious Crystal; Green Coalescence|
INV_Jewelcrafting_SeasprayEmerald_02|Dream Emerald; Ysera's Tear|
INV_Jewelcrafting_ShadowsongAmethyst_01|Violet Coalescence|
INV_Jewelcrafting_ShadowSpirit_02|Glittering Dalaran Relic|
INV_jewelcrafting_taladitecrystal|Drained Crystal Fragment|
INV_Jewelry_Amulet_01|Elura's Medallion; Gni'kiv Medallion; Nekrum's Medallion; Ward of the Defiler; Force of Will|ascension seal clasp doomrigger's forged unforged
INV_Jewelry_Amulet_02|Glyph of Azora; Theramore Medal; Marshal Haggard's Badge; Amulet of Grol|cenarion reanimator's spirits tactical
INV_Jewelry_Amulet_03|Rolf and Malakai's Medallions; Thistlenettle's Badge; Hammertoe's Amulet; Kron's Amulet|neck warrior green medal pendant commendation epic heroic hunter's insignia jeweled mithril
INV_Jewelry_Amulet_04|Anaya's Pendant; Amulet of Sevine; Amulet of Union; Talisman of Binding Shard; Mathystral Amulet; Malignant Rotclaw Flesh|dawn fragment frost medallion touch
INV_Jewelry_Amulet_05|Bernice's Necklace; Bloodstone Pendant; Trelane's Phylactery; Tiara of the Deep|beads ogre choker enchanted fire harpy lord might mojo prayer sanctuary spirit timbermaw weathered whelpscale winterfall
INV_Jewelry_Amulet_06|Pendant of Shadow; Stromgarde Badge; Twilight Pendant; Twilight Cultist Medallion of Station|feardred's
INV_Jewelry_Amulet_07|Amulet of Allistarj; Voice Amplification Modulator; Arathi Basin Mark of Honor; Feardred's Cleansed Amulet; Burst of Knowledge; Prototype Recalibrator|
INV_Jewelry_FrostwolfTrinket_01|Frostwolf Insignia Rank 1|
INV_Jewelry_FrostwolfTrinket_02|Frostwolf Insignia Rank 3|
INV_Jewelry_FrostwolfTrinket_03|Frostwolf Insignia Rank 4|
INV_Jewelry_FrostwolfTrinket_04|Frostwolf Insignia Rank 5|
INV_Jewelry_FrostwolfTrinket_05|Frostwolf Insignia Rank 6|
INV_Jewelry_Necklace_01|Treshala's Pendant; Clarice's Pendant; Gnarlpine Necklace; Nature's Whisper|amulet confidence druidic erudite's hatescreech's restored roadwatcher's
INV_Jewelry_Necklace_02|Shattered Necklace; Fire Opal Necklace|
INV_Jewelry_Necklace_03|Ethereal Talisman; Dirt-caked Pendant; Dogran's Pendant; Tyranis' Pendant|amulet cerulean choker gnomeregan icy scorn's silver vermilion
INV_Jewelry_Necklace_04|Choker of the High Shaman; Abyssal War Beads; Offering to the Wind Spirit; Grimtotem Necklace; Assemble the Offering|
INV_Jewelry_Necklace_05|Bloodstone Amulet; Surena's Choker; Amulet of Vengeance|
INV_Jewelry_Necklace_06|Onyx Choker; Ferra's Collar; Amulet of Forgiveness|
INV_Jewelry_Necklace_07|Pendant of Myzrael; Malem Pendant; Mindburst Medallion; Frostwolf Advisor's Pendant|
INV_Jewelry_Necklace_08|Medallion of Faith; Opaline Medallion; Stormpike Sage's Pendant; Seal of the Expedition|essene's darkspear hope warding
INV_Jewelry_Necklace_09|Talisman of the Naga Lord; Troll Tribal Necklace; Cache of Mau'ari; Kodobone Necklace; Black Horn Necklace|pendant bear dirtwalker iceclaw onyxia tooth
INV_Jewelry_Necklace_10|Souvenir Sea Shell|
INV_Jewelry_Necklace_11|Taretha's Necklace; Hilary's Necklace; Sparkly Necklace; Blue-feathered Necklace; Prayer Beads Blessing; Call Sentinel|pendant crescent archlight corrupted darkmoon gleaming lunar replica riverglades scholarly talisman
INV_Jewelry_Necklace_12|Pendant of the Fallen Dragon; Mark of Cenarius; Amulet of Foul Warding; Family Heirloom; Amulet of Fowl Warding|
INV_Jewelry_Necklace_13|Sentinel's Medallion; Zandalarian Hero Badge; Zandalarian Hero Charm|
INV_Jewelry_Necklace_14|Amulet of the Darkmoon; Scout's Medallion; Mark of Remulos; Fury of the Forgotten Swarm|
INV_JEWELRY_NECKLACE_15|Stormpike Soldier's Pendant; Sunprism Pendant; Precious Medallion; Damaged Locket; Ruby-Encrusted Broach|giantstone
INV_Jewelry_Necklace_16|Frostwolf Legionnaire's Pendant; Orb of the Darkmoon; Cenarion Logistics Badge; Survivor's Amulet|frost's whisper
INV_Jewelry_Necklace_17|Prestor's Talisman of Connivery; Amulet of Shadow Shielding|
INV_Jewelry_Necklace_18|Master Dragonslayer's Medallion; Dragonheart Necklace|
INV_Jewelry_Necklace_19|Gurubashi Head Collection; Gri'lek's Charm of Might; Gri'lek's Charm of Valor; Renataki's Charm of Beasts|wushoolay's nature ogre spirits trickery warbeads
INV_Jewelry_Necklace_20|Angelista's Charm|
INV_Jewelry_Necklace_21|Alterac Valley Mark of Honor; Wavefront Necklace; Ysida's Locket; Partially Digested Collar|dogtags illegible
INV_Jewelry_Necklace_22|Drake Tooth Necklace; Denric's Dog Tags; Spiked Collar; Skywarden Pedant|
INV_Jewelry_Necklace_23|Strength of Mugamba; Heathen's Brand; The Eye of Zuldazar; Pebble of Kajaro|enchanted hexed kelp kezan's maelstrom's pendant seas shadow south taint talisman tendril vision voodress zandalarian
INV_Jewelry_Necklace_24|Strength of Mugamba; Heathen's Brand; The Eye of Zuldazar; Pebble of Kajaro|enchanted kelp kezan's maelstrom's seas shadow south taint talisman tendril vision voodress zandalarian
INV_Jewelry_Necklace_25|Strength of Mugamba; Heathen's Brand; The Eye of Zuldazar; Pebble of Kajaro|enchanted kelp kezan's maelstrom's seas shadow south taint talisman tendril vision voodress zandalarian
INV_Jewelry_Necklace_26|Rage of Mugamba; Hero's Brand; The All-Seeing Eye of Zuldazar; Jewel of Kajaro|talisman enchanted kazdor kelp kezan's maelstrom's mastery modified pristine seas shadow south taint unmarred unstoppable vision voodress wrath zandalarian
INV_Jewelry_Necklace_27|Lord Valthalak's Amulet|
INV_Jewelry_Necklace_27Naxxramas|Gluth's Missing Collar|
INV_Jewelry_Necklace_28|Top Piece of Lord Valthalak's Amulet|
INV_Jewelry_Necklace_28Naxxramas|Pendant of Forgotten Names; Stormrage's Talisman of Seething|
INV_Jewelry_Necklace_29|Right Piece of Lord Valthalak's Amulet|
INV_Jewelry_Necklace_29Naxxramas|Malice Stone Pendant; Sadist's Collar; Gem of Trapped Innocents|
INV_Jewelry_Necklace_30|Left Piece of Lord Valthalak's Amulet|
INV_Jewelry_Necklace_30Naxxramas|Necklace of Necropsy; Life Channeling Necklace|
INV_Jewelry_Necklace_31|Windshaper Pendant|
INV_Jewelry_Necklace_32|High Order Pendant|
INV_Jewelry_Necklace_33|Witchmother Arysa's Amulet|
INV_Jewelry_Necklace_35|Monogrammed Silver Hair Clip|
INV_Jewelry_Necklace_37|Marshal Ryan's Crest; Bloodied Insignia|
INV_Jewelry_Necklace_39|Bloody Commendation|
INV_Jewelry_Necklace_42|Windmistress Gaedress' Amulet|
INV_Jewelry_Necklace_48|Amulet of Gol'gere|
INV_Jewelry_Necklace_53|Creepy Dalaran Relic|
INV_Jewelry_Necklace_AhnQiraj_01|Amulet of Vek'nilash; Pendant of the Qiraji Guardian|
INV_Jewelry_Necklace_AhnQiraj_02|Barbed Choker; Amulet of the Fallen God|
INV_Jewelry_Necklace_AhnQiraj_03|Charm of the Shifting Sands; Choker of the Shifting Sands; Pendant of the Shifting Sands; Amulet of the Shifting Sands|
INV_Jewelry_Necklace_AhnQiraj_04|Necklace of Purity; Mark of C'Thun|
INV_Jewelry_Necklace_ZulGurub_02|Forlorn Necklace|
INV_Jewelry_Ring_01|Ring of Pure Silver; Ring of Forlorn Spirits; Mistmantle Family Ring; Bounty Hunter's Ring; Duskwood Rings - Give Rune|band awareness cutthroat's engraved knucklebound resolution sacristan signet thimble
INV_Jewelry_Ring_02|Alterac Signet Ring; Chucky's Huge Ring; Harpy Lieutenant Ring; Ring of Calm|alliance apology field giant's horn loop plate pvp pyrewood researcher's sea toe wrist
INV_Jewelry_Ring_03|Brass Collar; Overseer's Ring; Sarah's Ring; The Collector's Ring; The Power of Friendship|band wedding bracelet gold boulderheart brilliant claw dalson deliah's desolate determined engraved family harpy joseph's multicolored nose poobah's prospector's signet subtlety unbestowed undercity vorrel's
INV_Jewelry_Ring_04|Scarlet Insignia Ring; Seafire Band; Burning Obsidian Band; Stone of Pierce|backus bloodsport brownell flame goodman kurtz lapidis mindtear seared signet
INV_Jewelry_Ring_05|Seal of Wrynn; Jaina's Signet Ring; Cubic Zirconia Ring; Jer'kai's Signet Ring|rogue green band brute epic slayer
INV_Jewelry_Ring_06|Grell Earring; Sha'ni's Ring; Gold Pirate Earring; Depleted Ritual Band|
INV_Jewelry_Ring_07|Tranquil Ring; Coral Band; Miniscule Diamond Ring; Ivory Band|avala's binding earring hoop quick strike
INV_Jewelry_Ring_08|Ladimore Heirloom Ring; Swamp Ring; Ring of Ruin|
INV_Jewelry_Ring_09|Band of Allegiance; Necromantic Band; Initiate's Signet of Brilliance; Tracker's Signet of Brilliance|warden's watcher's
INV_Jewelry_Ring_10|Coldwater Ring; Ring of Zoram; Flawless Diamond Solitaire; Cerulean Ring|band signet vigilance gnomeregan great initiate's loop protector's tidal tortoise tracker's vermilion warden's watcher's
INV_Jewelry_Ring_11|Prismstone Ring; Ring of Fortitude; Band of Cenarius; Ring of Nature's Cycles|resolve signet initiate's tracker's warden's watcher's
INV_Jewelry_Ring_118|Ancient Heirloom; Arcane Marker|
INV_Jewelry_Ring_12|Viridian Band; Sacred Band; Mood Ring; Seedtime Hoop|curl life pinky smotts'
INV_Jewelry_Ring_13|Minor Channeling Ring; Ironforge Memorial Ring; Lonetree's Circle; Fury Ring|restored
INV_Jewelry_Ring_14|Defias Mage Ring; Quicksilver Ring; Sha'ni's Nose-Ring; Heavy Dark Iron Ring|loop philanthropist's ponderous scavenger's
inv_jewelry_ring_146|Olgra's Adornments|
INV_Jewelry_Ring_15|Ring of the Shadow; Voodoo Band; Ring of Scorn; Onyx Ring|aristocrat choking dark etched iron rune signet vyral's
INV_Jewelry_Ring_16|Band of the Wraith; 90 Epic Frost Ring; 90 Green Frost Ring; Jereman's Bauble|
INV_Jewelry_Ring_17|Twilight Cultist Ring of Lordship|
INV_Jewelry_Ring_18|Band of Earthen Wrath|
INV_Jewelry_Ring_19|Ring of Living Stone; Band of Earthen Might|
INV_Jewelry_Ring_20|Ring of Entropy; Advisor's Ring; Insurgent's Band|
INV_Jewelry_Ring_21|Glowing Crystal Ring; Legionnaire's Band|
INV_Jewelry_Ring_22|Inventor's League Ring; Ring of the Fallen Soldier; Thomas's Ring; Refunded Ring; Nightskulker|
INV_Jewelry_Ring_23|90 Epic Frost Bindings; 90 Green Frost Bindings; Elemental Focus Band; Sorcerer's Bindings|bangle highfeather renegotiated tarnished wrists
INV_Jewelry_Ring_24|Band of Dark Dominion; Ukko's Ring of Darkness; Channeler's Ring|
INV_Jewelry_Ring_25|Red Moro'gai Gem; Blue Moro'gai Gem; Green Moro'gai Gem; Black Moro'gai Gem|ferocity signet bloodmaster's gold initiate's tracker's warden's watcher's white
INV_Jewelry_Ring_26|Ring of Protection; 90 Epic Warrior Ring; 90 Green Warrior Ring; Stormwind Intelligence Seal|loop sacrifice
INV_Jewelry_Ring_27|Trader's Ring; Dragonslayer's Signet; Band of the Cultist; Sawyer Family Seal|
INV_Jewelry_Ring_28|Ocean's Breeze; Lorekeeper's Ring; Theramore Signet; Militant's Band|darkspear
INV_Jewelry_Ring_30|Royal Seal of Alexis|
INV_Jewelry_Ring_31|The Rock; Engrave Ring - Sword Specialization; Engrave Ring - Axe Specialization; Engrave Ring - Mace Specialization|weapon arcane combat dagger defense feral fire fist frost healing holy meditation nature pole ranged shadow
INV_Jewelry_Ring_33|Ring of the Dawn; Band of Piety; Shen'dorei Signet|
INV_Jewelry_Ring_34|Darkmoon Ring; Band of Forced Concentration; Don Rodrigo's Band; Ritssyn's Ring of Chaos|
INV_Jewelry_Ring_35|Deep Rooted Ring; Don Julio's Band; Band of Icy Depths; Ramaladni's Icy Grasp|fate hailstone ramaladni
INV_Jewelry_Ring_36|Band of Sulfuras; Abyssal Signet|
INV_Jewelry_Ring_37|Emerald Circle; Circle of Applied Force; Malfurion's Signet Ring|
INV_Jewelry_Ring_38|Ring of Spell Power; Ring of the Unliving; Gold Ring|
INV_Jewelry_Ring_39|Cauterizing Band; Loop of Lingering Echoes|
INV_Jewelry_Ring_40|Archimtiros' Ring of Reckoning; Wrath of Cenarius; Signet Ring of the Bronze Dragonflight|
INV_Jewelry_Ring_41|Master Dragonslayer's Ring; Might of Cenarius|
INV_Jewelry_Ring_42|Pure Elementium Band; Disengagement Ring; Oath of Protection|
INV_Jewelry_Ring_43|Ring of Blackrock; Scarlet Lieutenant Signet Ring|
INV_Jewelry_Ring_45|Glyph of the Void|
INV_Jewelry_Ring_46|Zandalar Signet of Mojo|
INV_Jewelry_Ring_48Naxxramas|Seal of the Damned; Band of Unnatural Forces; Ring of the Eternal Flame|
INV_Jewelry_Ring_49Naxxramas|Band of Reanimation|
INV_Jewelry_Ring_50Naxxramas|Band of Unanswered Prayers; Signet of the Fallen Defender|
INV_Jewelry_Ring_51Naxxramas|Ring of the Dreadnaught; Bonescythe Ring; Ring of Faith; Frostfire Ring|cryptstalker dreamwalker earthshatterer plagueheart redemption
INV_Jewelry_Ring_52Naxxramas|Ring of Spiritual Fervor|
INV_Jewelry_Ring_53Naxxramas|Band of the Inevitable|
INV_Jewelry_Ring_60|Blessed Band of Light|
INV_Jewelry_Ring_61|Infernal Chain Link|
INV_Jewelry_Ring_AhnQiraj_01|Ring of Emperor Vek'lor; Ring of the Martyr; Ring of the Qiraji Fury|
INV_Jewelry_Ring_AhnQiraj_02|Ring of the Fallen God; Glyph of Darkness|
INV_Jewelry_Ring_AhnQiraj_03|Ring of Eternal Justice; Ring of the Gathering Storm; Signet of the Unseen Path; Band of Veiled Shadows|infinite life names secrets unending unspoken vaulted wisdom
INV_Jewelry_Ring_AhnQiraj_04|Ring of Fury; Angelista's Touch; Ring of Swarming Thought|
INV_Jewelry_Ring_AhnQiraj_05|Ring of the Desert Winds; Ring of the Devoured|
INV_Jewelry_Ring_AhnQiraj_06|Ring of the Godslayer|
INV_Jewelry_StormPikeTrinket_01|Stormpike Insignia Rank 1|
INV_Jewelry_StormPikeTrinket_02|Stormpike Insignia Rank 3|
INV_Jewelry_StormPikeTrinket_03|Stormpike Insignia Rank 4|
INV_Jewelry_StormPikeTrinket_04|Stormpike Insignia Rank 5|
INV_Jewelry_StormPikeTrinket_05|Stormpike Insignia Rank 6|
INV_Jewelry_Talisman_01|Relic of Righteousness; Rune of Opening; Sigil of Trollbane; Burning Charm; Enchant: Fiery Blaze; Hand of Justice|medallion blade blazefury enchantment fireproof orb ravenholdt razorflank's seal
INV_Jewelry_Talisman_02|Relic of Truth; Sigil of Ignaeus; Thundering Charm; Glimmering Mithril Insignia; Fearless|
INV_Jewelry_Talisman_03|Mageroyal; Red Rose; Black Rose; Bouquet of Black Roses; Rose's Thorn; Mysticbloom Seed|forever lovely
INV_Jewelry_Talisman_04|Shadowhide Pendant; Faded Shadowhide Pendant; Symbol of Ragnaros; Talisman of Corruption|frostwolf lieutenant's medal
INV_Jewelry_Talisman_05|Glowing Shadowhide Pendant; Relic of the Ancients; Rune-inscribed Pendant; Dalaran Pendant; Hand of Injustice; Heartstrike; Nullify|abyssal arathor charm crest cresting dawn defiler's guarded mark necklace nullifying strength syndicate ward will
INV_Jewelry_Talisman_06|Ankh of Resurrection; Hallowed Relic Charm; Symbol of Life; Gahz'ridian Ornament; Second Wind; Surging Mana; Nature's Bounty|healing insight lichbane adrenaline arcane badge blackrock cenarion combat farmers' frostwolf lesser medal medallion mementos rejuvenation rush soldier's sudden tigerblood touch wave worgenbane
INV_Jewelry_Talisman_07|Argent Dawn Commission; Theradric Crystal Carving; Mark of Resolution; 90 Epic Rogue Neck; Seal of the Dawn; Rune of the Dawn|green
INV_Jewelry_Talisman_08|Argent Dawn Valor Token; Celebrian Diamond; 90 Epic Frost Neck; 90 Green Frost Neck; Mark of the Chosen; Eye of the Beast|authorization deputization mission ashenvale duskwood feralas hinterlands iii vii viii xii xiii xiv xvi xvii xviii
INV_Jewelry_Talisman_09|Good Luck Half-Charm; Half Pendant of Aquatic Endurance; Ancient Memento; Thaelemaches' Talisman; Bastion of Tyranny; Demonbane; Draconic Infused Emblem|
INV_Jewelry_Talisman_10|Good Luck Other-Half-Charm; Half Pendant of Aquatic Agility; Silverwing Talisman of Merit; Silverwing Sentinel Charm; Royal Mandate; Royal Seal of Eldre'Thalas|
INV_Jewelry_Talisman_11|Good Luck Charm; Felstone Good Luck Charm; Pendant of the Sea Lion; Drakefire Amulet|dull
INV_Jewelry_Talisman_12|Corruptor's Scourgestone; Frostwolf Commander's Medal|
INV_Jewelry_Talisman_13|Invader's Scourgestone; Hand of Reborn Justice|
INV_Jewelry_Talisman_14|Minion's Scourgestone; Troll Charm; Unidentified Artifact; Powerless Artifact; Eidolon Ward|
INV_Jewelry_Talisman_15|Charged Voidcore|
INV_Jewelry_Trinket_02|Echoes of Betrayal|
INV_Jewelry_Trinket_05|Fel-Touched Flower|
INV_Jewelry_Trinket_06|Spectral Fangs|
INV_Jewelry_TrinketPVP_01|Insignia of the Alliance; Greater Insignia of the Alliance|
INV_Jewelry_TrinketPVP_02|Insignia of the Horde; Greater Insignia of the Horde|
INV_Knife_1h__DraenorGuard_B_02_Horde|Orcish Dagger|
INV_Knife_1H_Dagger_A_05|Windshaper Ritual Dagger|
INV_Knife_1H_Newplayer_A_02|Marek's Croc-Hunting Knife|
INV_Knife_1H_Skybornec60_B_01|Quickblade's Dagger|
INV_Larva2_Gray|Dying Throes|
INV_Leatherworking_90_LeatherHide|Pristine Hide; Crudely Fashioned Report|
INV_Leatherworking_90_Sinew|Sinew Thread|
INV_Legion_Faction_DreamWeavers|Dreamless Waking|
INV_Letter_01|Furen's Notes; Jordan's Weapon Notes; Stormwind Pledge Collection; A Careworn Note|trevan's
INV_Letter_02|Senir's Report; Scarlet Crusade Documents; Johaan's Findings; Renferrel's Findings|sealed note collection elling envelope howin's ironforge jorgen korran's missive pledge
INV_Letter_03|A Stack of Letters; Metzen's Letters and Notes; Bundle of Cards; Massive Pile of Forms; Sign Form|completed material reading wrapped
INV_Letter_04|The State of Lakeshire; Solomon's Plea to Westfall; Solomon's Plea to Darkshire; Ebonlocke's Response to Solomon; Return to Sender|assignment brief mission dossier followup combat logistics tactical ashenvale balloo's bolvar card collection commendation darnassus duskwood elegant elissa engineer farholde feralas gnome hinterlands hive'ashi hive'regal hive'zora membership order pledge sara
INV_Letter_05|The General's Response; Shaw's Report; Report on the Defias Brotherhood; Farren's Report|balthule collection convergence dimensional essays keeper khadgar's maggran's onin's orgrimmar pledge pratt's reserve rolls sealed vimes's
INV_Letter_06|Parcel of Cards|
INV_Letter_07|Musty Parchment; Brann Bronzebeard's Lost Letter; Discreet Envelope|
INV_Letter_08|An Undelivered Letter; Magatha's Note; Andron's Note; Jes'rimon's Note|brann bronzebeard's front lost xylem's
INV_Letter_09|Venture Co. Letters; Stack of Cards|
INV_Letter_10|Stoutmantle's Response to Solomon; Seahorn's Sealed Letter; Defias Docket; A Bloodstained Envelope|report bundle coast gnoll savage southern watch
INV_Letter_11|Captain's Documents; Package of Cards|
INV_Letter_12|A Mysterious Message; Belgrom's Sealed Note; Sealed Note to Watcher Backus; Laird's Response|update warsong list bluff brock's collection jorin's outrider pledge runner scout thunder
INV_Letter_13|Miners' Union Card; Grelin's Report; Deathstalker Report; Carefully Folded Note|sealed request advisor ag'tor aonda's archmage belgrum bijou's company crumpled delgren envelope goblin gretchen's helendis hot jangdor's jin'zil lewis' love magister malin meridith's message missive mountaineer order podrig's postage preposterously
INV_Letter_14|Sealed Folder; Venture Co. Documents|
INV_Letter_15|A Dusty Unsent Letter; Wiley's Note; A Letter to Grelin Whitebeard; Letter to the City Architect; Recently Returned|incursions mission nightmare ashenvale duskwood feralas hinterlands orders iii vii viii xii xiii xiv xvi xvii xviii blood envelope missive musty report stained torn admiral aged alpha benedict's beta bloodsail
INV_Letter_16|Syndicate Missive; Darthalia's Sealed Commendation; Zamah's Note; Musty Note; Deathstone Powers|script attack cards crusade dark defias faranell's iron ledger magical nondescript parcel plans scarlet sheaf
INV_Letter_17|Recruitment Letter; Signed Recruitment Letter; Note from Neeru; Guild Charter; VIP Haute Club Membership|command orders card twilight advisor assassination battle blackhand's collection darthalia's drakkisath's engineer general goblin goretooth's instructions missive nazgrel's pledge undercity warchief's warlord
INV_Letter_18|Battered Zeppelin Parcel|
INV_Letter_20|A Blood Spattered Letter; Advisor Emerson's Instructions|
INV_Letter_22|List of Components|
INV_Mace22|Timbermaw Offering of Peace; Hammer of the Gathering Storm; Mace of Unending Life; Gavel of Infinite Wisdom|false prophet scepter
INV_Mace_01|Flail; Solid Metal Club; Studded Blackjack; Copper Mace; One-Handed Maces; Weaponmaster; Hack and Slash|billy bludgeon blunting bookmaker's broken clout clubbed foot heavy large maury's obsidian scepter skullthumper spiked stinging war worn
INV_Mace_02|Giant Mace; Beatstick; Serenity; Stun; Stun 1% for 1 sec; Earthshaker|benevolence crusher disorientation fish halberd jeklik's smiting summoning terminator
INV_Mace_03|Worn Mace; Ornamental Mace; Uthil's Cudgel|
INV_Mace_04|Bonecracker; A Wooden Leg; Two-Handed Maces; Forsaken Skill: Maces|
INV_Mace_05|Tok'kar's Murloc Basher|
INV_Mace_06|Large Club; Bonegrinding Pestle|
INV_Mace_07|Flanged Mace; Rock Mace; Orc Crusher; Grave Scepter|barkskin
INV_Mace_08|Bronze Mace; Heavy Bronze Mace; Royal Scepter; Solid Copper Club|
INV_Mace_09|Glacial Stone; High Warlord's Destroyer; Premier High Warlord's Destroyer|
INV_Mace_10|Bludgeoning Cudgel; Club; Splintered Board; Deadman Club|cosh giant noboru's plank primitive spiked valley wooden
INV_Mace_107|Polished Truesilver Gears; Whirring Dalaran Relic|
INV_Mace_11|Truncheon; Stone Club; Wooden Stock; Heavy Stock|blackjack cudgel foreman's furbolg hardwood medicine totem
INV_Mace_12|Morning Star; Umbral Mace; Thun'grim's Mace; Agamand Family Mace; Smite's Hammer|
INV_Mace_13|Grand Marshal's Punisher; Premier Grand Marshal's Punisher|
INV_Mace_14||
INV_Mace_15|Thornroot Club; Big Black Mace; Bloodmaw's Basher; Executor's Motivator; Motivated|
INV_Mace_16||
INV_Mace_1H_Blacksmithing_B_01_Black|Master Forge|
INV_Mace_1H_Doomhammer||
INV_Mace_1h_PanStart_A_01|Flutterfly Swatter|
INV_Mace_1H_RaidHyjalc60_D_01|Greenhammer|
INV_Mace_1H_Skybornec60_B_01||
INV_Mace_1H_Stratholme_D_02|Skeletal Hitching Post; Shadow Cleave; Shadow Spark|
INV_Mace_20|Hammer of Bestial Fury|
INV_Mace_24|Blessed Qiraji War Hammer|
INV_Mace_25|Might of Menethil|
INV_Mace_2H_Blacksmithing_03|Heavy Dalaran Relic|
INV_Mace_2H_RaidBarrowc60_D_01|Light in the Dark|
INV_Mace_2H_Skybornec60_B_01|Honed Greathammer|
INV_Mace_39|Lightfist Flurry|
INV_MACE_42|Rage of the Storm|
INV_Mace_56|Spire of Sacrifice|
INV_Mace_60|Caladboulder|
INV_MagicalFishPet|Fish Bowl; Camping|
INV_MagicalOwlbearBaby_black|Head of Urs'anah|
INV_MaldraxxusSlime|Excitable Slime; Fraxinus the Younger|
INV_MaldraxxusSlime_Green|Summon Tears; Summon Corrupted Tear|
INV_MaldraxxusSlime_Purple|Summon Corrupted Tear; Summon Tears|
INV_Mask_01|Severed Harpy Head; Deceived|
INV_Mask_02|Jadefire Felbind; Fel-Powered Artifact|
INV_Mechagon_SpareParts|Lil' Smoky; Collie's Scraps|
INV_MineSpider2_Blood|Dreadful Pierce; Life Mate|
INV_MineSpider2_Steel|Life Mate|
INV_MineSpider2_Violet|Spiderling; Decaying Spirit|
INV_MineSpider2_WetLands|Spider Form; Thunder Lizard Form|
INV_Misc_1H_BlacksmithChisel_A_01|Jewelcrafting Chisel|
INV_Misc_1H_Book_Priest_A_01|Cassandra's Tome|
INV_Misc_1h_bucket_c_01|Skum's Bucket|
INV_Misc_1h_LumberAxe_A_01|Hurley's Felling Axe|
INV_Misc_2H_Arathor_GardenShovel_B_02|Treasure Trowel 3000; Dig|
INV_Misc_2H_DraenorFishingPole_A_01|Fishing Rack|
INV_Misc_AhnQirajTrinket_01|Petrified Scarab; Burrow Beetle Bits; Theka's Last Breath|
INV_Misc_AhnQirajTrinket_02|Fetish of Chitinous Spikes; Crypt Fiend Parts; Makrura Leg; Glyph of Madness|
INV_Misc_AhnQirajTrinket_03|Fetish of the Sand Reaver; Emblem of Blood Magic; Essence of C'Thun|
INV_Misc_AhnQirajTrinket_04|Badge of the Swarmguard; Shard of the Fallen Star; Staff Head of Atiesh; Explosive Runeshard; Obsidian Insight|
INV_Misc_AhnQirajTrinket_05|Vanquished Tentacle of C'Thun; Tentacle Call; Survivor of the Old God; Touch of Madness|chaos glyph
INV_Misc_AhnQirajTrinket_06|Scarab Brooch; Persistent Shield|
INV_Misc_Ammo_Arrow_05|Holy Arrow|
INV_Misc_Ammo_Bullet_01|Flash Bundle; Bag of Marbles; Small Ammo Pouch; Hunting Ammo Sack; Gas Bomb|shot bandolier gnoll leather medium skin
INV_Misc_Ammo_Gunpowder_01|Strong Flux; Sodium Nitrate; Defias Gunpowder; Blinding Powder; Powerful Smelling Salts|blasting dense deterioration dust
INV_Misc_Ammo_Gunpowder_02|Smelling Salts; Weak Flux; Powerful Smelling Salts; Blinding Powder|
INV_Misc_ancient_mana|Tear of Mennar; Coalesced Mana Crystal; Mana Eruption; Mana Coalescence|
INV_Misc_Apexis_Crystal|Greater Moonstone; Pristine Fel-Slime Crystal; Consuming Fel Energies|
INV_Misc_Apexis_Shard|Spent Voidcore|
Inv_misc_archaeology_TrollGolem|Ancient Gurubashi Idol|
INV_Misc_Archstone_01|Charged Stone; Grounded; Soothed|
INV_Misc_ArmorKit_01|Iron Shield Spike; Bulky Protective Ironweave|
INV_Misc_ArmorKit_02|Mithril Shield Spike; Fingerbreaker Stamp|
INV_Misc_ArmorKit_03|Mithril Insignia; Syndicate Emblem; Arena Grand Master|
INV_Misc_ArmorKit_04|SI:7 Insignia (Fredo); SI:7 Insignia (Turyen); SI:7 Insignia (Rutger); Arena Grand Master|fractured
INV_Misc_ArmorKit_05|Core Armor Kit|
INV_Misc_ArmorKit_06|Lucky Charm; Chambermaid Pillaclencher's Pillow; Ancient Armor Fragment|
INV_Misc_ArmorKit_07|Thick Armor Kit; Mystic Thick Armor Kit; Forceful Thick Armor Kit|
INV_Misc_ArmorKit_08|Signet of Expertise; Zandalar Signet of Might|
INV_Misc_ArmorKit_09|Rugged Armor Kit; Mystic Rugged Armor Kit; Forceful Rugged Armor Kit; Fury of Blackhand; Blackhand's Breadth|
INV_Misc_ArmorKit_10|Styleen's Impeding Scarab|
INV_Misc_ArmorKit_11|Zulian Coin|
INV_Misc_ArmorKit_12|Iron Buckle|
INV_Misc_ArmorKit_14|Amulet of Draconic Subversion; Arena Master|
INV_Misc_ArmorKit_15|Medium Armor Kit; Mystic Medium Armor Kit; Forceful Medium Armor Kit|
INV_Misc_ArmorKit_16|Heavy Armor Kit; Mystic Heavy Armor Kit; Forceful Heavy Armor Kit|
INV_Misc_ArmorKit_17|Light Armor Kit; Empty Wallet; Dark Iron Pillow; Leatherworking; Journeyman Leatherworking; Apprentice Leatherworking|artisan crafting expert reinforce
INV_Misc_ArmorKit_18|Evonice's Landin' Pilla; Soft Landin'|
INV_Misc_ArmorKit_20|Thorium Shield Spike; Insignia of the Black Guard; Dark Iron Scraps|
INV_MISC_ASHENPIGMENT|Ash of Asharell|
INV_Misc_Bag_01|Miners' Gear; Gnoll Hide Sack; Linen Bag; Ukor's Burden|reagent satchel barkskin book bottomless bundle containers empty hay mageweave mooncloth ooze runecloth silk smokywood
INV_Misc_Bag_02|Red Leather Bag; Red Linen Bag; Treat for Snufflesnout|
INV_Misc_Bag_03|Sida's Bag; Green Leather Bag; Blackmaw Pouch|
INV_Misc_Bag_04|Minor Darkmoon Prize; Acolyte's Knapsack|
INV_Misc_Bag_05|Blue Leather Bag; Murloc Skin Bag; Tazan's Satchel; Canvas Latchbag|bombs copper
INV_Misc_Bag_06|White Leather Bag; Shipwright's Satchel; Zarla's Snack Pouch|
INV_Misc_Bag_07|20-slot Bag; Package for Stormpike; Librarian's Satchel; Small Silk Pack|level supplies gear cloth enchanting herbalism leather mail mining skinning feed plate bundle hides lost mementos parcel stolen ukor's undelivered
INV_Misc_Bag_07_Black|Deviate Hide Pack; Supplies for Sven; Journeyman's Backpack; Black Silk Pack|satchel bombs coins courier's dark darkmoon iron kovic's lesser pouch prize silver slaughter stratholme trader's trading
INV_Misc_Bag_07_Blue|Satchel of Cursed Mementos|
INV_Misc_Bag_07_Green|Green Silk Pack; Level 23 Hunter Supplies|
INV_Misc_Bag_07_Red|Large Knapsack; Galvinquam's Belongings|
inv_misc_bag_08|Thurman's Sewing Kit; Bag of Water Elemental Bracers; Traveler's Backpack; Witherbark Medicine Pouch|satchel danitha's grayson's grimtotem karnitol's lord potions
INV_MISC_BAG_09|Small Brown Pouch; Brown Leather Satchel; Heavy Leather Ammo Pouch; Survival Supplies|restored apprentice's coins skinning
INV_Misc_Bag_09_Black|Agmond's Belt Pouch; Small Black Pouch; Covert Ops Pack; Thick Leather Ammo Pouch|fanny apprentice's bombs bronze dark dingy iron journeyman mining satchel scorched soul supplies torwa's
INV_Misc_Bag_09_Blue|Small Blue Pouch; Bandolier of the Night Watch; Anthion's Pouch; Pack of Expert Supplies|
INV_Misc_Bag_09_Green|Small Green Pouch; Pack of Apprentice Supplies; Apprentice's Herb Pouch|
INV_Misc_Bag_09_Red|Small Red Pouch; Pack of Artisan Supplies|
INV_Misc_Bag_10|Captain Sander's Booty Bag; Sack of Murloc Heads; Woolen Bag; Heavy Brown Bag; Release Tomb Dust|coins bundle coin gems goods large leather purse small stolen supplies ahanu's books corrupted fat freewind handmade hefty hide huge kidnapper's kodo lightforge mangled medicine moneybag otherworldly picture pouch relic
INV_Misc_Bag_10_Black|Large Rucksack; Alaric's Remains; Rendered Spores; Wizards' Reagents|aransas' bombs buccaneer's bundle captain coin curmudgeon's dusty gems gray hidden iron mageweave otherworldly payoff pouch reward sack satchel treasure uniform
INV_MISC_BAG_10_BLUE|Large Blue Sack; Gunnysack of the Night Watch; Ambassador's Satchel; Wizbang's Gunnysack|bread bulging coin gems homemade purse saber soft
INV_Misc_Bag_10_Green|Raptor Skin Pouch; Ooze-covered Bag; Green Woolen Bag; Large Green Sack|big gems gold hunting ingredients satchel scum slimy smorc
INV_Misc_Bag_10_Red|Large Red Sack; Red Woolen Bag; Red Mageweave Bag; Sack of Gems|
INV_Misc_Bag_11|Troll-hide Bag; Bundle of Atal'ai Artifacts; Reagent Pouch; Furbolg Medicine Pouch; Pick Pocket; THIEF!|boar holiday meat sack shadowtooth spices spoils treat
INV_Misc_Bag_12|Necklace and Gem Salvage; Neeru's Herb Pouch; Kum'isha's Junk; Noggle's Satchel; Arena Fatigue|sack bauble big dust fish goods level mux's offering oozing quality reindeer spidersilk spoils supplies tradeskill voodoo
INV_Misc_Bag_13|Demon Hide Sack; Demon Kissed Sack; Bottomless Bag; Grom's Tribute|d'sak's big diplomatic sacktastic satchel scarab small
INV_Misc_Bag_14|Eridan's Supplies; Mooncloth Bag; Uther's Tribute; Panther Hide Sack|shen'dar stolen suspicious
INV_Misc_Bag_15|Krastinov's Bag of Horrors; Saria's Knapsack|
INV_Misc_Bag_16|Sealed Azure Bag|
INV_Misc_Bag_17|Thawpelt Sack; Thaurissan Family Jewels; Bag of Gold; Snowman Kit; Summon Snowman|colossal loot supply
INV_Misc_Bag_18|Evergreen Pouch; Magic Pumpkin Seeds; Hyjal Postal Satchel; Tree Sprouting Kit; Bountiful Harvest|
INV_Misc_Bag_19|Explorer's Knapsack; Bijou's Belongings; Runecloth Bag; Satchel of Cards|leather light reagent smoking
INV_Misc_Bag_20|A Small Pack; Cenarion Circle Cache; Decoded True Believer Clippings; Ysida's Satchel|entomology kit starter
INV_Misc_Bag_21|Greater Darkmoon Prize; Bag of Spoils; Spidersilk Pouch|
INV_Misc_Bag_22|Onyxia Hide Backpack; Narain's Special Kit; Crusader's Knapsack; Mus'hale's Stolen Supplies|
INV_Misc_Bag_24_Netherweave_Imbued|Warden's Enchanting Bag|
INV_Misc_Bag_26_Spellfire|Leather-Reinforced Runecloth Bag; Crimson Dawnwoven Bag|
INV_Misc_Bag_27|Sachet of Spirit Powder|
INV_Misc_Bag_30|Linen Reagent Bag; Woolen Reagent Bag|
INV_Misc_Bag_31|Undermine Satchel|
INV_Misc_Bag_32||
INV_Misc_Bag_BigBagofEnchantments|Big Bag of Enchantment; Cozy Sleeping Bag; Well-Rested Tracking Aura; Unroll Bag; Resting|
INV_Misc_Bag_CenarionHerbBag|Cenarion Herb Bag|
INV_Misc_Bag_CoreFelclothBag|Core Felcloth Bag; Violet Satchel; Felblood Soul Bag|
INV_Misc_Bag_EnchantedMageweave|Enchanted Mageweave Pouch|
INV_Misc_Bag_EnchantedRunecloth|Enchanted Runecloth Bag; Supply Bag; Totem Tote; Meticulous|
INV_Misc_Bag_FelclothBag|Felcloth Bag; Otherworldly Treasure; Bag of Ashen Warlock Bones|
INV_Misc_Bag_HerbPouch|Herb Pouch; Bag of Enchanted Seeds; Stonetalon Supply Bundle; Toss Enchanted Seeds|
INV_Misc_Bag_HoradricSatchel|Simple Leather Satchel|
INV_Misc_Bag_SatchelofCenarius|Satchel of Cenarius; Warden's Herb Bag|
INV_Misc_Bag_Soulbag|Soul Pouch|
INV_Misc_Bandage_01|Silk Bandage|
INV_Misc_Bandage_02|Heavy Silk Bandage; Warsong Gulch Silk Bandage; Darkmoon Faire Fortune; Nat's Measuring Tape|arathi basin darkspear defiler's highlander's islands
INV_Misc_Bandage_04|Mature Blue Dragon Sinew|
INV_Misc_Bandage_05|Woolen Tourniquet; Field Medicine|
INV_Misc_Bandage_06|Small Leather Collar; A Frayed Knot; Logging Rope; Stormpike Training Collar; Leather Tourniquet|shabby
INV_Misc_Bandage_07|Green Hills of Stranglethorn - Chapter I; Green Hills of Stranglethorn - Chapter III; Moist Towelette; Shredder Operating Manual - Chapter 1|
INV_Misc_Bandage_08|Crusted Bandages; Tear Stained Handkerchief; Recently Bandaged; Mend; Krol'dok Resolve|
INV_Misc_Bandage_09|Surgical Tourniquet|
INV_Misc_Bandage_10|Muddy Journal Pages|
INV_Misc_Bandage_11|Runecloth Bandage; Runic Leather Headband; First Aid Kit|
INV_Misc_Bandage_12|Heavy Runecloth Bandage; Triage Bandage; Warsong Gulch Runecloth Bandage; Alterac Heavy Runecloth Bandage|arathi basin cord darkspear defiler's highlander's islands sacred
INV_Misc_Bandage_13|Wicked Leather Headband|
INV_Misc_Bandage_14|Wool Bandage|
INV_Misc_Bandage_15|Linen Bandage|
INV_Misc_Bandage_16|Magical Book Binding; Crystal Infused Bandage; Soothed|
INV_Misc_Bandage_17|Heavy Wool Bandage|
INV_Misc_Bandage_18|A Torn Journal Page; A Faded Journal Page; A Bloodstained Journal Page; Heavy Linen Bandage|
INV_Misc_Bandage_19|Mageweave Bandage|
INV_Misc_Bandage_20|Heavy Mageweave Bandage; Warsong Gulch Mageweave Bandage; Arathi Basin Mageweave Bandage; Defiler's Mageweave Bandage; Herbal Soil Poultice|darkspear highlander's islands
INV_Misc_Bandage_Netherweave_Heavy|Dense Runecloth Bandage|
INV_Misc_Bandana_01|Painted Gnoll Armband; Dirty Trogg Cloth; Bonecaster Sash; Apprentice Sash|headband bandit black blackwater blood cap circlet mageweave mask mooncloth scarf silk stained taurajo withered
INV_Misc_Bandana_03|Red Burlap Bandana; Red Leather Bandana; Red Silk Bandana; Red Linen Sash; Syndicate Uniform|headband armband blood bloodsail captain collar defias head mageweave mask outlaw's rag runecloth sander's scarlet scorching swashbuckler wool
INV_Misc_Basket_02|Basket of Hearts; Surplus Crops; Master Forager|
INV_Misc_Basket_04|Rainbow Fin Albacore Chum; Crab Treats; Feed Chum; Feed Treat; Luremaster|
INV_Misc_Basket_05|Collecting Basket|
INV_Misc_BearClaw|Head Scratcher's Scratchers|
INV_Misc_bearpaw_black|Wisdom of the Timbermaw|
INV_Misc_bearpaw_red|Ferocity of the Barkskin|
INV_Misc_Bell_01|Shay's Bell; Jingling Bell; SAF-T Bell; Summon Reindeer|
INV_Misc_Birdbeck_01|Cracked Bill; Plainstrider Beak; Razor-sharp Beak; Intact Tallstrider Beak; Battle Squawk; Feathered Fury|
INV_Misc_Birdbeck_02|Crawler Claw; Cooked Crab Claw; Curved Yellow Bill; Severed Pincer; Claw Grasp; Summon Tamed Crab|deathclasp's sandy scorpid scorpok
inv_misc_blackironore|Ceremonial Flint and Tinder|
INV_Misc_Blizzcon09_GraphicsCard|Essence of Innovation; Weakness Analyzer|
inv_misc_boarshead|Chol'aruk's Head|
INV_Misc_Bomb_01|Large Copper Bomb; Big Iron Bomb; Demolition Explosives; EZ-Thro Copper Bomb XL|grenade saf unsanctified
INV_Misc_Bomb_02|Mithril Frag Bomb; Dark Iron Ordinance; Remote Explosive Charge; Drop Mine|
INV_Misc_Bomb_03|Goblin Fishing Pole; Thermotastic Egg Timer; Ez-Thro Dynamite II; Seaforium Mining Charge; Hold Dynamite|
INV_Misc_Bomb_04|The Big One; Pet Bombling; Crystal Detonation Device; Essence of Anarchy; Summon Bomb; Goblin Bomb; Summom Bomb Periodic|create throw
INV_Misc_Bomb_05|Big Bronze Bomb; NG-5 Explosives (Red); NG-5 Explosives (Blue); Dark Iron Bomb; Set NG-5 Charge (Blue); Breach Gate|breaching destructive extra festival firecracker thro
INV_Misc_Bomb_06|Rough Dynamite; Coarse Dynamite; Heavy Dynamite; Explosive Stick of Gann|saf thro bingles' blastencapper clever dense explosives grenade jumbo solid stolen
INV_Misc_Bomb_07|Hi-Explosive Bomb; Smokey's Special Compound|
INV_Misc_Bomb_08|Iron Grenade; M73 Frag Grenade; Thorium Grenade; EZ-Thro Thorium Grenade|
INV_Misc_Bomb_09|Rough Copper Bomb; Small Bronze Bomb; SAF-T Copper Bomb; Explosive Egg|
INV_Misc_Bone_01|Skeleton Finger; Stitches' Femur; Large Slimy Bone; Flatland Cougar Femur; Throw Bone; Burying; Behemoth Bone|bones dragonmaw hollow shinbone adventurer's bear blackbone bleached chipped cursed dinosaur fallen gently gnawed hillsbrad human sturdy sun ursera vulture wand wing
INV_Misc_Bone_02|Notched Rib; Clean Fishbones; Steelsnap's Rib; Skull Key; Bone Golem Form|bones creature delicate druidical huntsman malkhor's parrot remains ribcage sea skeleton
INV_Misc_Bone_03|Intact Basilisk Spine; Crystal Basilisk Spine; Nessa's Collection; Dwarf Spine|cursed well
INV_Misc_Bone_04|Chipped Boar Tusk; Large Boar Tusk; Ivory Boar Tusk; Bellygrub's Tusk|horn antler bristleback broken flawless grimtotem horns kodo lizard quilboar roon's satyr tail thunder
INV_Misc_Bone_05|Broken Boar Tusk; Familiar Horn; Bloodbone Band; Witherbark Tusk; Agamaggan's Clutch|ring arra'chea chemist's hatefury kreenig lion ogre savannah snarlsnout's splintered white
INV_Misc_Bone_06|Threshadon Claw; Tiny Fang; Fang of Vagash; Sarltooth's Talon; Summon Tamed Raptor|horn black chipped large scorpid bat bloodscalp cirrusfly cloud crawler discolored drake familiar fishbone gnarlpine intact kodo leg lizard owatanka's ravasaur sand serpent shadowmaw skitterer small stinger tailspike talisman thick
INV_Misc_Bone_07|Bloody Bone Necklace; Broken Dragonmaw Shinbone; Broken Basilisk Teeth; Sea Turtle Remains; Devilsaur Tooth|fragments bits chip chipped dreamhunter fang human offering ogre skeletal worgen
INV_Misc_Bone_08|Pointy Crocolisk Tooth; Broken Tooth; Keen Raptor Tooth; Trogg Stone Tooth|fang canine chipped alpha bat bear familiar fractured ghostmaw's gorilla incisor large nightsaber orc prairie pristine razormaw sharp small threshadon tigress
INV_Misc_Bone_09|Coyote Jawbone; Bear Jaw; Kodo Bone; A Chewed Bone; Summon Tamed Crocilisk; Bone Volley|hound mastiff wolf
INV_Misc_Bone_10|Dirty Knucklebones; Split Bone Necklace; Brittle Dragon Bone; Broken Wishbone|carved dew empty finger gland index ivory lich's
INV_Misc_Bone_DwarfSkull_01|Cracked Skull Mortar; Faintly Glowing Skull; Fetid Skull; Samuel's Remains|accursed dwarven gnome
INV_Misc_Bone_ElfSkull_01|Totem of Infliction; Ravager's Skull; Skull of Impending Doom; Skullspell Orb|high staff war warlord's bones darkoath horgus premier tyaeha
INV_Misc_Bone_HumanSkull_01|Shrunken Head; Gregor's Remains; Thurman's Remains; Devlin's Remains; Path of Arthas; Deathbone Surge|skull trophy balia'mah blackened coldbringer dargol's fetish grimson hakkar hillsbrad human kul lifeless lillith's minshina's mor'ladim's rattlecage tiran ziata'jai zul'mamwe
INV_Misc_Bone_OrcSkull_01|Worgen Skull; Ivar's Head; Ran Bloodtooth's Skull; Dal Bloodclaw's Skull|ancient bat bones dazka gnawed hammer hero's huntsman korrak malkhor's oblivion orb shadowsleep skullstone small witherbark
INV_Misc_Bone_Skull_01|Skeleton Form|
INV_Misc_Bone_Skull_02|Hollow Emblem|
INV_Misc_Bone_TaurenSkull_01|Pristine Raptor Skull; Lok's Skull; Nak's Skull; Kuz's Skull; Skull Bash; Angry|deathmist mantle shoulders trophy
INV_Misc_Book_01|The Lich's Spellbook; Gunther's Spellbook; Ilkrud Magthrull's Tome; Egalin's Grimoire|deathstones rune shadow skeletal teleportation ally arcane arcanist's artifact bewitchments bolts chapter cluster constitution cookbook corruption dagger death demons domination enchanted failsafe fang flamescarred forsaken fortune fungal glamours headmaster's hitching
INV_Misc_Book_02|Manual: The Path of Defense; Manual: Path of the Berserker; Feralas: A History; Nat Pagle's Guide to Extreme Anglin'; Read Cookbook; Libram of the Wild Sky; Totem of The Undergrove|aspect bite carrie's chimaerok chops dirge's ferocious greatest hawk hunters kickin' multi race rapidity recipe serpent shot sting vii
INV_Misc_Book_03|Berard's Journal; Spirit of Silverpine Log; Control Console Operating Manual; An Exotic Cookbook; Field Guide|bandage healing potion poultice anti cover samophlange superior tourniquet venom anglin battle clever comprehensive copy dalaran debug dense extreme' founding greater heavy heroic kalimdor leather ledger lost mageweave major nat
INV_Misc_Book_04|Belamoore's Research Journal; Legends of the Gurubashi, Volume 3; Bloodstained Journal; Untranslated Journal; Stolen Book; Stolen Scroll; Ritual burn|tome dalaran keepsake libram you 101 arcane artichoke black codex comprehension conjurer's create defensive focus forgewright's frost frostwolf jael'marin's kearnen's knight lady law magics manual nibbled notes primer remembrance rituals
INV_Misc_Book_05|Compendium of the Fallen; Andron's Ledger; Libram of Resilience; Studies in Spirit Speaking|twilight apothecary's applied arcanist archmage augustus' chapter divinity harnessing instructions lexicon magi manuscript metaphysical mor'zul's naga ogre primer receipt shadows text tome
INV_Misc_Book_06|Grimoire of Sense Demons; Grimoire of Blood Boil; Grimoire of Create Soulstone; Grimoire of Shadow Bolt II; Grimoire of Synergy|rank curse iii funnel drain fire life sacrifice soul consume firebolt shadows bloodstone corruption demon immolate lash pact pain shield torment burning health kiss soothing spirit suffering tainted weakness agony
INV_Misc_Book_07|Tome of Frost Shield; Tome of Frost Ward; Tome of Fire Blast; Tome of Fireball II|iii arcane conjure frostbolt magic mana water missiles food scorch vii armor explosion flamestrike ice cold cone dampen intellect amplify gem khadgar's nova polymorph sleep unlocking invisibility viii annals blink
INV_Misc_Book_08|Libram: Divine Favor II; Libram: Cleanse; Libram: Holy Light II; Libram: Divine Shield; Dedicated Study; Read Tinker Manual; Reading|seal iii strike exorcism crusader righteousness undead fist justice might tome wisdom wrath expert hands judgement lay protection turn vii blacksmithing blessing family log techniques tremayne viii you aid arcane
INV_Misc_Book_09|Codex of Renew; Codex of Mind Vision; Codex of Inner Fire; Codex of Shadow Word: Pain; Library Shelf|holy iii heal journal shield blast fortitude prayer flash protection smite fade vii burn greater healing mana viii disease psychic resurrection scream undead control log shackle sleep soothe befuddle curse
INV_Misc_Book_10|Gazlowe's Ledger; Mythology of the Titans; Tazan's Logbook; Klaven Mortwake's Journal|handbook libram alliance aquor arcane backstab caring conclusion crusader davil's deadly demonic diary disciplines dream emerald enchant engineering explainer feint give guide horde lava luddite's magical magma manual military pet
INV_Misc_Book_11|Book of Faerie Fire; Book of Cure Poison; Book of Rejuvenation II; Book of Entangling Roots; Libram|iii healing touch moonfire regrowth wild wrath mark starfire tome vii thorns viii tranquility animal soothe abolish gift journal powers below boom compendium covered crest curse cycles design devouring dragon
INV_Misc_Book_12|Grand Marshal's Tome of Power; Archmage Antonidas: The Unabridged Autobiography; Archmage Theocritus' Research Journal; Baxtan: On Destructive Magics|arcane ataeric collected curiosities gnomeregan libram premier rumi sentinel's works
INV_Misc_Book_13|Grand Marshal's Tome of Restoration; Mad Keeper's Notes; A Study of the Light; Tenets of the Silver Hand|infusion libram premier
INV_Misc_Book_14|High Warlord's Tome of Mending; Manual of Eviscerate IX; Premier High Warlord's Tome of Mending|
INV_Misc_Book_15|High Warlord's Tome of Destruction; Rune of the First Warrior; Premier High Warlord's Tome of Destruction|
INV_Misc_Bowl_01|Westfall Stew; Redridge Goulash; Murloc Fin Soup; Crocolisk Gumbo; Create Scrying Bowl; Place Lion Carcass; Create Tuber|water well spawner apply banner barrel bisque bomb clam cleansing dig divino eggs empty enigmatron food frog giant gland jam krom'zar's leg linguine matic mortar onyxia pestle purify px83 rat
INV_Misc_Branch_01|A Sycamore Branch; Scratching Stick; Duskwoven Branch; Wild Berries; Reindeer; Mistletoe; Valentine|holly bough catch dry enchanted fresh infused preserved small sturdy target therazane's throw touch tree wind
INV_Misc_Candle_01|Melted Candle; Large Candle; Sacred Relic; Candle of Beckoning; Light; Snuff Out|scented
INV_Misc_Candle_02|William's Shipment; Magic Candle; Sacred Candle; Bundle of Candles; Reagent Economy; Incense Candle|
INV_Misc_Candle_03|Glowing Wax Stick; Ritual Candle; Holy Candle|
INV_Misc_CandleKobold_Color1|Warding Candle|
INV_Misc_Cape_01|Rugged Cape; Ensign Cloak; Acidproof Cloak; Sylvan Cloak|battered cadet fel hide scout's wild
INV_Misc_Cape_02|Calico Cloak; Flimsy Chain Cloak; Double-Stitched Cloak; Long Silken Cloak; Filcher's Cowl|antiquated barbaric big chromatic clarity cloth deathguard's garrison guard heavy honor runed spritekin voodoo warrior's
INV_Misc_Cape_03|Thunderhorn Cloak; Barkeeper's Cloak; Guardian Cloak; Pioneer Cloak|bristlecone frightmaw hide leather mourner's nightscape primal shroud wild
INV_Misc_Cape_04|Yeti Fur Cloak; Wendigo Fur Cloak; Resilient Poncho; Laminated Scale Cloak|earthen frost furs icy leather oiled ring well
INV_Misc_Cape_05|Watch Master's Cloak; Dwarven Guard Cloak; Chainlink Towel; Ethereal Mist Cape; Onyxia Scale Cloak; Wisdom of Ursol|rogue green apprentice drape epic ranger windsong
INV_Misc_Cape_06|Tough Cloak; Cloak of the Faith; Darktide Cape; Cloak of Warding|drape recovery
INV_Misc_Cape_07|Rawhide Cloak; Reinforced Linen Cape; Hillman's Cloak; Mesh Cloak|green frost sergeant's shroud warrior epic premier ceremonial chain crystal earthweave overlinked strapped thread veteran
INV_Misc_Cape_08|Warped Cloak; Worn Cloak; Fiery Cloak; Seasoned Fighter's Cloak; Guidance of Ursoc|battlehard stargazer
INV_Misc_Cape_10|Ragged Cloak; Frayed Cloak; Patched Cloak; Fine Leather Cloak|ancestral beaded beaten blanket boar chimaera crochet dark disciple's drape fallen god hunter's lupine medicine native runecloth sower's staghide sun thick wildhunter wing woolen
INV_Misc_Cape_11|Patchwork Cloak; Goat Fur Cloak; Oil-stained Cloak; Webbed Cloak|parachute short adept's apothecary battleworn brightcloth burnt chemist's clasped disposable draped duskbat gustweald handsewn infantry interlaced master pearl saf smock spirit windblown wispy
INV_Misc_Cape_12|Linked Chain Cloak; Smooth Cloak; Hunting Cloak; Rain-spotted Cape|blanket centaur ceremonial
INV_Misc_Cape_13|Laced Cloak; Mystic Shawl; High Apothecary Cloak; Primitive Mantle|caretaker's earth engineer's faded hakkari sky swiftrunner
INV_Misc_Cape_14|Primitive Mantle; Worn Hide Cloak; Cross-stitched Cloak; Linen Cloak|charger's eternal hakkari heavy honorbound justice militia people's tattered twill woolen
INV_Misc_Cape_15|Finely Woven Cloak; Canvas Cloak; Journeyman's Cloak; Spellbinder Cloak|life path soft unending unseen willow
INV_Misc_Cape_16|Reinforced Chain Cloak; Brocade Cloak; Loose Chain Cloak; Sterling Chain Cloak|frostwolf advisor's deep durability gathering glacial guest honored infinite legionnaire's river shroud storm wisdom
INV_Misc_Cape_17|Brackwater Cloak; Soldier's Cloak; Timberland Cape; Nomad Cloak|deep drape embrace gaea's summit woodlands
INV_Misc_Cape_18|Melrache's Cape; Inferno Cloak; Bard's Cloak; Long Draping Cape|drape stormpike aboriginal battle brilliant cerise cindercloth fire hameya's healer's red sage's smokey's soldier's stained torn war wine
INV_Misc_Cape_19|Battle Chain Cloak; Cloak of Veiled Shadows; Drape of Vaulted Secrets|
INV_Misc_Cape_20|Master's Cloak; Shifting Cloak; Shroud of Unspoken Names; Engrave Cloak - Crimson Tempest; Engrave Cloak - Blunderbuss; Engrave Cloak - Fan of Knives|improved armor awe chaos death earth feral fire fresh frozen hit infernal life mark meat orb resourcefulness righteous righteousness run shield shock shockwave spirit starfall storm sudden swipe tree vengeance
INV_Misc_Cape_21|PVP Plate Cloak Alliance; Sergeant Major's Cape; Sergeant's Cape; Explorer's League Dustcover; Engrave Cloak - Arcane Barrage; Engrave Cloak - Overheat; Engrave Cloak - Soul Warding|premier binding coherence heal touch vampiric
INV_Misc_Cape_22|Scorched Cape; Simple Cape; Bloodspattered Cloak; Twilight Overlord Drape|cult
INV_MISC_CAT_TRINKET01|Bent Wire|
INV_Misc_Cauldron_Nature|Firewater Cauldron; Destroy|
INV_Misc_Claw_DeepCrab_Black|Muscle Tear|
INV_Misc_Claw_DeepCrab_Purple|Pincer Bites|
INV_Misc_Claw_Lobstrok_Purple|Trapclaw's Pincer|
INV_Misc_ClothScrap_01|Ultralight Goblin Glider; Gliding on Air|
INV_Misc_ClothScrap_02|Blood of the Lightbringer; No Longer Used; Banner Scrap|
INV_Misc_ClothScrap_03|Mudsoaked Scrap|
INV_Misc_Coin_01|Spare Change; Filthy Lucre; Eternal Reward|
INV_Misc_Coin_02|"Gold"; Lamora's Loot; Stolen Funds; Conceptualize Dreamscapes; Personal Banking|
INV_Misc_Coin_03|Squirrel Token|
INV_Misc_Coin_04|Stolen Silver|
INV_Misc_Coin_05|Complimentary Beer Token; Handful of Coins|
INV_Misc_Coin_06|Shaky's Payment; Bartering|
INV_Misc_Coin_07|Gurubashi Coin; Call of the Arena|
INV_Misc_Coin_08|Zandalar Honor Token; Cleansed Vilebranch Icon; Stolen Power|
INV_Misc_Coin_09|Hakkari Coin; Cleansed Vilebranch Medallion; Authority|
INV_Misc_Coin_10||
INV_Misc_Coin_11|Bloodscalp Coin|
INV_Misc_Coin_12|Skullsplitter Coin; Faintly Glowing Bone|
INV_Misc_Coin_13|Vilebranch Coin|
INV_Misc_Coin_14|Witherbark Coin; Prismatic Shell|
INV_Misc_Coin_15|Sandfury Coin|
INV_Misc_Coin_16|Tarnished Undermine Real; Extravagant Extravaganza Coin|
INV_Misc_Coin_17|Offering Coin; Gold Slaughter Coin; Anduin Wrynn's Gold Coin; Uther Lightbringer's Gold Coin; Wishing Well - Give Rune; Bribe; Time is Money|lady archimonde's arthas' arugal's blackthorne's brann bronzebeard's darkhallow's fordring's jaina katrana kel'thuzad's ober's prestor's proudmoore's rhonin's sonya sylvanas thrall's tirion umbrinoth's valdrus windrunner's zarla
INV_Misc_Coin_18|Muradin Bronzebeard's Silver Coin; Aegwynn's Silver Coin; Alleria's Silver Coin; Antonidas' Silver Coin; Shiny Silver Coin|arcanist doan's elaadrin evengale's fandral high khadgar's king magni maiev medivh's mekkatorque's menethil's prince shadowsong's staghelm's terenas tinker
INV_Misc_Coin_19|A Footman's Copper Coin; Vargoth's Copper Coin; Ansirem's Copper Coin; Attumen's Copper Coin|danath's elling falstad inigo's landro longshot's mason's ofalo's rath'mael's rowan's sair's squire trias' wildhammer's
inv_misc_coinbag01|Parcel of Supplies|
inv_misc_coinbag12|Bag of Thorn Seeds|
INV_Misc_Comb_01|Spectral Comb; Ghost Hair Comb; Prestor's Hairpin|
INV_Misc_CraftingReagent_Vial01|Ketharas' Empty Vial|
INV_Misc_Crop_01|Ravish|
INV_Misc_Desecrated_ClothBelt|Desecrated Belt|
INV_Misc_Desecrated_ClothBoots|Desecrated Sandals; Transmog UI Feet Item; Once Used Shoe; Engrave Boots - Void Plague|
INV_Misc_Desecrated_ClothBracer|Desecrated Bindings; Engrave Bracers - Hammer of the Righteous; Engrave Bracers - Riptide; Engrave Bracers - Elune's Fires|improved power advantage affliction armor aura balefire barrier board bolt carnage chase crew cut despair displacement efflorescence felguard fire focus frenzied fury immolation light molten overcharged purifying rampage raptor regeneration
INV_Misc_Desecrated_ClothChest|Desecrated Robe; Transmog UI Chest Item; Engrave Chest - Beast Mastery|
INV_Misc_Desecrated_ClothGlove|Desecrated Gloves; Transmog UI Hand Item|
INV_Misc_Desecrated_ClothHelm|Desecrated Circlet|
INV_Misc_Desecrated_ClothPants|Desecrated Leggings; Transmog UI Legs Item|
INV_Misc_Desecrated_ClothShoulder|Desecrated Shoulderpads|
INV_Misc_Desecrated_LeatherBelt|Engrave Belt - Shuriken Toss; Engrave Belt - Shadowstep; Engrave Belt - Missile Barrage|soul master alpha ascendant beast elemental flame gladiator knife light mind sage seer shadow shot spirit surge tender absorber abyssal aftershock alternator altruist ancestors ancestral animalistic arbiter arcanist archbishop armorer
INV_Misc_Desecrated_LeatherBoots|Engrave Boots - Rolling with the Punches; Engrave Belt - Frostfire Bolt; Engrave Boots - Pain Suppression|spirit alpha ancestral art awakening chronostatic cry dance decimation decoy demonic dispersion dreamstate dual endless enraged guarded helm instincts intervene jungle king knowledge launcher light master power preservation rage rallying
INV_Misc_Desecrated_LeatherBracer|Goliath's Wristguards|
INV_Misc_Desecrated_LeatherChest|Engrave Chest - Fingers of Frost; Engrave Chest - Regeneration; Engrave Chest - Blood Frenzy|cloak divine soul aegis blow channeler demonic enlightenment faith fire fittest fury ground hallowed healing lake light living master overload raging rain seed serendipity siphon storm stormrage strength survival tactics
INV_MISC_DESECRATED_LEATHERGLOVE|Engrave Gloves - Mutilate; Engrave Gloves - Shadowstrike; Engrave Gloves - Arcane Blast|bolt lava shadow shot strike beacon bomb bracers burst carve chaos chimera circle crusader cutthroat death devastate explosive fury gauche growth hand haunt healing ice lacerate lance lash light living
INV_Misc_Desecrated_LeatherHelm|Engrave Helm - Hot Streak; Engrave Helm - Advanced Warding; Engrave Helm - Eye of the Void|improved aegis among anomaly attacks backdraft barkskin blood bracers burn catlike combat deep dexterity divine fanaticism focused freeze gale gore grace honor killing light's load lock mastery mental pain pandemic
INV_Misc_Desecrated_LeatherPants|Engrave Pants - Living Flame; Engrave Pants - Prayer of Mending; Engrave Pants - Homunculi|demonic affliction ancestral arcane assault aura bash bracers consumed earth everlasting frenzied furious ghost gloves grace greater guidance icy incinerate lifebloom mass mastery pact pain rage regeneration roar savage shared
INV_Misc_Desecrated_MailBelt|Desecrated Girdle|
INV_Misc_Desecrated_MailBoots|Desecrated Boots|
INV_Misc_Desecrated_MailBracer|Desecrated Wristguards|
INV_Misc_Desecrated_MailChest|Desecrated Tunic; Partially-Digested Plate Armor|
INV_Misc_Desecrated_MailGlove|Desecrated Handguards|
INV_Misc_Desecrated_MailHelm|Desecrated Headpiece|
INV_Misc_Desecrated_MailPants|Desecrated Legguards|
INV_Misc_Desecrated_MailShoulder|Desecrated Spaulders|
INV_Misc_Desecrated_PlateBelt|Desecrated Waistguard; Intricate Filigree|
INV_Misc_Desecrated_PlateBoots|Desecrated Sabatons|
INV_Misc_Desecrated_PlateBracer|Desecrated Bracers|
INV_Misc_Desecrated_PlateChest|Desecrated Breastplate|
INV_Misc_Desecrated_PlateGloves|Desecrated Gauntlets; Premier Emboldened Hands Seal; Fist Weapon Specialization|
INV_Misc_Desecrated_PlateHelm|Desecrated Helmet|
INV_Misc_Desecrated_PlatePants|Desecrated Legplates|
INV_Misc_Desecrated_PlateShoulder|Desecrated Pauldrons|
inv_misc_diamondring1|Earthstone Diamond Pinky Ring|
INV_Misc_Dice_01|Blink|
INV_Misc_Dice_02|1d6; Roll the dice!|
INV_Misc_DiscoBall_01|Retreat Fanfare; Emote State - Dance|
INV_Misc_Drum_01|Treant Muisek Vessel; Wildkin Muisek Vessel; Hippogryph Muisek Vessel; Faerie Dragon Muisek Vessel; Drums of War; Drums of Glory|battle giant mountain warsong
inv_misc_dust|Spread Incense|
INV_Misc_Dust_01|Gold Dust; Tomb Rot; Rough Blasting Powder; Fungal Spores|arcane deeprock fool's glittering refined salt
INV_Misc_Dust_02|Magic Dust; Strange Smelling Powder; Disarming Mixture; Dust of Decay; Sand Trap; Sooty; Tiny Strongbox|snuff ash assay blasting coarse ground handful salt scorpok soil stardust un'goro arcane ashes azgalor's azurite bone bonemeal composite debris deeprock devil dirt dream dried dwarven earth essence fine fishy
INV_MISC_DUST_03|Soul Ashes of the Banished|
INV_MISC_DUST_04|Handful of Rose Petals; Summoner's Salt; Fading Echo; Cascade of Roses|
INV_MISC_DUST_05|Nightmare Moss; Demon Dust; Prepared Incense; Ruined Herb Seeds|
INV_MISC_DUST_06|Heavy Blasting Powder; Quick Sand|
INV_Misc_Ear_Human_01|Tunnel Rat Ear; Ear of Balgaras; Big Will's Ear; Gordok Chew Toy; String of Ears; Ear Irritant; Cool Heat|cultist
INV_Misc_Ear_Human_02|Centaur Ear|
INV_Misc_Ear_NightElf_01|Bat Ear; Empty Venom Sac; Dried Scorpid Carapace; Al'Aketh Cultist's Ear|
INV_Misc_Ear_NightElf_02||
INV_Misc_ElvenCoins|Coin of Ancestry|
inv_misc_enchantedscroll|Enchant Bracer - Inferior Stamina; Enchant Chest - Inferior Stamina; Enchant Chest - Minor Absorption; Enchant Bracer - Minor Deflect|weapon lesser gloves greater agility cloak power intellect spirit superior shield boots strength resistance healing impact necklace stats striking deflection fire grand major mighty spell advanced defense hand off protection
INV_Misc_EngGizmos_01|SAF-T Emergency Ripper: Everlook; Faulty Wiring|
INV_Misc_EngGizmos_02|Gyrofreeze Ice Reflector; Stink Bomb Cleaner; EZ-Thro Field Transporter: Gadgetzan; High Voltage!|
INV_Misc_EngGizmos_03|Cluster Launcher; Everlook Delivery Bot; Create Cluster Rocket Launcher|
INV_Misc_EngGizmos_04|Hyper-Radiant Flame Reflector; Stealthman 52; Electrostatic Discharge Shielding; Blood Sacrifice; Overheat|sprocketfire amethyst cleave conflagration field furnace punch stealth surge
INV_Misc_EngGizmos_05|Rusty Gadget; Parachute-Priest Pager|
INV_Misc_EngGizmos_06|Grime-Encrusted Salvage; Dreamengine; Dimensional Transporter - Mt. Hyjal; Gnomish Poultryizer|
INV_Misc_EngGizmos_07|Dimensional Ripper - Everlook|
INV_Misc_EngGizmos_08|World Enlarger; Divination Scryer|
INV_Misc_EngGizmos_09|Major Recombobulator|
INV_Misc_EngGizmos_10|Goblin Jumper Cables; EZ and SAF Field Transporter: Mt. Hyjal; Hazardous Hammer; Critter-A-Way|
INV_Misc_EngGizmos_11|Goblin Jumper Cables XL|
INV_Misc_EngGizmos_12|Ultrasafe Transporter: Gadgetzan; Shredder Autosalvage Unit|
INV_Misc_EngGizmos_13|Gnomish Alarm-O-Bot; Reagent Bot|
INV_Misc_EngGizmos_14|Emergency Field Cloak|
INV_Misc_EngGizmos_15|Kaylaena's Triangulation Device; Frozen Shrapnel; Triangulate|
INV_Misc_EngGizmos_16|Ultra-Flash Shadow Reflector; SAF-T Teleport; Everlook Pathcarver; Amplified Circuitry; Prototype Pathcarver|
INV_Misc_EngGizmos_17|Dark Iron Lockbox|
INV_Misc_EngGizmos_18||
INV_Misc_EngGizmos_19|Jom Gabbar; Otherworldly Treasure|
INV_Misc_EngGizmos_20|Extra-Dimensional Ghost Revealer; Steam Tonk Controller; Desert Sonar; Kaylaena's Teleportation Device; Rumbling Sand; Semisafe Transporter: New Avalon|
INV_Misc_EngGizmos_21|Hallowed Brazier; Chronoboon Displacer|
INV_Misc_EngGizmos_23|Brazier of Invocation|
INV_Misc_EngGizmos_24|Brazier of Beckoning; Supercharged Chronoboon Displacer|
INV_Misc_EngGizmos_27|Ingenious Toy; Central Reaping Function 9000; High Voltage!; Flame Spear|health
INV_Misc_EngGizmos_28|Brass-fitted Flam-Tamp Flange|
INV_Misc_EngGizmos_34|Remote Detonator Kit|
INV_Misc_EngGizmos_36|Serenity Field|
INV_Misc_EngGizmos_39|Bait and Tackle|
INV_Misc_EngGizmos_EssenceDistiller|Ectoplasmic Distiller; Hydraulic Truesilver Strut|
INV_Misc_EngGizmos_swissArmy|Gnomish Army Knife; Self-sufficient Slicing Scythe-Hooks|
INV_Misc_Eye_01|Murloc Eye; Crocolisk Tear; Relic of the Eye; Torn Fin Eye; Cold Eye; Release Toads; Detect Amore|basilisk bat beady black bloodshot bright bug chew courser darkmist devilsaur dragonspawn dry eagle evil eyeball glare highland intact makrura moam raptor scorpid spider squishy stalk thresher toy unpopped
INV_Misc_Eye_02|Eye of Blackhand|
INV_Misc_Eye_03|Peerless Eye; Eye of the Void; Shrine of the Watcher; Voidsight|grant
INV_Misc_Eye_04|Eye of Bhossca; Eye of Mugg|
INV_Misc_FireDancer_01|Flames of the Red|
INV_Misc_Fish_01|Raw Spotted Yellowtail; Striped Yellowtail|
INV_Misc_Fish_02|Sauteed Sunfish; Spotted Sunfish; Mithril Head Trout; Raw Mithril Head Trout; Find Fish; Create|pound salmon fall spring summer winter afternoon evening morning night bloated
INV_Misc_Fish_03|Raw Loch Frenzy; Pet Fish; Raw Summer Bass; Hot Smoked Bass; Deviate Fish|
INV_Misc_Fish_04|Rockscale Cod; Soft Frenzy Flesh; Steelscale Crushfish; Raw Rockscale Cod; Hook of the Master Angler|armorfish plated bloated
INV_Misc_Fish_05|Fillet of Frenzy; Zulian Mudskunk|
INV_Misc_Fish_06|Bloodbelly Fish; Raw Redgill; 40 Pound Yellowtail; Bloated Redgill; Fishliver Oil|filet
INV_Misc_Fish_07|Brilliant Smallfish|
INV_Misc_Fish_08|Raw Brilliant Smallfish; Bloated Brilliant Smallfish; Savage Coast Blue Sailfin; Keefer's Angelfish|
INV_Misc_Fish_09|Dezian Queenfish|
INV_Misc_Fish_10|Brownell's Blue Striped Racer|
INV_Misc_Fish_11|Stonescale Eel|
INV_Misc_Fish_12|Lightning Eel|
INV_Misc_Fish_13|Raw Winter Squid; Grilled Squid; Uncommon Fishing|
INV_Misc_Fish_14|Shellfish; Darkclaw Lobster; 7 Pound Lobster; Animated Lobster Molt|
INV_Misc_Fish_19|Raw Sunscale Salmon; Poached Sunscale Salmon; Harvest Fish|
INV_Misc_Fish_20|Raw Whitescale Salmon; Bloated Whitescale Salmon; Baked Salmon; Raw Sagefish; Brain Food|smoked
INV_Misc_Fish_21|Misty Reed Mahi Mahi; Speckled Tastyfish; Raw Greater Sagefish; Sagefish Delight; Brain Food; Snacking on Tastyfish|
INV_Misc_Fish_22|Spinefin Halibut; Raw Spinefin Halibut|
INV_Misc_Fish_23|Raw Nightfin Snapper|
INV_Misc_Fish_24|Slitherskin Mackerel; Raw Slitherskin Mackerel; Bloated Mackerel|
INV_Misc_Fish_25|Raw Rainbow Fin Albacore|
INV_Misc_Fish_26|Darkshore Grouper|
INV_Misc_Fish_27|Rainbow Fin Albacore; Bloated Albacore|
INV_Misc_Fish_28|Sickly Looking Fish|
INV_Misc_Fish_30|Bristle Whisker Catfish; Raw Bristle Whisker Catfish; 17 Pound Catfish; Bloated Bristle Whisker Catfish|
INV_Misc_Fish_31|Bloated Mud Snapper; Pale Ghoulfish|
INV_Misc_Fish_32|Longjaw Mud Snapper; Raw Longjaw Mud Snapper; Sar'theris Striker|
INV_Misc_Fish_33|10 Pound Mud Snapper; Crunchy Frog|
INV_Misc_Fish_58|Slippery Dalaran Relic|
INV_Misc_Fish_65|Assorted Fish|
INV_Misc_Fish_68|Whimsyfin|
INV_Misc_Fish_69|Savory Whimsyfin Delight|
INV_Misc_Fish_Turtle_03|Polymorph Cured|
INV_Misc_Flower_01|Daffodil Bouquet; Wild Steelbloom; Basket of Flowers; Wildflower; Conjure Lily Root; Cultivation|
INV_Misc_Flower_02|Peacebloom; Tear of Tilloa; Simple Wildflowers; Beautiful Wildflowers; Find Herbs; Collecting Herb; Silverleaf|lotus arthas' black blindweed bouquet briarthorn bruiseweed demonsage dreamfoil earthroot fadeleaf firebloom ghost golden goldthorn grave gromsblood icecap khadgar's kingsblood liferoot mageroyal marefoil moss mountain mushroom plaguebloom purple roses sansam
INV_Misc_Flower_03|Wintersbite; Deathweed; Balnir Snapdragons; Freshly Picked Flowers; Blooming Heart|
INV_Misc_Flower_04|Bouquet of Scarlet Begonias; Jannok's Rose; Bloodpetal; Lei of the Lifegiver; Paeonia's Melody|bleeding glade heart plaguelands prairie
INV_Misc_Flute_01|Totem of Hawkwind; Copper Rod; Overseer's Whistle; Flute of the Ancients; Piccolo of the Flaming Fire; Sir Dornel's Didgeridoo|catcher's cattails handful rat xavaric
INV_Misc_Food_01|Increased Spell Damage; Increased Healing Power; Well Fed|hearty stew
INV_Misc_Food_02|Squirrel Nut; Fel Cone; Ambercorn; Blackwood Nut Sample|seed gaea ashwood enchanted hornbeam ironwood maple seeds stranglethorn windfury
INV_Misc_Food_03|Fine Aged Cheddar; Holiday Cheesewheel|
INV_Misc_Food_04|Rat Nova|
INV_MISC_FOOD_06|Darnassian Bleu; Monster Omelet; Zaalanarr Sharp|
INV_Misc_Food_07|Dwarven Mild|
INV_Misc_Food_08|Conjured Pumpernickel; Dusky Crab Cakes; Crab Cake; Moist Cornbread; Conjure Food|iron ration arathi basin bread darkspear defiler's expiring gulch highlander's islands restorative warsong
INV_Misc_Food_09|Conjured Bread; Soft Banana Bread; Warsong Gulch Field Ration; Arathi Basin Field Ration; Conjure Food; Attack Power %; Create Sapta|darkspear defiler's highlander's islands
INV_Misc_Food_10|Goretusk Liver Pie; Pork Belly Pie; Gooey Spider Cake; Conjured Muffin; Conjure Food; Elderberry Pie|homemade baked cherry darnassus freshly graccu's gustberry kimchi meat scorpid surprise
INV_Misc_Food_100_HardCheese|Pungent Skycheddar|
INV_Misc_Food_107_Venison|Hyjal Venison Cut|
INV_Misc_Food_109_HoneyLichen|Frilled Lichen|
INV_MISC_FOOD_11|Tough Hunk of Bread; Mulgore Spice Bread; Conjured Sourdough; Fire-toasted Bun; Conjure Food|butter last ration week's
INV_Misc_Food_110_EmperorSalmon|Smoked Redgill|
INV_Misc_Food_115_CondorSoup|Bat Hachee|
INV_Misc_Food_117_HeartySoup|Darkclaw Bisque; Specklefin Feast; Hearty Stew; Sated|
INV_Misc_Food_12|Conjured Rye; Freshly Baked Bread; Conjure Food|
INV_Misc_Food_122_Steak|Savory Stag Sliders; Hippogryph Flank|
INV_Misc_Food_124_Skewer|Prehistoric Pulled Raptor|
INV_MISC_FOOD_126_CLAMMEAT|Longshore Murloc Gill; Sand Crawler Meat|
INV_Misc_Food_13|Chilled Basilisk Haunch; Wild Hog Shank; Smoked Bear Meat; Bear Flank|meats shawarmageddon zargh's
INV_Misc_Food_132_Meat|Rabbit Carcass; Place Head Scratcher Lure; Place Sacred Stag Bundle|
INV_Misc_Food_136_Fish|Mammoth Shark Steak|
INV_Misc_Food_14|Chunk of Boar Meat; Pound of Flesh; Lean Wolf Flank; MacGrann's Dried Meats|crocolisk steak tender battleboar bear big chillwind chop cured diemetradon digested ham kodo lion mutton partially plainstrider preserved pterrordax rotting sawtooth shardtooth silvermane stalker stringy tasty threshadon tiger unprepared
INV_Misc_Food_146_CakeSlice|Malevolent Pie; Truskis' Cheesecake Slice; Yay|
INV_Misc_Food_15|Roasted Quail; Lakmaeran's Carcass; 500 Pound Chicken; Cooking Sign; Apprentice Cook; Expert Cook; Journeyman Cook|artisan banquet feast filet flank grand lobster omelette prowler specklefin steak sunrise
INV_Misc_Food_154_Fish_77green|Briny Seafood Stew|
INV_Misc_Food_156_Fish_79|Seasonal Fish Steaks|
INV_Misc_Food_157_Fish_80|Savory Shen'dralar Steak|
INV_Misc_Food_159_Fish_82|Ketharas' Hyjal Stew|
INV_MISC_FOOD_16|Tough Jerky; Stringy Vulture Meat; Tough Wolf Meat; Seasoned Wolf Kabob|boar ribs carcass chunk crag crudely dried flesh frostsaber galestrider jowl leftovers ol' paletusk piece plain pork rib sacred snickerfang strider succulent threshadon yesterday's
INV_Misc_Food_17|Crispy Lizard Tail|
INV_Misc_Food_18|Haunch of Meat; Charred Wolf Meat; Roasted Boar Meat; Hot Lion Chops|last mutton leg lunch month's parker's year's
INV_Misc_Food_19|Shiny Red Apple; Clara's Fresh Apple; Cactus Apple; Cactus Apple Surprise; Refreshing Red Apple; Grab Apple|bobbing delicious juicy stormapple
INV_Misc_Food_20|Goldenbark Apple; Rotten Apple; Fruit Punch; Toss|
INV_Misc_Food_21|Glowing Fruit; Eat Apple|
INV_Misc_Food_22|Snapvine Watermelon; Ripe Watermelon; Polymorph|
INV_Misc_Food_23|Deep Fried Plantains|
INV_Misc_Food_24|Tel'Abim Banana; Golden Banana; Tame Groddoc Infant; Monkey Business|
INV_Misc_Food_25|Tirisfal Pumpkin; Laced Pumpkin; Moon Harvest Pumpkin; Small Pumpkin|gourd searing
INV_MISC_FOOD_26|Aquadynamic Fish Attractor; Lollipop; Styleen's Sour Suckerpop|
INV_Misc_Food_27|Candy Bar; Scooby Snack; Bellara's Nutterbar; Deep Fried Candybar|nougat orgrimmar stormwind
INV_Misc_Food_28|Versicolor Treat; Ironforge Mint; Undercity Mint; Tasty Summer Treat|
INV_Misc_Food_29|Chocolate Square; Darnassus Marzipan; Thunder Bluff Marzipan|
INV_Misc_Food_30|Moonbrook Riot Taffy; Candy Corn|
INV_Misc_Food_31|Tigule's Strawberry Ice Cream|
INV_Misc_Food_33|Conjured Sweet Roll; Enriched Manna Biscuit; Warsong Gulch Enriched Ration; Alterac Manna Biscuit; Conjure Food; Bounty of the Harvest|bread arathi basin darkspear defiler's highlander's homemade islands
INV_Misc_Food_35|Wild Ricecake; Friendship Bread; Sunrise Omelette|
INV_Misc_Food_37|Alterac Swiss|
INV_Misc_Food_38|Stormwind Brie|
INV_Misc_Food_39|Dalaran Sharp|
INV_Misc_Food_40|Mixed Berries; Hyjal Berries|
INV_Misc_Food_41|Blessed Sunfruit; Harvest Fruit|
INV_Misc_Food_42|Glowing Hunk of the Beast's Flesh; Un'Goro Etherfruit; Heaven Peach; Essence Mango|fruit pear platter prickly pristine
INV_Misc_Food_43|Ripe Stormapple; Bear Berries|
INV_Misc_Food_45|Evergreen Herb Casing; Bloodpetal Sprout; Night Dragon's Breath|
INV_Misc_Food_46|Crispy Bat Wing; Red Hot Wings|
INV_Misc_Food_47|Crocolisk Steak; Big Bear Steak; Lean Wolf Steak; Mightfish Steak; Eating...|brisket expiring tender
INV_Misc_Food_48|Dry Pork Ribs; Beer Basted Boar Ribs; Spiced Chili Crab; Hot Wolf Ribs|lunch migi's
INV_Misc_Food_49|Blood Sausage; Carrion Surprise; Coagulated Rot; Spicy Beefstick|steak swiftstrike
INV_Misc_Food_50|Bait; Roast Raptor; Winter Veil Roast; Thicket Raptor Meat; Miblon's Bait; Ghansurok Bait|haunch nightsaber tender
INV_Misc_Food_51|Crawler Meat; Giant Clam Meat; Tangy Clam Meat; Zesty Clam Meat|chunks crab carrion fine fish mandu sandworm shelled slab soft spider steamed tender white worm
INV_Misc_Food_52|Stormpike Soldier's Flesh|
INV_Misc_Food_53|Midsummer Sausage; Smoked Sausage|
INV_Misc_Food_54|Carrot Salad; Packmule Treat; Mount Speed; Tame Prairie Dog; Tame Adder|deer minimule rabbit summon
INV_Misc_Food_55|Whipper Root Tuber; Runn Tum Tuber; Spirit of Runn Tum|
INV_Misc_Food_56|Dereks Radish Bag|
INV_Misc_Food_57|Blackwood Fruit Sample|
INV_Misc_Food_58|Milly's Harvest; Windblossom Berries; Dark Purple Berries|
INV_Misc_Food_59|Pumpkin Bag; Hallow's End Medallion; Hallow's End Pumpkin Treat; Sinister Squashling; Tricked or Treated; Hallow's End Candy; Copy of Hallow's End Candy|pet submerge
INV_Misc_Food_60|Roasted Kodo Meat; Lard's Lunch; Harvest Boar|
INV_Misc_Food_61|Candy Cane|
INV_Misc_Food_62|Gingerbread Cookie; Winter Veil Cookie|
INV_Misc_Food_63|Shinsollo; Runn Tum Tuber Surprise; Cabbage Kimchi; Winter Kimchi|banquet grand lobster
INV_Misc_Food_64|Heavy Crocolisk Stew; Smoked Desert Dumplings; Radish Kimchi; Gourmand|
INV_Misc_Food_65|Spiced Wolf Meat; Coyote Steak; Dirge's Kickin' Chimaerok Chops|
INV_Misc_Food_66|Spider Sausage; Darkmoon Dog|
INV_Misc_Food_67|Mystery Meat|
INV_Misc_Food_68|Kaldorei Spider Kabob; Deeprun Rat Kabob; Tasty Raptor Bites|
INV_Misc_Food_69|Coyote Meat; Raptor Flesh; Stormpike Commander's Flesh; Mulgore Bird Meat|teldrassil
INV_Misc_Food_70|Turtle Meat; Heavy Kodo Meat; Chimaerok Tenderloin; Durotar Pig Meat|dun goretusk haunch morogh
INV_Misc_Food_71|Bear Meat; Lion Meat; Red Wolf Meat|
INV_Misc_Food_72|Tough Condor Meat; Lean Venison; Stormpike Lieutenant's Flesh; Hybrid Haunch|strider tender
INV_Misc_Food_73CinnamonRoll|Conjured Cinnamon Roll; Conjure Food|
INV_MISC_FOOD_82|Lean Worg Flank|
INV_MISC_FOOD_83_TALBUKSTEAK|Fel-Tainted Flesh|
INV_Misc_Food_84_RoastClefthoof|Prowler Steak|
INV_Misc_Food_85_StegadonBite|Freshwater Snapper Bait|
INV_Misc_Food_88_RavagerNuggets|Filet o' Flank|
INV_Misc_Food_90|Tainted Boar Meat|
INV_Misc_Food_91|Rancid Hunk of Flesh; Gently Plagued Meat; Malignant Rotclaw Flesh|
INV_Misc_Food_96_ZangarCaps|Marshroom; Fungal Contagion; Begin Game|
inv_misc_food_cooked_braisedturtle|Savory Turtle Stew|
inv_misc_food_cooked_Fishcake|Breakfast Omelette; Skywall Souffle|
inv_misc_food_cooked_mogufishstew|Stuffed Pumpkin|
inv_misc_food_cooked_valleystirfry|Grubbub's Grub|
INV_Misc_Food_DimSum|Festival Dumplings; Dim Sum|
INV_Misc_Food_Legion_DalapenoPepper|Hot Spices|
INV_Misc_Food_Legion_FighterChow|Bear Bruscitti|
INV_Misc_Food_Legion_gooAmberYellow_multi|Luminous Residue|
INV_Misc_Food_Legion_gooBloodGel_Bottle|Blood of Immol'thar|
INV_Misc_Food_Legion_gooSlime_bottle|Nutritious Slime Sludge|
INV_Misc_Food_Legion_gooSlime_chunk|Useless Goop; Sludgy Bits; Ash-tainted Sap; Fel-Slime Ooze|
INV_Misc_Food_Legion_gooSlime_drop|Corrupted Grovewalker Sap|
INV_Misc_Food_Legion_gooSlime_multi|Collect Grovewalker Sap|
INV_Misc_Food_Legion_SaltPepperShank|Twice-Spiced Raptor Slice|
INV_Misc_Food_Legion_seashellE2|Jumbo Crawfish Shell|
INV_Misc_Food_Legion_SpicedRibRoast|Raging Raptor Ribs|
INV_Misc_Food_Lunchbox_Copper|Wastewanderer Rations|
INV_Misc_Food_Meat_Cooked_01|Steaming Stag Steak|
INV_Misc_Food_Meat_Cooked_05|Soaring Pamplona|
INV_Misc_Food_Meat_Cooked_06|Flank au Poivre|
INV_Misc_Food_Meat_Cooked_07|Raptor Rouladen|
INV_Misc_Food_Meat_CrabMeat|Windsong Crawler Meat|
INV_Misc_Food_Meat_Raw_01_color03|Untainted Giblets|
INV_Misc_Food_Meat_Raw_01_color04|Fel-Tainted Giblets|
INV_Misc_Food_PineNut|Student Fodder|
INV_Misc_Food_Strawberry_ice|Candied Fruit Sampler|
INV_Misc_Food_Vendor_PoundedRiceCake_1|Garnished Rice Cake|
INV_Misc_Food_Vendor_Rice|Soothing Spices|
INV_Misc_Food_Wheat_01|Sack of Barley; Simple Flour; Special Chicken Feed; Manna-Enriched Horse Feed|homebrew hops satchel steed stonetalon supply wheeler's
INV_Misc_Food_Wheat_02|Sack of Corn; Sack of Rye; Handful of Oats; Mild Spices; Plant Magic Beans|blackwood grain sample
INV_Misc_Foot_Centaur|Arnak's Hoof; Tauren Hoof; Namida's Hoof; Scalding Flamehoof|
INV_Misc_Foot_Kodo|Pickled Kodo Foot; Halikor's Hoof; Summon Tamed Turtle|
INV_Misc_Gear_01|Broken Cog; Gyromechanic Gear; Nugget Slug; Spare Part; Salt Flats Racer Speed; Salt Flats Racer Slow; Salt Flats Racer Normal|create engineering repair self shredder specialization toss
INV_Misc_Gear_02|Restabilization Cog; Rusted Engineering Parts; Steamsaw; Ruined Gyrostabilizer; Force Dampeners|construct
INV_Misc_Gear_03|Thieves' Tools; Electropeller; Fused Wiring; Rusty Thieves' Tools|
INV_Misc_Gear_04|Suspicious Spare Part|
INV_Misc_Gear_05|Pile of Tarnished Gears|
INV_Misc_Gear_06|Iron Rivet; Steelgrill's Tools; Handful of Copper Bolts; Felix's Bucket of Bolts; Thaddius' Lightning Bolts|
INV_Misc_Gear_08|Miscellaneous Goblin Supplies; Scrap Metal; Broken Tools; Corroded Shrapnel; Malfunctioning|cables jumper ruined parts pile random
INV_Misc_Gem_01|Black Diamond; Fragment of the Dragon's Eye; Souldarite; Alchemy; Blacksmithing; Cooking|crafting enchanting engineering fishing herbalism leatherworking mining rings skinning tailoring
INV_Misc_Gem_02|Arcanum of Rapidity; Arcanum of Focus; Arcanum of Protection; Pristine Black Diamond; Black Sapphire|
INV_Misc_Gem_03|Lesser Arcanum of Rumination; Lesser Arcanum of Constitution; Lesser Arcanum of Tenacity; Lesser Arcanum of Resilience|alignment bauble crystal lord's natural serpent stag voracity
INV_Misc_Gem_Amethyst_01|Shadowgem; Eternal Eye; Crystal Yield; Soul Gem|
INV_Misc_Gem_Amethyst_02|Amethyst Runestone; Tear of the Moons; Goblin Camera Key; Soul Shard; Crystal Prison; Crystal Imprisonment|doomguard enchanted glowing imprisoned resonite
INV_MISC_GEM_AMETHYST_03|Nether Gem; Lahassa Essence; Resonite Crystal; Shadowshard Fragment; Shatter Soul Gem|hederine tears
INV_Misc_Gem_AzureDraenite_02|Soul of Des'Altek|
INV_Misc_Gem_AzureDraenite_03|Depleted Essence of Frost|
INV_Misc_Gem_BloodGem_02|Soul of Devouring; Regenesis|
INV_Misc_Gem_BloodGem_03|Depleted Essence of Fire|
INV_Misc_Gem_Bloodstone_01|Bloodstone Shard; Gemstone of Bloodaxe; Heart of the Scale; Faint Necrotic Crystal; Smoking Heart of the Mountain|
INV_MISC_GEM_BLOODSTONE_02|Lesser Firestone; Bloodstone Marble; Eye of Burning Shadow; Heart of Flame; Lesser Firestone Effect; Create Firestone; Greater Firestone Effect|blood major amber arcane broodling chaos core cracked crystal dim essence fire focusing hakkar magma mountain necrotic opal shard soul stone tainted
INV_Misc_Gem_Bloodstone_03|Bloodstone Oval; Blood of the Mountain; Tides of Blood|
INV_Misc_Gem_Crystal_01|Lesser Moonstone; Soul Crystal Relic; Draenethyst Crystal; Frostmaul Shards|tear theradras
INV_Misc_Gem_Crystal_02|Aquamarine; Crystallized Azsharite; Crystal Force; Tear of Theradras|fragment mana
INV_Misc_Gem_Crystal_03|Imperfect Draenethyst Fragment; Fragment of Water; Pile of Pylon Parts; Repair and Recharge Pylon|
INV_Misc_Gem_CrystalCut_01|Soul of the Sea; Draenethyst Crystal; Glowing Recall Crystal; Humming Recall Crystal|
INV_Misc_Gem_DeepPeridot_02|Soul of Enthralling|
INV_Misc_Gem_Diamond_01|Enchanted Agate; Diamond Runestone; Azerothian Diamond; Dormant Heart of the Mountain; Mystical Refraction; Eternal Power|
INV_Misc_Gem_Diamond_02|Mo'grosh Crystal; Holy Relic Shard; Mind's Eye; CHU's QUEST ITEM; Crystal Restore|crystallized mana burning depleted elemental flawed gemstone huge mystic power pure quartz solidified soul spirestone splithooves star stone windstone xil'yeh
INV_Misc_Gem_Diamond_03|Rough Quartz; Condensed Mana Fragment; Arcane Fragment; Condensed Elemental Fragment|
INV_Misc_Gem_EbonDraenite_01|Shattered Orb Fragment|
INV_Misc_Gem_EbonDraenite_02|Soul of the Void|
INV_Misc_Gem_Emerald_01|Cats Eye Emerald; Mana Agate; Tallonkai's Jewel; Jademoon Orb; Conjure Mana Agate; Replenish Mana; Mana Gems|huge imprisoned infernal khan second spirit
INV_Misc_Gem_Emerald_02|Moss Agate; Mana Jade; Green Power Crystal; Infus Emerald; Conjure Mana Jade; Replenish Mana; Insert Green Crystal|greed regenesis soul transmutation
INV_Misc_Gem_Emerald_03|Malachite; Green Scepter Shard|
INV_Misc_Gem_EmeraldRough_02|Emerald Chip; Nightmare Resonance Crystal|
INV_Misc_Gem_GoldenDraenite_01|Ceremonial Mastic|
INV_Misc_Gem_GoldenDraenite_02|Soul of Mischief; Glittering Sunstone|
INV_Misc_Gem_LionsEye_01|Plagued Soul Shard|
INV_Misc_Gem_Opal_01|Dawn's Glow; Sample Elven Gem; Opal Runestone; Mana Citrine; Replenish Mana; Conjure Mana Citrine; Crystal Charge|core fifth fragment gemstone glyphed khan large prism smolderthorn
INV_Misc_Gem_Opal_02|Citrine; Elven Gem; Infused Burning Gem; Incendrites|
INV_Misc_Gem_Opal_03|Tigerseye; Elven Gems; Fragment of Earth|
INV_Misc_Gem_Pearl_01|Black Pearl; Gordunni Orb; Heart of Obsidion; Golem Oil; Orb of Corruption|lodestone tainted vitriol
INV_Misc_Gem_Pearl_02|Iridescent Pearl; Aurora Sphere; Mystic's Sphere; Elune's Blessing; Disrupt Barrier|
INV_Misc_Gem_Pearl_03|Small Lustrous Pearl; Righteous Orb; Lunar Sphere|
INV_Misc_Gem_Pearl_04|Golden Pearl; Bright Sphere; Eye of the Emberseer; Gnomeregan Gumdrop; Sanctified Orb; Ascendance; Dawnbloom|beacon darkspear elder's elune heart lamp light moonlight moonstone obliterator stone talisman
INV_Misc_Gem_Pearl_05|Eye of Sulfuras; Lifegiving Gem; Gift of Life|
INV_Misc_Gem_Pearl_06|Shrine Bauble; Venomshroud Orb; Storm Crystal; Earthcalm Orb; Greater Deathstone; Anguish of the Dream|
INV_Misc_Gem_Pearl_08|White|
INV_Misc_Gem_Pearl_13|Dreampearl; Pearl of Elune|
INV_Misc_Gem_Pearl_14|Dragon Orb|
INV_Misc_Gem_Ruby_01|Bloodstone Wedge; Blood Shard; Draenethyst Shard; Searing Coral; Conjure Mana Ruby; Replenish Mana; Molten Heart of the Mountain|desert felhound fury imprisoned necklace pendant rose shattered spirit
INV_Misc_Gem_Ruby_02|Trelane's Ember Agate; Corrupted Kor Gem; Star Ruby; Crystal Ward|felhas first khan
INV_Misc_Gem_Ruby_03|Red Power Crystal; Red Scepter Shard; Destroyed Red Scepter Shard; Fragment of Fire; Insert Red Crystal; Red Transmutation|
INV_Misc_Gem_SaphireRough_03|Corrupted Gemstone; Combining Shards|
INV_Misc_Gem_Sapphire_01|Spellstone; Whirlwind Heart; Edana's Dark Heart; Greater Spellstone; Create Spellstone; Major Spellstone; Improved Spellstone|crystal frozen mountain anub'rekhan chthonic conjure depleted empower enchanted jewel nelanna's power protector pylon signet toss watcher's
INV_Misc_Gem_Sapphire_02|Sapphire of Sky; Pulsing Blue Shard; Singing Blue Crystal; Tumbled Crystal; Eye of Influence|agate azure byltan collected core cracked crystalline depleted dragon egg endless essence fourth glowing khan kor mana necklace pulsating purified roland's sentry shattered water
INV_Misc_Gem_Sapphire_03|Azuredeep Shards; Singing Crystal Shard; Mote of Myzrael; Broken Tears; Insert Blue Crystal; Blue Transmutation; Blue Infusion|air aku'mai black damaged fragment imbued power regenesis scepter vitriol
INV_Misc_Gem_Stone_01|Jade; Empty Mana Gem; Empty Mana Jewel; Gem of Cobrahn; Replenish Mana II; Lifestone Regeneration; Crystal Spire|anacondra atal'ai energize haze hibernation manablade phylactery pythas serpentis timolain's
INV_Misc_Gem_Topaz_01|Shattered Necklace Topaz; Arcane Crystal; Gem of the Third Khan; Regenesis|
INV_Misc_Gem_Topaz_02|Yellow Power Crystal; Rejuvenating Gem; Crystalized Honey; Insert Yellow Crystal; Yellow Transmutation|
INV_Misc_Gem_Topaz_03|Arcane Shard|
INV_Misc_Gem_Variety_01|Maury's Loot; Charged Rift Gem; Dalaran Mana Gem; Shiny Junk|
INV_Misc_Gem_Variety_02|Bright Baubles; Encrusted Minerals; Chromatic Mantle of the Dawn; Core of Elements; Journeyman Gemology; Journeyman Gemologist; Expert Gemology|artisan essence prismstone
INV_Misc_Gem_X4_Rare_Cut_Blue|Corrupted Dreadspinner Shard|
INV_Misc_Gift_01|Red Ribboned Gift; Sparklematic-Wrapped Box; Neatly Wrapped Box; Northshire Gift Voucher; Ironforge Gift of Friendship; Orgrimmar Gift of Friendship|collection package valley camp care coldridge deathknell grove narache pack pastures shadowglen smokywood summer thendal trials
INV_Misc_Gift_02|Locked Gift; Darnassus Gift Collection|
INV_Misc_Gift_03|Blue Ribboned Gift; Gnome Prize Box; Stormwind Gift Collection; Customer Service Package; Stormwind Gift of Friendship; Open Care Package|
INV_Misc_Gift_04|Skull Gift; Shipment of Boots; Goblin Prize Box; Goblin Engineer's Renewal Gift; Undercity Gift of Friendship|care package advanced basic darkspear defiler's outrider standard collection
INV_Misc_Gift_05|Gnome Engineer's Renewal Gift; Janice's Parcel; Small Brown-wrapped Package; Sentinel Basic Care Package; Thunder Bluff Gift of Friendship|advanced arathor standard theramore collection wrappered
INV_Misc_GiftWrap_02|Red Ribboned Wrapping Paper; Self-locking Ironpaper; Empty Wrapper|
INV_Misc_GiftWrap_03|Skull Wrapping Paper; Blue Ribboned Wrapping Paper; EZ-Thro Wrap|
inv_misc_greateressence|Passion Nova|
INV_Misc_Head_02|A Shrunken Head|
INV_Misc_Head_Centaur_01|Kodobane's Head; Verog's Head; Hezrul's Head; Khan Dez'hepah's Head|herak's hratha's jehn's krom'zar omokk's severed shaka's
INV_Misc_Head_Dragon_01|Mechanical Dragonling; Tiny Crimson Whelpling; Mithril Mechanical Dragonling; Arcanite Dragonling; Mark of the Dragon Lord; Track Dragonkin; Rallying Cry of the Dragonslayer|skull breath defender dragon's red affliction axtroz barkskin beast blackhand's breadth brood broodmother's call chronalis cookie's eye onyxia pager parachute pouch priest rod scaldaron scryer snack somnus stirring timbermaw tracker
INV_Misc_Head_Dragon_Black|Dark Whelpling; Head of Nefarian; Fabled Steed; Summon Dark Whelpling; Brood Affliction: Black; Improved Tracking|essence flame shadow bellowing boon brand chromatic corruption monster mount obsidian roar slaying spreading survivor
INV_Misc_Head_Dragon_Blue|Tiny Azure Whelpling; Summon Azure Whelpling; Brood Affliction: Blue; Aura of the Blue Dragon|boon essence flight overgrowth trial
INV_Misc_Head_Dragon_Bronze|Tiny Bronze Whelpling; Summon Bronze Whelpling; Brood Affliction: Bronze; Time Stop|essence chimera shot black blue boon green red scorpid serpent trial viper
INV_Misc_Head_Dragon_Green|Tiny Emerald Whelpling; Summon Emerald Whelpling; Brood Affliction: Green; Emerald Essence|dream boon enter exit flight nightmare rift ripping roar trial
INV_Misc_Head_Dragon_Nexus|Sea Monster's Head|
INV_Misc_Head_Dragon_Red|Summon Crimson Whelpling; Ruby Essence; Red Flight|boon brood illusion passive
INV_Misc_Head_Dwarf_01|Head of Deepfury; Cyrik's Head; Head of Lathoric the Black; Head of Argelmach|dirgehammer's durgen maltorius overseer
INV_Misc_Head_Elf_01|Melenas' Head; Athrikus Narassin's Head; Ordanus' Head; Head of Ramstein the Gorger|commander cyclas's haalien's severed
INV_Misc_Head_Elf_02|Laughing Sister's Hair; Severed Night Elf Head|
INV_Misc_Head_Gnoll_01|Severed Gnoll Head; Snargl's Snout; Create; Ultra Hogger; Giga Hogger|cosmic
INV_Misc_Head_Gnome_01|Pamela's Doll's Head; Leper Gnome Costume; Narain!; Scale Design Considerations|
INV_Misc_Head_Gnome_02|Leper Gnome Costume|
INV_Misc_Head_Human_01|Garrick's Head; Head of Bazil Thredd; Lescovar's Head; Kurzen's Head|baron arugal caliph falconcrest's fardel's firebeard's fredd's gallywix's longshore's marcel's or'kalar's otto's scorpidsting's thule's vancleef vardus
INV_Misc_Head_Human_02|Kenata's Head; Slush|
INV_Misc_Head_Kobold_01|Severed Kobold Head; Hunting Kobolds|
INV_Misc_Head_Murloc_01|Severed Murloc Head; Croaky's Head; Mudfin Murloc Head; Vile Fin Murloc Skin; Summon Murky|
INV_MISC_HEAD_ORC1_BRN|Kilgar's Head|
INV_Misc_Head_Orc_01|Tharil'zun's Head; Chok'sul's Head; Targ's Head; Muckrake's Head|blackhand defiant fel'dan's gan'zulah's gath'ilzogg glommus's kelris lord marez's mug'thol's nagaz nek'rosh's rend ribbly's shadow targorr zarmok
INV_Misc_Head_Quillboar_01|Great Goretusk Snout; Chief Sharptusk Thornmantle's Head; Severed Quilboar Head; Grim Fetish|
INV_Misc_Head_Scourge_01|Alaric's Head; A Talking Head; Sarilus Foulborne's Head; Head of Weldon Barov|instructor razuvious dep frostwhisper human ras
INV_Misc_Head_Tauren_01|Reanimated!; Partially Digested|
INV_Misc_Head_Tiger_01|Head of Bangalash; Cat Figurine; Glowing Cat Figurine; White Tiger Cub; Summon Ghost Saber; Call of Eskhandar|severed
INV_Misc_Head_Troll_01|Head of Jammal'an; Vejrek's Head; The Hexxer's Head; Severed Troll Head|ti'ik's zum'rah's
INV_Misc_Head_Troll_02|Zaeldarr's Head; Channeler's Head; Headhunter's Head|
INV_Misc_Head_Undead_01|Fenwick's Head; Head of Alexi Barov; Ambassador Malcin's Head; Darkreaver's Head; Undead Tracking; Detect Undead; Fear Resistance 4|gelhardt's rudolph
INV_MISC_HERB_01|Healing Herb; Bruiseweed; Riverweed; Mirkweed Pods|
INV_Misc_Herb_02|Moonpetal Lily; Lily Root; Grace of Earth; Vibrant Flower|
INV_Misc_Herb_03|Kingsblood; Serpentbloom; Wildvine; Find Herbs|
INV_Misc_Herb_04|Crystal Kelp Frond; Swiftthistle; Venom Fern Extract; Shimmerweed|enchanted fissure petal plant sea serrated shimmering sprouted
INV_Misc_Herb_05|Okra; Bathran's Hair; Morrowgrain; Gloom Weed|clippings grass heart reed woven
INV_MISC_HERB_06|Torment Vine; Lake Skulker Moss; Lake Creeper Moss; Fel Moss|akiris cave delicious fungus lord mire mold moonroot reed seaweed
INV_Misc_Herb_07|Rot Blossom; Earthroot; Musquash Root; Senggin Root; Razorlash Root; Rooted|tuber blueleaf bogling dart heart horrible rootcore sample scarlet whipweed
INV_Misc_Herb_08|Hops; Khadgar's Whisker; Fertile Bulb; Timberling Seed; Greenhouse|heart wild
INV_Misc_Herb_09|Bloodvine; Mistletoe|
INV_Misc_Herb_10|Silverleaf; Green Tea Leaf|
INV_Misc_Herb_11|Stranglekelp|
INV_Misc_Herb_11a|Bloodkelp|
INV_Misc_Herb_12|Fadeleaf; Evoroot; Mature Fel Moss|
INV_Misc_Herb_13|Arthas' Tears; Doom Weed|
INV_Misc_Herb_14|Blindweed|
INV_Misc_Herb_15|Goldthorn; Incendia Agave; Thorny Vine; Woven Ivy Necklace; Overgrowth|fir firestarter wyrmtail
INV_Misc_Herb_16|Gromsblood; Wound Poison; Wound Poison III|
INV_Misc_Herb_17|Purple Lotus|
INV_Misc_Herb_18|Sungrass; Seed of Life|
INV_Misc_Herb_19|Firebloom; Crimson Lotus; Fast-growing Flower; Darkmoon Flower|
INV_Misc_Herb_AzsharasVeil|Lady's Tear Moss|
INV_Misc_Herb_BlackLotus|Black Lotus; Fungal Bloom|
INV_Misc_Herb_DreamFoil||
INV_Misc_Herb_Dreamingglory|Photosynthesized|
INV_Misc_Herb_Felblossom|Lifebloom; Bloom|
INV_Misc_Herb_FelLotus|Star Lotus; Fel Infused Blossom|
INV_Misc_Herb_Felweed|Satyrweed Bulb|
INV_Misc_Herb_FrostLotus|Hailspite Frostmoss|
INV_Misc_Herb_Goldthorn_Bramble|Thornwhip; Embedded Thorns|
INV_Misc_Herb_GraveMoss|Moonveil Moss|
INV_Misc_Herb_HeartBlossom|Demonsage|
INV_Misc_Herb_IceCap||
INV_Misc_Herb_JadeTeaLeaf|Verdant Leaves; Rustling Winds|
INV_Misc_Herb_KhdgWhskr_Stem|Plant Stem|
INV_Misc_Herb_MountainSilverSage|Mountain Silversage|
INV_Misc_Herb_Nightmareseed|Guardian of Nature; Bark of the Scale|
INV_Misc_Herb_Nightmarevine|Satyrweed Sample; Thorn Whip|
INV_Misc_Herb_NightmareVine_Stem|Nordrassil Root Cap; Uninfected Root Sample|
INV_Misc_Herb_Orbinid_Corrupted|Mote of Corruption|
INV_Misc_Herb_PlagueBloom|Tomb Weed|
INV_Misc_Herb_SansamRoot|Golden Sansam|
INV_Misc_Herb_Silkweed|Blooming; Bloom|
INV_Misc_Herb_SnowLily|Hyjal Silphium|
INV_Misc_Herb_TalandrasRose|Crimson Bladeleaf; Rosecap; Efflorescence|
INV_Misc_Herb_TiwlightJasmine_Petal|Duskweed Petal|
INV_Misc_Herb_TwilightJasmine|NOT USED|
INV_Misc_Herb_WldSteelBloom_Petal|Vengeful|
INV_Misc_Horn_01|Horn of Vorlus; Charred Horn; Horn of Echeyakee; Horn of the Frostwolf Howler; Fetish|defender handmade timbermaw woodcraft
INV_Misc_Horn_02|Galvanized Horn; Horns of Nez'ra; Horn of Hatetalon; Severed Horn of the Defiler; Call Gnolls|barkskin chillwind defender uncracked
INV_Misc_Horn_03|Relic Horn of Justice; Call of the Raptor; Margol's Horn; Margol's Gigantic Horn; Admiral's Hat; The Lion Horn of Stormwind; Horn of Lordaeron|angry awakening bounty dawn displacer harvest making now right tarnished temporal truth tusk umbrinoth ve'han voice you're
INV_Misc_Horn_04|Horn of Xelthos; Summon Ravenlock|
INV_Misc_Horn_05|Agamaggan's Roar; Left Tusk of Umbrinoth|
INV_Misc_Idol_01|Carved Stone Idol; Ancient Statuette; Pamela's Doll's Left Side; Pamela's Doll's Right Side|ogre
INV_Misc_Idol_02|Mathystra Relic; Rag Doll; Crude Charm; Pamela's Doll|punctured twilight voodoo
INV_Misc_Idol_03|Ghoul Rib; Skullsplitter Fetish; Maraudine Key Fragment; Atal'ai Artifact; Loa Altar|totem ancient murgut's qiraji venomous
INV_Misc_Idol_04|Idol of the Wild; Idol of the Ursine Twins|
INV_MISC_IDOL_05|Epoch's End|
INV_Misc_Key_01|Rusted Iron Key; Burning Key; Barrow Key; Dead-tooth's Key; Imprisonment|blood cage captain's cougar cuergo's gelkak's hexx's red scarlet top
INV_Misc_Key_02|Thundering Key; Velinde's Key; Claw Key; Gnome Camera Key|courtyard dalaran executioner's gelkak's gordok middle sewer
INV_Misc_Key_03|Dull Iron Key; Maury's Key; Shackle Key; Cresting Key; Lockpicking 5|postbox square coffer safe silver artifact booty bottom box crusaders' customer elders' equipment ezra festival gelkak's grimm's grimy joseph's keyring king's kolkar lane market month overseer's portcullis rackmore's relic row
INV_Misc_Key_04|Intrepid Strongbox Key; Small Brass Key; Burnished Gold Key; PVP - Horde Tower Plans|alliance deed mine cage compound door golden gordok headed inner lion rackmore's
INV_Misc_Key_05|Wooden Key; Tiny Bronze Key; Bamboo Cage Key; Khadgar's Unlocking|
INV_Misc_Key_06|Benedict's Key; Ignition Key; Tiny Iron Key; Workshop Key; Khadgar's Unlocking|chest dalson james' outhouse salem's toolbox
INV_Misc_Key_07|Silixiz's Tower Key; Panther Cage Key; Shipwreck Cache Key; Gnarlpine Stash Key|scryer's
INV_Misc_Key_08|Tazan's Key; Shadowforge Key; Arcanite Skeleton Key; Azure Key; Opening Azure Bag|coffer scarab brittle cliffspring greater reliquary
INV_Misc_Key_09|Sister's Half-Key|
INV_Misc_Key_10|Prison Cell Key; Crescent Key; Brother's Half-Key; Lady Sesspira's Key|
INV_Misc_Key_11|Defias Tower Key; Dark Keeper Key; Dragonspine Key; Felstone Field Cauldron Key; Skeleton Key; Unlocking; Burying|agamand artifact captain's coffer compound fenris gordok gronok's hameya's haunt isle krol'dok lamora's relic shackle storage truesilver twilight writhing
INV_Misc_Key_12|Tiny Copper Key; Grimesilt Outhouse Key; Dalson Cabinet Key; Clearcutter Key; Khadgar's Unlocking; Melt Key|
INV_MISC_KEY_13|Key to the City; Dalson's Tears Cauldron Key; Gahrron's Withering Cauldron Key; Golden Skeleton Key|shackle storehouse
INV_Misc_Key_14|Console Key; Key to Searing Gorge; Tiny Silver Key; Viewing Room Key; Khadgar's Unlocking|
INV_Misc_Key_15|Twin Key; Rusted Cage Key; Ornate Shackle Key|
INV_Misc_KobyssTools_KnifeTrap_Color3|Trapper's Workbench|
INV_Misc_Lantern_01|Broken Electro-lantern; Relic of the Light; Everglow Lantern; Cenarion Beacon; Moonlit Lantern; Mooncandle Lantern; Moonlight Lantern|elune's
INV_Misc_LeatherFelhide|Smoldering Hide of the Beast; The Beast's Hide|
INV_Misc_LeatherScrap_01|Aged Kodo Hide; Chimera Leather; Camp Tent|
INV_Misc_LeatherScrap_02|A Clue to Sander's Treasure; Aged Gorilla Sinew; Rugged Leather|
INV_Misc_LeatherScrap_03|Final Clue to Sander's Treasure; Light Leather; Kodo Skin Scroll; Bundle of Hides|
INV_Misc_LeatherScrap_04|Flayed Demon Skin|
INV_Misc_LeatherScrap_05|Medium Leather; Mosshoof Hide|
INV_Misc_LeatherScrap_06|Thin Kodo Leather|
INV_Misc_LeatherScrap_07|Heavy Leather; Spiced Beef Jerky|
INV_Misc_LeatherScrap_08|Another Clue to Sander's Treasure; Thick Leather; Inscribed Kodo Leather; Resilient Sinew|bat spined wing
INV_Misc_LeatherScrap_10|Fel Leather|
INV_Misc_LeatherScrap_11|No Slip SAF-T Padding|
INV_Misc_LeatherScrap_13|Irradiated Leather Scraps; Fel Hide|
INV_Misc_LightCrystals|Pylon Powered|
INV_MISC_Lockbox_1|Indari's Offering|
INV_Misc_LuckyMoneyEnvelope|Lucky Red Envelope|
INV_MISC_MAGNET|EZ-Thro Magnetic Displacer|
INV_Misc_Map02|Wanted Notice|
INV_Misc_Map03|Hillsbrad Treasure Map; Explorers' League Drawing Kit; Interesting Landmark|
INV_Misc_Map06|Dark Iron Map|
INV_Misc_Map07|Explorers' League Cartographer's Kit|
INV_Misc_Map09|Primitive Drawing; Scrap of Parchment|
INV_Misc_Map_01|Captain Sander's Treasure Map; Bloodsail Charts; Maiden's Folly Charts; Spirit of Silverpine Charts|attack bijou's bristleback cuergo's curled dirt dun durotar elwynn frostwolf information maps morogh parchment plans stained teldrassil tirisfal
INV_Misc_MissileLarge_Blue|Large Blue Rocket|
INV_Misc_MissileLarge_Green|Large Green Rocket|
INV_Misc_MissileLarge_Purple|Large Purple Rocket|
INV_Misc_MissileLarge_Red|Large Red Rocket|
INV_Misc_MissileLarge_White|Large White Rocket|
INV_Misc_MissileLarge_Yellow|Large Yellow Rocket|
INV_Misc_MissileLargeCluster_Blue|Large Blue Rocket Cluster|
INV_Misc_MissileLargeCluster_Green|Large Green Rocket Cluster|
INV_Misc_MissileLargeCluster_Purple|Large Purple Rocket Cluster|
INV_Misc_MissileLargeCluster_Red|Large Red Rocket Cluster|
INV_Misc_MissileLargeCluster_White|Large White Rocket Cluster; Lucky Rocket Cluster; Lunar Fortune|
INV_Misc_MissileLargeCluster_Yellow|Large Yellow Rocket Cluster|
INV_Misc_MissileSmall_Blue|Small Blue Rocket|
INV_Misc_MissileSmall_Green|Small Green Rocket|
INV_Misc_MissileSmall_Purple|Small Purple Rocket; Perpetual Purple Firework|
INV_Misc_MissileSmall_Red|Small Red Rocket|
INV_Misc_MissileSmall_White|Small White Rocket|
INV_Misc_MissileSmall_Yellow|Small Yellow Rocket|
INV_Misc_MissileSmallCluster_Blue|Blue Rocket Cluster|
INV_Misc_MissileSmallCluster_Green|Green Rocket Cluster|
INV_Misc_MissileSmallCluster_Purple|Purple Rocket Cluster|
INV_Misc_MissileSmallCluster_Red|Red Rocket Cluster|
INV_Misc_MissileSmallCluster_White|White Rocket Cluster|
INV_Misc_MissileSmallCluster_Yellow|Yellow Rocket Cluster|
INV_Misc_MonsterClaw_01|Putrid Claw; Small Claw; Vulture Talon; Hand of Dagun|severed bat crawler hatefury leg mangled monstrous sarkoth's wicked
INV_Misc_MonsterClaw_02|Curved Raptor Talon; Curved Basilisk Claw; Grenka's Claw; Silithid Talon; Guile of the Raptor; Dragon Tracking; Zergling|claws destroy egg chromatic devilsaur mithril sawtooth snapper unstable
INV_Misc_MonsterClaw_03|Retractable Claw; Fangore's Paw; Maggot Eye's Paw; Stalker Claws; Swipe; Frenzy; Eskhandar's Rage|bear high right warlord's bagh effect great improved nakh premier savage severed sharp voodoo
INV_Misc_MonsterClaw_04|Gnoll Paw; Huge Gnoll Claw; Bloody Bear Paw; Mangy Claw; Furbolg Form; Sharpened Claws; Ferocity|high left warlord's cougar eskhandar flatland large overlord prairie precise premier prowler rake ror's scavenger sleeper spirit trophy wolf yowler's
INV_Misc_MonsterClaw_05|Dire Wolf Paw|
INV_Misc_MonsterFang_01|Prowler Teeth; Dire Wolf Fang; Worgen Fang; Ghoul Fang; Serpentbloom Snake; Tooth and Claw|bat spider bear besseleth's bhag'thera bloody coyote crag deadmire's githyiss gorilla ishamuhale's large moonstalker morphaz poisoned renataki's rock sabertooth scorched shrike skullsplitter stalker tusk
INV_Misc_MonsterFang_02|Command: Bite!|
INV_Misc_MonsterHead_01|Gobbler's Head; Firefin Snapper; Deviate Fish; Hetaera's Bloodied Head|bloated
INV_Misc_MonsterHead_02|Wrathtail Head; Oil Covered Fish; Snapshot of Gammerita; Hetaera's Beaten Head; Summon Baby Murloc (Blue); Summon Baby Murloc (Green); Summon Baby Murloc (Orange)|mightfish pound 103 ahi feralas large pink purple raw
INV_Misc_MonsterHead_03|Raw Glossy Mightfish; Cooked Glossy Mightfish; Lifelike Mechanical Toad; Bloated Glossy Mightfish; Parasitic Serpent; Summon Parasitic Serpent; Baby Murloc|dance
INV_Misc_MonsterHead_04|Mirefin Head; Oily Blackmouth; Savory Deviate Delight; Hetaera's Bruised Head|bloated
INV_Misc_MonsterHorn_01|Dreamsworn Horn|
INV_Misc_MonsterHorn_03|Severed Legashi Horn|
INV_Misc_MonsterHorn_05|Velvet of Kala'th's Horn; Shalla'kal's Whisker|
INV_Misc_MonsterHorn_08|Felhound Spike|
INV_Misc_MonsterScales_01|Flecked Raptor Scale; Daggerspine Scale; Scale of Old Murk-Eye; Prismatic Basilisk Scale|wing naga shell snapjaw altered brilliant crocolisk darter delicate deviate dragon elder feathery fey frenzy glistening hatecrest hide insect iridescent perfect sample skin sprite thunderhawk wings
INV_Misc_MonsterScales_02|Dull Frenzy Scale; Torn Murloc Fin; Vile Fin Scale; Crocolisk Skin|brittle charged chipped crystalized deviate fragment gaiter husk large molting nether raptor river rough scales scorpid slimy smooth wing young
INV_Misc_MonsterScales_03|Underbelly Whelp Scale; Bundle of Crocolisk Skins; Giant Crocolisk Skin; Snapjaw Crocolisk Skin; Dragonscale Leatherworking|basilisk cloak fin sample shell acceptable black deviate dirty electrified encrusted gahz'rilla's hardened heavy jadespine kodo large lizard murloc plainstrider ripped scarab scorpid shed singed tail thick tortoise uncracked untested
INV_Misc_MonsterScales_04|Cracked Dragon Molting; Thick Scaly Tail; Dream-Infused Dragonscale; Rough Lizard Hide|raptor thicket
INV_Misc_MonsterScales_05|Heavy Silithid Carapace; Tail Sweep; Copy of Tail Sweep; Worm Sweep|
INV_Misc_MonsterScales_06|Shimmering Basilisk Skin; Heavy Silithid Husk|
INV_Misc_MonsterScales_07|Speckled Shell Fragment; Juju Might; Scale of Onyxia; Black Dragonscale; Unholy Might|dark refined shed spine weathered
INV_Misc_MonsterScales_08|Black Whelp Scale; Shiny Fish Scales; Greater Dragon Slayer 25; Greater Beast Slayer 25; Searing Scales|
INV_Misc_MonsterScales_09|Juju Chill; Blue Dragonscale; Master Sergeant's Insignia; Colossus of Zora's Husk|premier pristine scale
INV_Misc_MonsterScales_10|Awbee's Scale; Handful of Shifting Scales; Moondragon Scale|
INV_Misc_MonsterScales_11|Turtle Scale; Basilisk Scale; Juju Power; Green Dragonscale|dreamscale
INV_Misc_MonsterScales_12|Green Whelp Scale; Webbed Pterrordax Scale; Wavethrasher Scales; Colossus of Ashi's Husk; Basilisk Skin|dragonscale dream touched
INV_MISC_MONSTERSCALES_13|Juju Guile; Silithid Carapace Fragment; Silithid Chitin; Flawless Black Dragonscale; Twilight|
INV_Misc_MonsterScales_14|Light Silithid Carapace; Wing Buffet; Frost Arrow|
INV_Misc_MonsterScales_15|Searing Tongue; Juju Ember; Senior Sergeant's Insignia; Red Dragonscale; Shard of the Gods; Shard of the Scale|basilisk colossus crimson husk premier pristine redstone regal's
INV_Misc_MonsterScales_16|Red Whelp Scale; Webbed Diemetradon Scale; Arikara Serpent Skin; Incendosaur Scale|
INV_Misc_MonsterScales_17|Worn Dragonscale; Silvery Claws; Juju Flurry; Juju Escape|scale brilliant broken chitin chromatic crystal dragon healthy infused silithid
INV_Misc_MonsterSpiderCarapace_01|Fist-sized Spinneret; Hard Spider Leg Tip; Crisp Spider Meat; Snapped Spider Limb; Chemical Peel; Roach Shift; Spider's Kiss|summon broken brood carcass cracked crawler crystal dripping gooey hair harvester's head mandible palp plagueland pristine scorpid shaft shell silithid small solid termites thick twitching yauj
INV_Misc_MonsterTail_01|Long Soft Tail; Woodpaw Gnoll Mane; Oily Chimaera Hair; Tuft of Fox Fur; Foxtail Ward|
INV_Misc_MonsterTail_02|Soft Bushy Tail; Fine Loose Hair; Tuft of Gnome Hair; Wushoolay's Mane|foxtail fur renalard's ward
INV_Misc_MonsterTail_03|Ghost Hair Thread; Bristly Whisker; Coarse Gorilla Hair; Long Tail Hair; Poison Stinger; Stinger Spray|best eating flesh katoom's lure nightcrawlers shalla'kal twilight worm
INV_Misc_Moosehoof_Fel|Crushing Stomp|
INV_Misc_NagaFemale|Ca'zass's Head|
INV_Misc_NagaMale|Lord Sarthiss' Head|
INV_Misc_Necklace_Feather09|Feathered Charm Necklace|
INV_Misc_Net_01|Large Rope Net; Deprecate Snare Kit; Gnomish Net-o-Matic Projector; Hunting Net; Trap; Citizen's Arrest; Wrangled|brittle tangled
INV_Misc_Noose_01|Apple Rope; Sutara's Lasso; Climbing Rope; Silithid Darter; Lasso Target|enforce law tied wrangle
INV_Misc_Note_01|Sully Balloo's Letter; Lorgalis Manuscript; Journal Page; Scrap of Paper; Open Letter|formula craftsman's writ enchant weapon lesser gloves bracer parchment agility greater potion power boots minor cloak leather spirit superior chest intellect strength oil protection shield healing stamina elixir heavy mana
INV_MISC_NOTE_02|Fandral's Message; Defias Shipping Schedule; Certificate of Thievery; Sealed Description of Thredd's Visitor; Reading Aloud|writ craftsman's pledge potion signed deed leather report runecloth secrecy thorium duty eel field greater major nixx's oglethorpe's overspark's pants papers protection wicked announcement apprentice's arcane armor armorfish arms artisan's
INV_Misc_Note_03|Kravel's Parts Order; Dalaran Status Report; Middle Map Fragment; Lost Thunderbrew Recipe|advanced armorsmithing card half letter library volume autograph bottom cipher fishing gryshka's herbs ironforge jaina's label loyalty page pledge ransom shipping shredded singed stormwind top torn trip undercity wastewander waylaid
INV_Misc_Note_04|Super Reaper 6000 Blueprints; Fuel Regulator Blueprints; Bottom Half of Advanced Armorsmithing: Volume III; Top Half of Advanced Armorsmithing: Volume III|digested elaren's journal loyalty notes page partially pledge ritual shadowsworn stormwind
INV_Misc_Note_05|Astor's Letter of Introduction; Insect Analysis Report; Upper Map Fragment; Thermaplugg's Safe Combination; Marching Orders; Restore Journal Page; Languages|barely entry legible message decoded loyalty pledge tablet ba'so blackrat's caer charred confidential crumpled cutty's darrow debunking deed emily fishing iii legends lies myths notes orgrimmar pact ragged rog'mar scrap
INV_MISC_NOTE_06|Green Hills of Stranglethorn - Page 1; Kravel's Scheme; Damp Diary Page (Day 4); Damp Diary Page (Day 512)|manual shredder operating notes apprentice azora memorandum rubbing rune advanced armorsmithing encrypted half orders plans samophlange simple volume apothecary barrens battle best beth'amara blueprints bottom cairne's combination crumpled darnassus debug
INV_Misc_NoteFolded1a|Folded Parchment|
INV_Misc_NoteFolded2b|Bloody Note|
INV_Misc_NoteScript1c|Essene's Note|
INV_Misc_NoteScript2a|Advertising License Application|
INV_Misc_NoteScript2b|Advertising License Application|
INV_Misc_NoteScript2d|Fel Ash Experimentation Notes; Add Sign|
INV_Misc_NoteScript2e|Blood and Battle|
INV_MISC_Number_1||
INV_MISC_Number_2||
INV_MISC_Number_3||
INV_MISC_Number_4||
INV_Misc_Orb_01|Spirit Relic; Stone of the Tides; Tranquil Orb; Tor'gan's Orb; Summon Tiny Green Dragon; Cleansing|sphere arcane astral counterweight fallen fragment globe hibernal iron ivy large ley moonstone philosopher's soran'ruk sorcerer spellbinder trelane's vital water
INV_Misc_Orb_02|Raven Claw Talisman; Iron Pommel; A Sparkling Stone; Fel Orb; Alchemists Stone; Crystal of Zin-Malor; Sayge's Dark Fortune of Strength|damage agility alchemist's armor combatant draconic energy icon intelligence linkue mystical resistance silksand spirit stamina star
INV_Misc_Orb_03|Charged Soulstone; Eye of Paleth; Relic Stone of Piety; Filled Soul Gem; Scry on Azrethoc; Shiny Bauble; Aquadynamic Fish Attractor|glowing power source althalaxx ancestral arathor baubles befouled bloodstone bright broken button celestial charger's dar'orahil dragonslayer's eating ember enthralled flesh gatekeeper's hope increased intricate key life mannoroc master necklace noh'orahil
INV_Misc_Orb_04|Midnight Orb; Ogre's Monocle; Cursed Eye of Paleth; Soul Gem; Death Capsule|soulstone infernal charger's cleansed conjurer's dull ephemeral essence fragment greater lesser lost major minor nightsky soran'ruk souls sphere storm twilight
INV_Misc_Orb_05|Pyrestone Orb; Orb of Fire; Father Flame; Elunarian Sphere; Summon Tiny Red Dragon; Power Surge; Incendiary Orb|az'olgothal bead beaded boulder core corestone darkmist demonic des detonation everburning eye figurine righteous singed spirit yashiro's
INV_Misc_Orb_Blue|Orb of Mystic Insight|
INV_Misc_Organ_01|Large Venom Sac; The Embalmer's Heart; Heart of Mokk; Black Drake's Heart; Amorous Timer, Standard; Make Offering|avelina's awak basilisk beating cleansed corma's dalin's direhorn forsaken hungerer's isaac's isha legacy matriarch's panther prairie razorflank's sacred searing shadow stag still stormheart's tainted taragaman timberling traitor's wolf
INV_Misc_Organ_02|Small Venom Sac; Discolored Worg Heart; Hardened Tumor; Bear Gall Bladder|wolf beast bile bloodfury charged duct fel gland groddoc highperch immature lightning liver lizard moss mossy pridewing pristine putrid raptor remains ripper's riptear's sample samples silithid tainted thunder trogg twined
INV_Misc_Organ_03|Corrupted Brain Stem; Felhound Brain; Basilisk Brain; Gorishi Queen Brain; Increased Intellect; Reinforced Willpower; Tapped Mind|silithid hive'ashi hive'regal hive'zora
INV_Misc_Organ_04|Goretusk Liver; Mistvale Giblets; Kodo Liver; Ironfur Liver|sac venom bear huge kurinnaxx's organs putrescent venoxis's
INV_Misc_Organ_05|Boar Intestines; Plainstrider Kidney; Beast Entrails|
INV_Misc_Organ_06|Bloodscalp Ear; Small Flame Sac; Venomtail Poison Sac; Thunderhawk Saliva Gland; Smother|hearts bat blasted boar courser forked gargantuan glands gorishi healthy heart heavy leg lovers' lung mudrock pheromone pure ravasaur scent scorpid stinglasher's swollen tongue tumor venom
INV_Misc_Organ_08|Big Ball o' Bait|
INV_Misc_Organ_10|Vacant Heart; Cleanse Heart|
INV_Misc_Organ_11|Venom-dripping Heart; Iron Stomach|
INV_Misc_OrganMass_Color1|Putrescent Wolf Organs|
INV_Misc_OrnateBox|Snellig's Snuffbox; Ornate Bronze Lockbox; Heavy Bronze Lockbox; Iron Lockbox|consumables fire gear raid resist steel box container eternium gems jewelry junk kum'isha's leather mithril more plate reinforced small southsea strong thorium treasure
INV_Misc_PaperBundle01a|Parcel of Mail|
INV_Misc_PaperBundle03e|Parcel of Mail|
INV_Misc_PaperPackage01a|Bundle of Lion Pelts; Bundle of I'lalai Findings; Misplaced Package|
INV_Misc_PaperPackage01c|Package of Pristine Pelts|
INV_Misc_Pelt_01|Shadowcat Hide; Primal Bat Leather|
INV_Misc_Pelt_02|Thick Wolfhide; Patch of Tainted Skin|
INV_Misc_Pelt_03|Tuft of Gorilla Hair; Sleek Bat Pelt; Thick Yeti Fur; Devilsaur Leather|
INV_Misc_Pelt_04|Primal Tiger Leather|
INV_Misc_Pelt_05|Patch of Duskwing's Fur; War Paint Wrap; Soft Nightsaber Pelt|
INV_Misc_Pelt_06|Frostsaber Leather; Living Rot|
INV_Misc_Pelt_07|Prideclaw Pelt|
INV_Misc_Pelt_09|Fluffy Wolf Fur; Pristine Leopard Pelt; Chillwind Chimaera Fur; Renalard's Tuft|
INV_Misc_Pelt_11|Faintly Glowing Leather|
INV_Misc_Pelt_12|Rustleaf Fox Tail|
INV_Misc_Pelt_13|Grease-Matted Fur|
INV_Misc_Pelt_Arctic_02|Warm Fur|
INV_Misc_Pelt_Bear_01|Patch of Fine Fur; Thick Furry Mane; Mountain Cougar Pelt; Cured Thick Hide|lecraft rabbit
INV_Misc_Pelt_Bear_02|Cured Medium Hide; Durotar Tiger Fur; Bear Shawl; U'cha's Pelt|alterac frostwolf lion prized ram
INV_Misc_Pelt_Bear_03|Duskbat Pelt; Cured Rugged Hide; Thick Hide; Survival of the Fittest; Thicker Hide|
INV_Misc_Pelt_Bear_Ruin_01|Frostmaw's Mane; Thick Hide; Mutilated Rat Carcass; Un'Goro Gorilla Pelt; Enter the Emerald Dream; Ruins Near Xavian|
INV_Misc_Pelt_Bear_Ruin_02|Rugged Hide; Rotting Bear Carcass; Beast Slaying|
INV_Misc_Pelt_Bear_Ruin_03|Ruined Cat Pelt; Demon Scarred Cloak; Plague-Infested Quilboar Mane; Plagued Flesh Sample|
INV_Misc_Pelt_Bear_Ruin_04|Dig Rat; Rage Scar Yeti Hide|
INV_Misc_Pelt_Bear_Ruin_05|Ruined Leather Scraps; Duskbat Wing; Soft Patch of Fur; Torn Furry Ear|bat hair meaty warbear
INV_Misc_Pelt_Boar_01|Unconscious Dig Rat; Shadowstalker Scalp; Bloodscalp Scalp; Thick Yeti Hide|pesterhide pristine
INV_Misc_Pelt_Boar_02|Pristine Yeti Hide; Perfect Yeti Hide; Toughened Boar Hide|
INV_Misc_Pelt_Boar_Ruin_01|Ruined Boar Pelt|
INV_Misc_Pelt_Boar_Ruin_02|Medium Hide; Spotted Hyena Pelt|
INV_Misc_Pelt_Boar_Ruin_03|Centipaar Insect Parts; Un'Goro Stomper Pelt; Frayed Abomination Stitching|
INV_Misc_Pelt_Wolf_01|Yeti Fur; Cured Light Hide; Fine Moonstalker Pelt; Bundle of Furs; Skinning; Apprentice Skinning; Journeyman Skinning|artisan expert
INV_Misc_Pelt_Wolf_02|Wendigo Mane; Familiar Hide; Cured Heavy Hide; Un'Goro Thunderer Pelt|chakuyak's darkhound
INV_Misc_Pelt_Wolf_Ruin_01|Squashed Rabbit Carcass; Fresh Carcass; Fresh Zhevra Carcass|
INV_Misc_Pelt_Wolf_Ruin_02|Light Hide; Ruined Wolf Pelt|
INV_Misc_Pelt_Wolf_Ruin_03|Ruined Dragonhide; Ruined Bat Hide; Heavy Hide; Stag Meat|hyena sample acceptable bloody deviate fur tuft untested
INV_Misc_Pelt_Wolf_Ruin_04|Ruined Pelt; Echeyakee's Hide; Bloody Tuft of Fur; Coyote Pelt|ombassa's
INV_Misc_Petbiscuit_01|Inevitable Doom|
INV_Misc_Pipe_01|Hickory Pipe; War Horn Mouthpiece; Laden Dew Gland; Sneezing Fit; Krazek's Drug|
INV_Misc_Plant_01|Shadeleaf; Dewy Lasher Frond|
INV_Misc_Plant_02|Pop-Up Shrub; Herbal Soil Poultice; Fresh Pine Needles; Poorly Camouflaged|
INV_Misc_Plant_03|Broken Frond of Celastrus|
INV_Misc_Platnumdisks|Miniature Platinum Discs|
INV_Misc_PocketWatch_01|Nifty Stopwatch; Gnomish Universal Remote; Kim'Jael's Compass; Toast; Relentless Dead; Blessing of Theradras|acceleration bolt bronze chronomantic controller fervor healing precise soulflayer's temporal timer timing
INV_Misc_PocketWatch_02|Furlbrow's Pocket Watch; A Simple Compass; Smotts' Compass; Gyrochronatom; Enchanted Stopwatch; Timer; Resting|andorhal large small
INV_Misc_PocketWatch_03|Crude Pocket Watch; Deadwind Cage "Key"; Ancient Runestone; Overclocked; Working Overtime|
inv_misc_potiona2|Superior Spellblasting Potion|
inv_misc_potiona3|Superior Mender's Potion; Toxin Study|
inv_misc_potiona5|Vial of Animal Blood|
inv_misc_potiona6|Superior Frenzy Potion|
inv_misc_potionsetb|Everlasting Silvermoon Shimmerwine|
inv_misc_potionsetC|Lesser Spellblasting Potion|
inv_misc_potionsetE|Lesser Mender's Potion|
inv_misc_potionsetF|Lesser Frenzy Potion|
INV_Misc_Powder_Black|Solid Blasting Powder|
INV_Misc_Powder_Feliron|Gnomeregan Fallout; Fel Ash|
INV_Misc_Powder_Green|Marn's Warding Incense; Ancestry Warding|
INV_Misc_Powder_Iron|Calcified Excrement; Rock Garden; Heart of Ash|
INV_Misc_Powder_Purple|Flash Powder|
INV_Misc_Powder_Tin|Shimmering Grave Dust; Holy Salts; Consecrated Holy Salts|
INV_Misc_Primitive_ring08|Tusk Ring|
INV_Misc_PunchCards_Red|Adventure Admission|
INV_Misc_PunchCards_White|SAF-T Tabs|
INV_Misc_PunchCards_Yellow|Gnomeregan Archival Data|
INV_Misc_QirajiCrystal_01|Yellow Qiraji Resonating Crystal; Arcane Weakness; Summon Yellow Qiraji Battle Tank; Summon Flawless Yellow Qiraji Battle Tank|energize energized powering
INV_Misc_QirajiCrystal_02|Red Qiraji Resonating Crystal; Fire Weakness; Summon Red Qiraji Battle Tank; Bonus Difficulty - Exalted (Red)|energize energized flamebreak flawless powering talisman
INV_Misc_QirajiCrystal_03|Green Qiraji Resonating Crystal; Nature Weakness; Summon Green Qiraji Battle Tank; Bonus Difficulty - Friendly (Green)|c'thun energize energized essence flawless powering
INV_Misc_QirajiCrystal_04|Blue Qiraji Resonating Crystal; Frost Weakness; Summon Blue Qiraji Battle Tank; Bonus Difficulty - Honored (Blue)|energize energized flawless powering
INV_Misc_QirajiCrystal_05|Black Qiraji Resonating Crystal; Shadow Weakness; Summon Black Qiraji Battle Tank; Bonus Difficulty - Revered (Purple)|
INV_Misc_QuestionMark|Unknown Reward; Pocked Black Box; Reindeer; Stacking; Informed|find quest
INV_Misc_Quiver_01|Light Leather Quiver; Embroidered Scabbard|
INV_Misc_Quiver_02|Heavy Quiver|
INV_Misc_Quiver_03|Hunting Quiver; Ancient Sinew Wrapped Lamina|
INV_Misc_Quiver_04|Quiver of the Night Watch|
INV_Misc_Quiver_06|Harpy Hide Quiver|
INV_Misc_Quiver_07|Quickdraw Quiver|
INV_Misc_Quiver_08|Matriarch Quiver|
INV_Misc_Quiver_09|Light Quiver; Small Quiver|
INV_Misc_Quiver_10|Medium Quiver|
INV_Misc_RaptorTalon|Shriekling Talons|
INV_Misc_Ribbon_01|Warsong Gulch Ribbon of Sacrifice|
INV_Misc_Root_01|Briarthorn; Wild Thornroot; Lasher Root|
INV_Misc_Root_02|Liferoot; Large Basilisk Tail; Inscribed Bark; Totemic Clan Ring; Rootbound Agony; Briarwood Reed|antler courser perfect wild
Inv_Misc_Rope_01|Aggor's Belt; Caught Sheep|
INV_MISC_RUNE_01|Swiftfeather Token; Blessed Relic; Rune of Nesting; Worn Stone Token; Hearthstone; Bly's Band's Escape; A Place Very Homelike|dream dreamscape flight hearth insurance medallion parasomnia share sigil stormwind strom tablet will
INV_Misc_Rune_02|Tablet Shard; Sigil of Thoradin; Tablet of Ryun'eh; Token of Thievery; Rune of Duty|encrypted etched hallowed necrotic runestone simple verdant
INV_Misc_Rune_03|Sigil Fragment; Sigil of the Hammer; Runes of Summoning; Glyphs of Summoning; Teleport; Summon Arcane Elemental|clutch crystallized foresight note
INV_Misc_Rune_04|First Mosh'aru Tablet; Tablet of Kurniya; Third Mosh'aru Tablet; Demonic Rune; Dark Rune|blackfathom golm heart insignia lieutenant's sharpening sixth stone
INV_MISC_RUNE_05|Enchanted Leather; Some Rune; Rune of Recall; Rune of Perfection; Rune of Fortune; Dust to Motes|keystone sending sigil titanic
INV_Misc_Rune_06|Simple Rune; Encrypted Rune; Hallowed Rune; Consecrated Rune; Metamorphosis Rune; Chest Rune Ability; Legs Rune Ability|specialization rage seal fire healing weapon affliction blade blood cat chaos cobra combat darkspear divine enriched focused fury hammer jungle light lodestone mastery power precision priest quick racial righteous shield
INV_Misc_Rune_07|Belnistrasz's Oathstone; Marshal Windsor's Lost Information; Scourge Data; Rune of the Guard Captain; Authority|mark warsong honor gulch heart modr outrider
INV_MISC_RUNE_08|Oathstone of Ysera's Dragonflight; Second Mosh'aru Tablet; Fourth Mosh'aru Tablet; Fifth Mosh'aru Tablet; Rune of Teleportation: Antechamber; Enter Hyjal; Exit Hyjal|seal raider's lucky relentless volunteer's down flee portals recall safety taken
INV_Misc_Rune_09|Frozen Rune; Rune of Teleportation: Frostwyrm's Lair; Heart of Neru; Runecarving|
INV_Misc_Rune_10|Portal of Summoning|
INV_Misc_Rune_11|Dormant Holy Rune|
INV_Misc_Rune_14|Darkspear Islands Mark of Honor|
INV_Misc_RunedOrb_01|Dreamstone|
inv_misc_savageleatherscraps|Burnt Page|
INV_Misc_SawBlade_01|Waterlogged Saw; Saw Blade; Loose Clearcutter Blade; Chaos Chopper|
INV_Misc_ScrewDriver_01|Bingles' Screwdriver|
INV_Misc_ScrewDriver_02|Gyromatic Micro-Adjustor; Portal Tuner Tuner|
INV_Misc_ScrollRolled02|Alexston's Reply|
INV_Misc_ScrollRolled02b|Kristof's Report|
INV_Misc_ScrollRolled04b|Thundris' Letter|
INV_Misc_ScrollUnrolled01b|Scribbled Directions to Sulfur Vents|
INV_Misc_ShadowEgg|Emerald Dreamcatcher; Atal'ai Stone Circle; Black Dragonflight Molt; Frenzied Dragonflight Molt; Shield Generator; Void Slam; Nullify|altered blood flame green infusion shadow shard skin summoning
INV_Misc_Shell_01|Shiny Seashell; Mysterious Fossil; Scallop Shell; Small Barnacled Clam|clams deviled goblin
INV_Misc_Shell_02|Thick-shelled Clam; Boiled Clams|
INV_Misc_Shell_03|Big-mouth Clam; Soft-shelled Clam; Clamlette Surprise; Boiled Clams; Goblin Deviled Clams|
INV_Misc_Shell_04|Flagongut's Fossil; Empty Sea Snail Shell|
INV_Misc_Shovel_01|Kobold Mining Shovel; Bent Spoon; Orwin's Shovel; Planting Shovel; Pulverize Corpse; Pulverized; Gardening|
INV_Misc_Shovel_02|Silver Spade; Shiny Dinglehopper|
INV_Misc_Skull_04|Gnawed Horse Skull|
INV_Misc_Slime_01|Gnoll Spittle; Threshadon Ambergris; Disarming Colloid; Nissa's Remains; Wretched!; Retch!; Wretched! IsIn Fog Checker|ichor venom sample acidic anti goo sap silithid spider basilisk blood bloodvenom corrosive creeper critter dew droplet droppings essence find gelatinous ghost gland glorp guano horror killer kraul merged monster
INV_Misc_Slime_02|Spittle; Whispering Horror Residue; Seeping Slime Essence|
INV_Misc_Spyglass_01|Ornate Spyglass; Aquadynamic Fish Lens; Scrying Scope; Lookout's Spyglass|apple
INV_Misc_Spyglass_02|Jon-Jon's Golden Spyglass; Discombobulator Ray; Crude Scope; Standard Scope|247x128 accurascope accurate biznicks deadly sniper
INV_Misc_Spyglass_03|Telescopic Lens; Broken Mirror; Super Snapper FX; Kim'Jael's Scope|
INV_Misc_Statue_06|Crude Wax Effigy|
INV_Misc_Statue_08|Carved Stone Trinket|
INV_Misc_Statue_10|Weathered Night Elf Artifact|
INV_Misc_StoneTablet_01|Simple Tablet; Rock Elemental Shard; Encrypted Tablet; Hallowed Tablet|rune fragment hunter's monster etched first glyphic inscribed markri obsidian second small tainted third
INV_Misc_StoneTablet_02|Indurium Flake; Tablet of Sael'hai; Black Stone; Dormant Runestone|
INV_Misc_StoneTablet_03|Ancient Moonstone Seal; Ancient Tablet; Tablet of Beth'Amara; Skeleton Key Mold; Goaz Stone|beckoning signet creation draconic dummies fire thunder water
INV_Misc_StoneTablet_04|Stone of Relu; Atal'ai Tablet; Tablet of Verga; Tablet of Jin'yael; Remote Detonate; Vigilant|beckoning crest fire key restored thunder treaty twilight understanding water
INV_Misc_StoneTablet_05|Tablet of Serpent Totem; Tablet of Molten Blast; Tablet of Agitating Totem; Tablet of Nullify Poison; Transmute: Arcanite; Transmute: Air to Fire; Transmute: Fire to Earth|iii lightning shock healing weapon resistance wave bolt chain flametongue frost shield stoneclaw strength water windfury flame mana nova restoration rockbiter searing stoneskin vii disease font magma nature spirit stream
INV_Misc_StoneTablet_06|Gnarlpine Totem|
INV_Misc_StoneTablet_07|Dense Stone|
INV_Misc_StoneTablet_08|Vosh'gajin's Snakestone; Fathom Core; Tablet of Manipulation|
INV_Misc_StoneTablet_10|Runic Stone; Tablet of Power; Fel-Tainted Rock; Highborne Research Tablet; Ancient Power|
INV_Misc_StoneTablet_11|Talisman of Ephemeral Power; Tablet of Healing Wave X; Tablet of Strength of Earth Totem V; Tablet of Grace of Air Totem III|flame shock
Inv_Misc_SummerFest_BrazierOrange|Fire Festival Fury|
INV_Misc_SurgeonGlove_01|Deft Digits|
INV_Misc_SymbolofKings_01|Symbol of Kings; Threat of Arrest|
INV_Misc_TabardPVP_01|Private's Tabard|
INV_Misc_TabardPVP_02|Scout's Tabard|
INV_Misc_TabardPVP_03|Knight's Colors|
INV_Misc_TabardPVP_04|Stone Guard's Herald|
INV_Misc_TheGoldenCheep|Golden Statue|
inv_misc_thornnecklace|Thorn Seed|
INV_Misc_Thread_Eternium|Hyperconductive Arcano-Filament|
INV_Misc_ThrowingBall_01|Heavy Leather Ball|
INV_Misc_Ticket_Tarot_Beasts_01|Ace of Beasts; Two of Beasts; Three of Beasts; Four of Beasts|wilds eight five seven six
INV_Misc_Ticket_Tarot_BlueDragon_01|Darkmoon Card: Blue Dragon|
INV_MISC_TICKET_TAROT_ELEMENTAL_01|Ace of Elementals; Two of Elementals; Three of Elementals; Four of Elementals|dunes eight five seven six
INV_MISC_TICKET_TAROT_HEROISM_01|Darkmoon Card: Heroism|
INV_Misc_Ticket_Tarot_Lunacy|Opera Ticket|
INV_Misc_Ticket_Tarot_Maelstrom_01|Darkmoon Card: Maelstrom|
INV_Misc_Ticket_Tarot_Portal_01|Ace of Portals; Two of Portals; Three of Portals; Four of Portals|nightmares eight five seven six
INV_MISC_TICKET_TAROT_STACK_01|Beasts Deck; Warlords Deck; Elementals Deck; Portals Deck|dunes nightmares plagues wilds
INV_Misc_Ticket_Tarot_TwistingNether_01|Darkmoon Card: Twisting Nether|
INV_Misc_Ticket_Tarot_Warlord_01|Ace of Warlords; Two of Warlords; Three of Warlords; Four of Warlords|plagues eight five seven six
INV_Misc_Token_ArgentDawn|Insignia of the Dawn; Lesser Mark of the Dawn; Create Lesser Mark of the Dawn|
INV_Misc_Token_ArgentDawn2|Mark of the Dawn; Mark of the Champion; Create Mark of the Dawn|
INV_Misc_Token_ArgentDawn3|Greater Mark of the Dawn; Mark of the Champion; Knight's Seal of the Dawn; Squire's Seal of the Dawn; Create Greater Mark of the Dawn|aspirant's initiate's
INV_Misc_Token_ScarletCrusade|Insignia of the Crusade; Scarlet Banner; Paladin's Lament; Mage's Lament; Warrior's Lament|standard call high inquisition inspiration last priest's reborn stiltz's tide
INV_Misc_ToothA_01|Sharp Ursera Tooth|
Inv_Misc_Tournaments_banner_Dwarf|Phase Shift|
Inv_Misc_Tournaments_banner_Nightelf|Battlefield Genius|
Inv_Misc_Tournaments_banner_Orc|Battlemaster Supreme|
Inv_Misc_Tournaments_Symbol_NightElf|Battlefield Genius|
Inv_Misc_Tournaments_Symbol_Orc|Battlefield Genius|
INV_Misc_Toy_01|Discarded Doll|
INV_Misc_Toy_05|Arcanic Systems Manual|
inv_misc_treasurechest01b|Document Box|
Inv_misc_trinket6oIH_lanternA3|Wisplight Lantern; Mooncandle Lantern; Arcane Censer|
INV_Misc_Trophy_Argent|Repair Chalice|
inv_misc_uncutgemnormal1|Fel Crystal|
inv_misc_uncutgemsuperior6|Corrupted Tangleclaw Shard|
INV_Misc_Urn_01|Krazek's Fixed Pot; Relic of the Dead; Krazek's Crock Pot; Small Seaforium Charge|jar blasting blood carved imp incendia j'eevee's kel'thuzad large phylactery powder splode stone tainted vessel
inv_misc_volatileair|Minor Essence of the Four Winds; Lesser Essence of the Four Winds; Wind Blessed|
INV_misc_wailingbone|Tusks of the Unbroken|
INV_Misc_WartornScrap_Chain|Wartorn Chain Scrap; Scarlet Grasp|
INV_Misc_WartornScrap_Cloth|Wartorn Cloth Scrap; Necromantic Garb; Gelkis Necromantic Garb; Ghastly Cloth|
INV_Misc_WartornScrap_Leather|Wartorn Leather Scrap|
INV_Misc_WartornScrap_Plate|Wartorn Plate Scrap; Reflective Scrapmetal|
INV_Misc_Weathermachine_01|Power Recycler; Recycled Power|
INV_Misc_Web_01|Silken Tomb; Coiled Gallows; Fixate|binding webs
INV_Misc_Web_02|Transformative Cocoon; Cursed Webbing|
INV_Misc_WolfFoot_brown|Hoarder's Foot|
INV_Misc_Wrench_01|Gnomish Tools; Arclight Spanner; Bingles' Wrench; Tork Wrench; Throw Wrench; Widget Volley; Print Threat Per Target Periodic|tool crowbar mending northridge stolen trusty yaely's
INV_Misc_Wrench_02|Slagtree's Lost Tools|
INV_Mount_SpectralWolf|Mistrot|
INV_Mushroom_01|Lunar Fungus|
INV_Mushroom_02|Death Cap|
INV_Mushroom_03|Raw Black Truffle|
INV_Mushroom_05|Dried King Bolete; Galeswept Forestshroom; Rotflesh Mushroom|
INV_Mushroom_06|Poisonous Mushroom; Violet Tragan|
INV_Mushroom_07|Bloodcap|
INV_Mushroom_08|Spongy Morel; Ghost Mushroom|
INV_Mushroom_09|Magenta Fungus Cap; Hyacinth Mushroom; Fungal Spore Cluster; Summon Spore; Mycosis|
INV_Mushroom_10|Mudsnout Blossoms; Scaber Stalk|
INV_Mushroom_11|Red-speckled Mushroom; Mystic Mushroom|
INV_Mushroom_12|Underwater Mushroom Cap|
INV_Mushroom_13|Forest Mushroom Cap|
INV_Musket_01|Portable Bronze Mortar; Inlaid Mithril Cylinder; Mithril Tube; Goblin Mortar; Flamethrower|antique gun thro
INV_Musket_02|Flare Gun; Doomsday Flare; Elune's Candle; Quick Draw|
INV_Musket_03|Standard Issue Flare Gun; Gun Specialization; En Garde!|
INV_Musket_04|Smithing Tuyere; Firework Launcher; Gun Power; Minigun; Mortar|axe blunderbuss create explosion rocket shot
INV_NullLotus_Void|Death Lotus|
INV_Nullstone_Shadow|Shadow Sphere|
INV_Obliterum_Ash|Fel-Tainted Remains; Fel Ash Sample|
INV_Offhand_1H_CreepyBouquet_B_01|Benevolent Bouquet; Rejected Roses; Create Bouquet|
INV_Offhand_1H_UlduarRaid_D_01|Tangled Causality; Chronostatic Preservation; Time Step|bearimy form human timey
INV_Offhand_Naxxramas_D_01||
INV_Orange_SporeCreature2|Spore Cloud; Explosion|
INV_Ore_Arcanite_01|Shimmering Molten Mineral; Chromatic Protection; Chromatic Protection: Fire; Chromatic Protection: Nature|essence frost shield
INV_Ore_Arcanite_02|Blue Pearl; Orb of Power; Elune's Tear; Oracle Crystal; Aqua Shell; Unstable Bubble; Bubble Beam|corrupted draenethyst flawless fury molten sphere
INV_Ore_Blackrock_Ore|Golem Heart|
INV_Ore_Copper_01|A Gold Tooth; Sign of the Earth; A Pretty Rock; Orthas' Favorite Gold Tooth|
INV_Ore_Elethium_Nugget|Pitchblende|
INV_Ore_Eternium|Amethyst Expulsion|
INV_Ore_Ethernium_01|Magnetic Scrap|
INV_Ore_GhostIron|Spectral Iron Ore|
INV_Ore_Gold_01|Gold Nugget|
INV_Ore_Iron_01|Rethban Ore; Atal'ai Tablet Fragment; Elemental Earth; Stolen Ore|
INV_Ore_Ironclaw_Corrupted|Cracked Crab Pincer|
INV_Ore_ManticyteNugget|Bauxite|
INV_Ore_Mithril_01|Indurium Ore; Sample of Indurium Ore; Smoldering Coal; Dark Iron Ore|cold
INV_Ore_Mithril_02|Mary's Looking Glass|
INV_Ore_Oxxein|Heavy Thorium Ore|
INV_Ore_Platinum_01|Starsilver Ore|
INV_Ore_Pyrite_Nugget||
INV_Ore_Thorium_01|Incendicite Ore; Lesser Bloodstone Ore; Deepstrider Tumor; Umbral Ore|artifact elunite essence incendius mysterious samha
INV_Ore_Thorium_02||
INV_Ore_Tin_01|Coal; Unidentified Ore; Smoky Iron Ingot; Lead Ore; Throw Rock|
INV_Ore_TrueSilver_01|Giant Silver Vein|
INV_PachimaraPet|Pachimari; Summon Pachimari|
INV_Pandacub_c60_Black|Panda Collar; Summon Panda|
INV_Pant_Armor_Skybornec60_D_01|Patchwork Leggings; Thendal Apprentice's Pants; Thendal Novice's Pants; Thendal Survivalist's Pants|grove scoundrel's warrior's
INV_Pant_Cloth_Skybornec60_B_01|Shadowgale Pants|
INV_Pant_Leather_Skybornec60_B_01|Well-Worn Pants; Tracker's Pants|
INV_Pant_Mail_Skybornec60_B_01|Elite Peacekeeper's Leggings; Peacekeeper's Legguards; Highlands Mail Legguards|
INV_Pants_01|Apprentice's Pants; Acolyte's Pants; Heavy Woolen Pants; Novice's Pants|leggings tuxedo black burial frostsaber ghostweave pale sacred trousers
INV_Pants_02|Recruit's Pants; Squire's Pants; Footpad's Pants; Neophyte's Pants|leggings leather rogue trousers darkmantle green kilt rugged trapper's big blademaster brawler's britches canopy chimeric cloth colorful covered cross dog dust embossed epic fine gnollhide greasy guardian hakama hunter hunter's
INV_Pants_03|Scalemail Pants; Chainmail Pants; Worn Mail Pants; Laced Mail Pants; Orcish War Leggings|chain legguards legionnaire's scale beastmaster's copper five legs light outrider's thunders archer's augmented barkmail battleworn black brass brigandine bronze brutal captain's cavalry cobalt crusher double dragonscale fire flimsy gnoll guard
INV_Pants_04|Golden Scale Leggings; Mithril Plate Pants; Ornate Mithril Pants; Light Plate Pants; Talusguard; Krol'dok Speed|legplates premier marshal's general's legguards warrior green heroism lamellar legs soulforge thorium alliance bejeweled bronze captain's centurion chevalier dark enchanted epic icebane imperial iron knight luminous mortarplate platemail pvp runic
INV_Pants_05|Frontier Britches; Harvester's Pants; Green Iron Leggings; Dragonflight Leggings|dragonscale laquered legguards legplates living paint plate war wooden
INV_Pants_06|Cured Leather Pants; Ragged Leather Pants; Worn Leather Pants; Lucky Trousers|leggings premier legguards marshal's dragonhide captain's general's knight legionnaire's dreadweave frost plate beasthide cindercloth dreamhide green kodohide lamellar lizardhide lunarhide mooncloth satin sorcerer's voidcloth wyrmhide brown chevalier crimson deerhide dryleaf
INV_Pants_07|Padded Pants; Sturdy Cloth Trousers; Mesh Pants; Handstitched Linen Britches|general's leggings premier satin stromgarde dreadweave dusky felweave leather librarian magus mystic operative ripped sarong silk silken
INV_Pants_08|Warped Leather Pants; Urchin's Pants; Embroidered Pants; Night Watch Pantaloons; Petrolspill|leggings silk legguards legs premier captain's deathmist feralheart knight legionnaire's marshal's virtuous azure frostweave guststorm kilt shadowhide skirt treetop
INV_Pants_09|Dwarven Cloth Britches; Rough Leather Pants; Frayed Pants; Canvas Pants|premier leggings legguards mail legionnaire's black brightcloth cuirboulli dark flatmail gardening horde lace legs linked linkmail mageweave pvp rawhide reinforced ringmail runecloth scalemail stormshroud tough wizardweave
INV_Pants_10|Cracked Leather Pants; Russet Pants; Swampland Trousers; Stalking Pants|leggings artisan's captain's chain chainmail knight legguards premier undertow
INV_Pants_11|Knitted Pants; Patchwork Pants; Calico Pants; Brocade Pants; Legwraps of Gathering Flame|legguards legionnaire's premier satin captain's knight silk leather simple trousers kilt linen magus nightscape pious shadoweave silken tapered
INV_Pants_12|Tattered Cloth Pants; Thick Cloth Pants; Crochet Pants; Smooth Leather Pants|leggings scorpid barbaric britches cured dragonscale heavy sedgeweed shan staghide thero tough wicked
INV_Pants_13|Thick Leather Pants; Mistspray Kilt; Gryphon Rider's Leggings; Stormcloth Pants|beggar's durability lightstep mooncloth rancher's trousers windshear
INV_Pants_14|Heavy Weave Pants; Stamped Trousers; Wild Leather Leggings; Blooded Pants|
INV_Pants_Cloth_02|Doomcaller's Trousers; Bloodsail Pants; Engrave Pants - Between the Eyes; Engrave Pants - Blade Dance; Engrave Pants - Envenom|aura avenger's boots brain commanding cutty's earth exemplar flanking freeze hand inspiration kill mastery rebuke rune sacrifice serpent shadowfiend shadowstep shield shot shout sniper spread starsurge strike training way
INV_Pants_Cloth_05|Shadowhide Leggings; Runed Stygian Leggings; Frostfire Leggings; Plagueheart Leggings|silk faith outrider's sentinel's
INV_Pants_Cloth_06|Cenarion Reservist's Pants|
INV_Pants_Cloth_07|Trousers of the Oracle|
INV_Pants_Cloth_08|Enigma Leggings; Elderwild Pants; Nightsaber Leggings|
INV_Pants_Cloth_09|Marshal's Dreadweave Leggings; Premier Marshal's Dreadweave Leggings|
INV_Pants_Cloth_14|Bloodvine Leggings|
INV_Pants_Leather_01|Cenarion Reservist's Leggings; Genesis Trousers|
INV_Pants_Leather_07|Deathdealer's Leggings|
INV_Pants_Leather_12|Outrider's Leather Pants; Sentinel's Leather Pants|
INV_Pants_Leather_21|Polar Leggings|
INV_Pants_Mail_04|Onyx Embedded Leggings|
INV_Pants_Mail_08|Cenarion Reservist's Legguards|
INV_Pants_Mail_10|Leggings of the Ursa; Stormcaller's Leggings|
INV_Pants_Mail_11|Striker's Leggings|
INV_Pants_Mail_15|General's Mail Leggings; Blue Dragonscale Leggings; Redemption Legguards; Cryptstalker Legguards; Bitter Cold|premier marshal's dreamwalker earthshatter flatmail icy linked linkmail ringmail scale scalemail
INV_Pants_Mail_16|General's Chain Legguards; Premier General's Chain Legguards|
INV_Pants_Mail_17|Marshal's Chain Legguards; Acolyte's Chain Leggings; Premier Marshal's Chainmail Legguards|
INV_Pants_Plate_02|Avenger's Legguards|
INV_Pants_Plate_03|Conqueror's Legguards|
INV_Pants_Plate_04|Blessed Plate Leggings|
INV_Pants_Plate_05|Strangely Glyphed Legplates; Dreadnaught Legplates; Bonescythe Legplates|
INV_Pants_Plate_11|Legplates of Blazing Light|
INV_Pants_Plate_15|Sentinel's Lamellar Legguards; Azerothium Legplates|
INV_Pants_Plate_16|Premier Emboldened Legs Seal|
INV_Pants_Plate_18|Cenarion Reservist's Legplates|
INV_Pants_Plate_20|Outrider's Plate Legguards; Sentinel's Plate Legguards|
INV_Pants_Plate_21|Darksoul Leggings|
INV_Pants_Wolf|Dwarven Leather Pants; Dirty Leather Pants; Tanned Leather Pants; Patched Leather Pants|leggings battered devilsaur forest handstitched hewn hidden kodo rough skin troll warbear woolies zombie
INV_ParrotPirateMount_Blue|Parrotmorph|
INV_Pet_Achievement_CaptureAPetFromEachFamily|Summon Random Favorite Pet|
INV_Pet_BabyBlizzardBear|Spectral Bear Cub; Summon Spectral Bear Cub|
INV_Pet_BabyCrane|Galestrider Chick|
INV_Pet_BabyCrocodile_Toothy|Summon Baby Crocolisk; Summon Condor Hatchling|
INV_Pet_BabyMurlocs_Blue|Azurky; Summon Azurky|
INV_Pet_BabyShark|Dread Bite; Shark Attack!|
INV_Pet_BlueMurlocEgg|Moonglow Dragonegg|
INV_Pet_Broom|Ogre Tooth Cleaner|
INV_Pet_Cats_BombayCat|Cat Familiar|
INV_Pet_Cockroach|Summon Cockroach; Summon Plagued Cockroach; Summon Undercity Cockroach|
INV_Pet_DiseasedBearCub|Improvised Weapon|
Inv_Pet_Frostwolfpup|Confuse Beast|
INV_Pet_LilSmoky|Summon Robot|
INV_Pet_MechanicalChicken|Mechanical Chicken|
INV_Pet_Mouse|Rat Familiar|
INV_Pet_PinkMurlocEgg|Abandoned Snapjaw Egg; Stormcrow Egg; Bloodtalon Matriarch Eggs; Perfect Razormaw Egg; Summon Gurky; Egg Thief|
INV_Pet_RatCage|Summon Whiskers|
INV_Pet_ScorchedStone|Titan Relic; Speedstone|
INV_Pet_Snowman|Summon Snowman|
INV_Pet_WardenOwl|Avatar of Vengeance; Mark of the Raven|
INV_Pet_Wisp_Purple|Awakened Wisp; Summon Wisp|
INV_Pick_01|Prospector's Pick|
INV_Pick_02|Kobold Excavation Pick; Gouging Pick; Mining Pick; Rock Chipper|jaron's tools
INV_Pick_03|Miner's Revenge; Ryedol's Lucky Pick; Honorary Picks; Brann's Trusty Pick|
INV_Poison_MindNumbing|Corroded Black Box; Sample of Zanzil's Altered Mixture; Ghost Dye; Gurubashi Mojo Madness|essence jeering minor oil souls spectre's wizard xandivious
INV_POTION_01|Holy Spring Water; Restoring Balm; Draught of Detect Lesser Invisibility; Holy Relic Water; Clam Chowder; Grow|bowl bubbling cleansing delight dew filled frenzy glory glue loch morning phlogiston really restorative ritual salve seers sticky vial
INV_Potion_02|Minor Rejuvenation Potion; Purple Dye; Barkskin Purification Tonic|
INV_Potion_03|Elemental Water; Nagmara's Vial; Nagmara's Filled Vial|
INV_Potion_04|Phial of Scrying; Free Action Potion; Talvash's Phial of Scrying|
INV_Potion_05|Ken'zigla's Draught; Draught of Greater Water Breathing; Anthion's Holy Water|
INV_Potion_06|Embalming Ichor; Rot Hide Ichor; Sample Ichor; Elixir of Wisdom; Lesser Intellect; Carrying Unstable Potion|faustin's mixture mudsnout nature protection serum truth
INV_Potion_07|Satyr Blood; Living Action Potion; Greater Healing Potion; Living Free Action|
INV_Potion_08|Darkhound Blood; Minor Magic Resistance Potion; Nitroglycerin; Thunder Lizard Blood; Summon Virulent Blood of Agamaggan|anacondra cobrahn hatefury morphaz ogre pythas serpentis tannin vial
INV_Potion_09|Potion of Fervor; Holy Protection Potion; Pink Dye; Greater Holy Protection Potion|quinn's
INV_Potion_10|Orendil's Cure; Lydon's Toxin; Jade Phial; Filled Jade Phial; Lesser Intellect; Greater Intellect; Elixir of Endless Growth|giant purification
INV_Potion_100|Brilliant Mana Oil; Conductive Shield Coating|
INV_Potion_101|Enchanted Repellent|
INV_Potion_103|Lesser Wizard Oil|
INV_Potion_104|Wizard Oil|
INV_Potion_105|Brilliant Wizard Oil|
INV_Potion_106|Minor Arcane Elixir|
INV_Potion_107|Lesser Arcane Elixir|
INV_Potion_108|Lesser Arcane Elixir; Elixir of the Ironside|
INV_Potion_109|Greater Arcane Elixir; Guided Buoyancy Accelerant; Elixir of the Honey Badger|
INV_Potion_11|Red Dye; Bethor's Potion; Vial of Innocent Blood; Fire Sapta|immolation murky oil
INV_Potion_110|Elixir of the Mage-Lord|
INV_Potion_112|Potion of Experience - Level 60; Elixir of Alacrity|
INV_Potion_113|Elixir of Minor Spirit|
INV_Potion_114|Elixir of Lesser Spirit|
INV_Potion_115|Elixir of Spirit|
INV_Potion_116|Elixir of Greater Spirit|
INV_Potion_119|Potion of Experience - Level 38|
INV_Potion_12|Oil of Olaf; Fishliver Oil; Flask of Stormwind Tawny; Green Dye; Draught of Tongues; Creeping Pain; Creeping Anguish|musk filled pheromone sapta adder apothecary deer dog earth prairie rabbit sampler vial agent antidote beverage big blood bomb bottle cleansing cliffspring cluster create cuely's doomwarder dreadmist drinking elixir empty
INV_Potion_120|Magic Resistance Potion|
INV_Potion_124|Wild Honey|
INV_Potion_126|Lesser Mageblood Elixir|
INV_Potion_128|Lesser Cleric's Elixir|
INV_Potion_13|Cleansing Water; Frost Vial; Partially Filled Vessel; Light of Elune; Swim Speed|sapta air backus' etched lewt moonwell murky phat phial protection purified
INV_Potion_134|Distilled Demonic Essence|
INV_Potion_136|Toxic Coagulant; Intoxicating Venom|
INV_Potion_137|Mageblood Elixir; Mana Regeneration|
INV_Potion_138|Noxious Poison|
INV_Potion_139|Dreamjuice; Cleric's Elixir|
INV_Potion_14|Tourmaline Phial; Filled Tourmaline Phial; Draught of Dream Vision; Restored Healing Potion|
INV_Potion_15|Invisibility Liquor; Bottle of Zombie Juice; Troll Sweat; Crystal Phial; Water Walking; Deep-Sea Waders; Winterspring Shroud|empty sampler air blue cliffspring draught dreadmist dye etched falls flask mojo murky peak sapta shrouding
INV_Potion_150|Greater Cleric's Elixir|
INV_Potion_16|Fire Protection Potion; Yelmak's Potion|
INV_Potion_160||
INV_Potion_161|Elixir of Ferocity|
INV_Potion_163|Elixir of Insight; Elixir of the Whale|
INV_Potion_164|Elixir of the Owl|
INV_Potion_165|Elixir of Sages|
INV_Potion_166|Elixir of Cunning|
INV_Potion_167|Blood of the Lightbringer; Empty Reliquary|
INV_Potion_168|Greater Mageblood Elixir|
INV_Potion_17|Enchanted Water; Filled Crystal Phial; Tear of Grief; Salty Scorpid Venom; Nitrous Boost; Blessed Moonwell Water; Restored Mana Potion|breathing draught drops ketharas' purest remaining remnants vial
INV_Potion_18|Lesser Invisibility Potion; Amethyst Phial; Violet Powder; Filled Amethyst Phial; Unstable Cask|
INV_Potion_19|Vial of Spider Venom; Lurker Venom; Creeping Pain; Creeping Anguish; DONOTREUSE; Drink Disease Bottle; Instant Toxin|elixir concoction blood coalesced flask regret venomous agony capture corrupt crawler dead draught echo essence forest goo jar mixture mojo mucus mystery nightglow ooze releasing shadow speak stratholme suffering throw
INV_Potion_20|Frost Oil; Vial of Purest Water; Warosh's Mojo; Greater Frost Protection Potion; Squall-breakers Potion; Give Water|ectoplasm firewater frozen legashi moonglow moonwell tube
INV_Potion_21|Great Rage Potion; Filled Writhing Haunt Bottle; Bloodkelp Elixir of Resistance|
INV_Potion_22|Filled Flasket; Filled Felstone Field Bottle; Greater Nature Protection Potion; Larval Acid|unstable
INV_Potion_23|Shadow Oil; Greater Shadow Protection Potion; Elixir of Endless Experience|
INV_Potion_24|Rage Potion; Greater Fire Protection Potion; Blood of Innocents; Filled Cerulean Vial|
INV_Potion_25|Invisibility Potion; Troll Temper; Vial of Dire Water|
INV_Potion_26|Flask of Petrification; Gri'lek's Blood; Blessed Wizard Oil; Sludge Toxin|
INV_Potion_27|Hinott's Oil; Eau de Mixilpixil; Potion of Demon Slaying; Blood of the Black Dragon Champion|shadowy old
INV_Potion_28|Gift of Arthas; Hydrospawn Essence|
INV_Potion_29|Gorishi Queen Lure; Elixir of the Sages; Sheen of Zanza; Stable Ectoplasm; Permanent Sheen of Zanza|
INV_Potion_30|Arcane Elixir; Spirit of Zanza; Permanent Spirit of Zanza|
INV_Potion_31|Purification Potion; Swiftness of Zanza; Permanent Swiftness of Zanza; Lightning in a Bottle; Cure Poison|
INV_Potion_32|Cerebral Cortex Compound; Elixir of the Mongoose; Permanent Cerebral Cortex Compound|
INV_Potion_33|Videre Elixir; Blood of Heroes; Raging Beast's Blood; Scorched Ectoplasm; Summon Spirit of Summer; Dragonfire Potion|captured flame
INV_Potion_34|Minor Quinn's Potion; Wildvine Potion; Iverron's Antidote|
INV_Potion_35|Minor Discolored Healing Potion; Orange Dye; Filled Vial Labeled #1; Filled Cursed Ooze Jar|corrupted felwood sample
INV_Potion_36|Catseye Draught; Lesser Discolored Healing Potion; Elixir of Endless Opportunity|
INV_Potion_37|Felwood Slime Sample; Discolored Healing Potion; Major Discolored Healing Potion; Minor Discolored Healing Potion; Lesser Discolored Healing Potion|greater superior
INV_Potion_38|Fire Oil; Major Healing Draught; Greater Discolored Healing Potion|
INV_Potion_39|Superior Healing Draught; Combat Healing Potion; Superior Discolored Healing Potion|
INV_Potion_40|Elixir of Brute Force; Major Discolored Healing Potion; Mishandled Healing Potion|
INV_Potion_41|Hetaera's Blood; Filled Dalson's Tears Bottle; Mighty Rage Potion; Flask of Supreme Power|
INV_Potion_42|Elixir of Minor Fortitude; Filled Vial Labeled #2; Hive Wall Sample; Health|
INV_Potion_43|Elixir of Lesser Fortitude; Elixir of Lesser Intellect; Elixir of Endless Intellect; Health II|
INV_Potion_44|Shadow Protection Potion; Elixir of Fortitude; Elixir of Intellect; Health II|
INV_Potion_45|Elixir of Greater Fortitude|
INV_Potion_46|Tessa's Tonic|
INV_Potion_47|Major Rejuvenation Potion; Greater Arcane Elixir|
INV_Potion_48|Elixir of Shadow Power; Filled Gahrron's Withering Bottle; Flask of Chromatic Resistance|
INV_Potion_49|Minor Healing Potion; Perishable Minor Healing Potion|
INV_Potion_50|Lesser Healing Potion; Stormpike Soldier's Blood; Perishable Lesser Healing Potion; Elixir of Endless Power|
INV_Potion_51|Healing Potion; Perishable Healing Potion|
INV_Potion_52|Greater Healing Potion; Vessel of Dragon's Blood; Bloodkelp Elixir of Dodging|
INV_Potion_53|Superior Healing Potion; Draught of Detect Undead; Draught of Detect Demon|
INV_Potion_54|Major Healing Potion; The McWeaksauce Classic; Create; Restoration|
INV_Potion_55|Elixir of Fire Power; Potion of Experience - Level 57|
INV_Potion_56|Elixir of Minor Strength; Filled Vial Labeled #3; Filled Pure Sample Jar; Lesser Strength|
INV_Potion_57|Elixir of Ogre Strength; Satyrweed Tincture; Elixir of Endless Rapidity; Hissing Serum|
INV_Potion_58|Elixir of Strength; Lesser Strength; Great Strength|
INV_Potion_59|Elixir of Greater Strength|
INV_Potion_61|Elixir of the Giants|
INV_Potion_62|Limited Invulnerability Potion; Flask of the Titans; Elixir of Holy Power; Greater Firepower|
INV_Potion_63|Black Dye; Elixir of Minor Defense|
INV_Potion_64|Elixir of Lesser Defense; Cliffspring River Sample; Warsong Oil; Fish Oil; Armor|
INV_Potion_65|Elixir of Defense; Engineer's Ink; Armor|
INV_Potion_66|Cache of Zanzil's Altered Mixture; Elixir of Greater Defense; Unusual Flask; Greater Armor|
INV_Potion_67|Lesser Stoneshield Potion|
INV_Potion_68|Stonescale Oil|
INV_Potion_69|Black Blood of the Tormented; Greater Stoneshield Potion; Inert Potion|
INV_Potion_70|Minor Mana Potion|
INV_Potion_71|Lesser Mana Potion; Elixir of Endless Mana|
INV_Potion_72|Mana Potion|
INV_Potion_73|Greater Mana Potion; Tapped Dowsing Widget|
INV_Potion_74|Superior Mana Potion|
INV_Potion_75|Stratholme Holy Water|
INV_Potion_76|Vial of Blessed Water; Major Mana Potion; Aspect of Neptulon; Aqual Quintessence; Frost Power|diet elixir mcweaksauce
INV_Potion_77|Thistleshrub Dew; Filled Vial Labeled #4; Filled Tainted Ooze Jar; Pure Un'Goro Sample; Elixir of Minor Force|lashwater salve
INV_Potion_78|Minor Troll's Blood Elixir; Shadra's Venom; Elixir of Endless Healing|
INV_Potion_79|Lesser Troll's Blood Elixir; Un'Goro Slime Sample; Regeneration|
INV_Potion_80|Troll's Blood Elixir; Major Mana Draught|
INV_Potion_81|Superior Mana Draught; Combat Mana Potion|
INV_Potion_82|Darkspear Troll Mojo; Major Troll's Blood Elixir|
INV_Potion_83|Noggenfogger Elixir; Dreamless Sleep Potion; Greater Arcane Protection Potion; Eternal Quintessence|
INV_Potion_84|Empty Vial; Empty Cursed Ooze Jar; Empty Tainted Ooze Jar; Empty Pure Sample Jar|
INV_Potion_85|Leaded Vial; Empty Sampling Tube; Empty Firewater Flask; Empty Water Tube|sample cerulean coast coated farm gold jangolode jansen molsen stead
INV_Potion_86|Crystal Vial; Lesser Armor|
INV_Potion_87|Empty Thaumaturgy Vessel; Untapped Dowsing Widget; Imbued Vial; Drained Vessel|
INV_Potion_88|Empty Water Vial|
INV_Potion_90|Eridan's Vial; Hardened Flasket; Empty Felstone Field Bottle; Empty Dalson's Tears Bottle|gahrron's haunt withering writhing
INV_Potion_91|Elixir of Minor Agility; Unusual Ooze Vial; Lesser Agility; Minor Troll's Blood Elixir|
INV_Potion_92|Elixir of Lesser Agility; Winterfall Firewater; Distilled Firewater; Cleansed Firewater|
INV_Potion_93|Elixir of Agility; Lesser Agility; Greater Agility; Agility VIII|
INV_Potion_94|Elixir of Greater Agility|
INV_Potion_95|Swiftness Potion|
INV_Potion_96|Magnificent Trollshine|
INV_Potion_97|Fel Salve; Flask of Distilled Wisdom; Elixir of Nature Power; Potion of Experience - Level 23; Flametongue Weapon|
INV_Potion_98|Minor Mana Oil|
INV_Potion_99|Lesser Mana Oil|
INV_PotionC_1|Flask of Natural Aggression|
INV_PotionC_3|Flask of Natural Precision|
INV_PotionC_4|Flask of Natural Swiftness; Flask of Natural Accuracy|
INV_PotionC_5|Flask of Natural Accuracy|
INV_PotionD_2|Spellblasting Potion|
INV_PotionD_3|Frenzy Potion|
INV_PotionD_6|Mender's Potion|
INV_PotionE_2|Major Mender's Potion|
INV_PotionE_4|Major Spellblasting Potion|
INV_PotionE_6|Major Frenzy Potion|
INV_PotionF_1|Greater Frenzy Potion|
INV_PotionF_3|Greater Mender's Potion|
INV_PotionF_4|Greater Spellblasting Potion|
INV_PVPWarHorse_Scarlet|Stampede|
INV_Qiraj_BindingsCommand|Qiraji Bindings of Command|
INV_Qiraj_BindingsDominance|Qiraji Bindings of Dominance|
INV_Qiraj_CarapaceOldGod|Carapace of the Old God; Corpsefeeder's Carapace; EZ-Thro Shell|
INV_Qiraj_DrapeMartial|Qiraji Martial Drape; Omni Diffusion Armor|
INV_Qiraj_HiltOrnate|Qiraji Ornate Hilt|
INV_Qiraj_HiltSpiked|Qiraji Spiked Hilt|
INV_Qiraj_HuskOldGod|Husk of the Old God|
INV_Qiraj_JewelBlessed|Splinter of Atiesh|
INV_Qiraj_JewelGlyphed|Jewel of the Guard Captain; Stolen Power|
INV_Qiraj_OuroHide|Ouro's Intact Hide|
INV_Qiraj_RingCeremonial|Qiraji Ceremonial Ring|
INV_Qiraj_RingMagisterial|Qiraji Magisterial Ring|
INV_Qiraj_SkinSandworm|Skin of the Great Sandworm; Camper's Lure; Summon Spawn of Grubthor|
INV_QirajIdol_Alabaster|Alabaster Idol|
INV_QirajIdol_Amber|Amber Idol|
INV_QirajIdol_Azure|Azure Idol|
INV_QirajIdol_Death|Idol of Death; Insight of the Qiraji|
INV_QirajIdol_Jasper|Jasper Idol|
INV_QirajIdol_Lambent|Lambent Idol|
INV_QirajIdol_Life|Idol of Life; Wooden Figurine; Soul of Iron|
INV_QirajIdol_Night|Idol of Night; Lunar Idol; Unbalanced Idol; Eldarath Relic; Unbalanced Idol Moon; Unbalanced Idol Wild; Unbalanced Idol Dream|
INV_QirajIdol_Obsidian|Obsidian Idol|
INV_QirajIdol_Onyx|Onyx Idol|
INV_QirajIdol_Rebirth|Idol of Rebirth|
INV_QirajIdol_Sage|Idol of the Sage|
INV_QirajIdol_Strife|Idol of Strife; Finely Crafted Bust|
INV_QirajIdol_Sun|Idol of the Sun; Base of Atiesh|
INV_QirajIdol_Vermillion|Vermillion Idol; Illusionary Rot|
INV_QirajIdol_War|Idol of War|
INV_Ragnaros_Heart|Heart of Vek'zol|
INV_Relics_IdolofFerocity|Idol of the Heckler; Idol of the Dream; Idol of the Huntress; Howling Idol; Beastly Effigy; Idol of Feline Ferocity; Idol of Ursin Power|
INV_Relics_IdolofHealth|Idol of Health; Idol of Longevity|
INV_Relics_IdolofRejuvenation|Idol of the Moon; Idol of Shifting Tides; Swiftmend; Idol of Sidereal Wrath|
INV_Relics_LibramofGrace|Libram of Grace; Libram of Light; Steadfast Libram; Libram of Sanctity|
INV_Relics_LibramofHope|Libram of Discovery; Libram of Judgement; Libram of Blessings; Libram of Justice; Inspiration (Judgement); Libram of Banishment; Libram of Deliverance|alacrity holy invocation righteousness
INV_Relics_LibramofTruth|Libram of Fervor; The Dalaran Digest, Vol. 23; Enchanted Prayer Tome; Libram of the Exorcist|
INV_Relics_TotemofLife|Totem of Life; Totem of Flowing Water; Bulwark Icon; Dyadic Icon; Lithic Icon; Kajaric Icon; Clastic Icon|galvanic sulfurous voltaic altruist astral brimstone enchanted faith ichthyan symbol syzygic tempest ward
INV_Relics_TotemofRage|Totem of the Storm; Totem of Ancestral Protection; Totem of Charged Flames; Rebuke; Single-Minded Fury; Cries of Corrupted Ancestry|ancestors combo flowing magma strikes thunderous
INV_Relics_TotemofRebirth|Kajaric Icon; Battle Totem; Totem of Thunder; Totem of Pyroclastic Thunder; Totem of Elders; Idol of Primal Attraction|
INV_Robe_Armor_Skybornec60_D_01|Flowing Tunic; Grove Scoundrel's Shirt|
INV_RobotPet|Repair Bot|
INV_Rod_Adamantite|Ogre Lightning Rod|
INV_Rod_EnchantedAdamantite|Truesilver Conduit; Activated Ogre Lightning Rod; Plant Lightning Rod; Harness Lightning|
INV_Rod_EnchantedEternium|Shadow Infusion|
INV_Rod_EnchantedFelsteel|Rod of Deep Dominion|
INV_Rod_Eternium|Plagued Shot|
INV_Rod_Platinum|Nail|
INV_RoseBouquet01|Bouquet of Red Roses|
INV_Scarab_Bone|Ivory Scarab|
INV_Scarab_Bronze||
INV_Scarab_Clay||
INV_Scarab_Crystal|Tyler's Balanced Bobble|
INV_Scarab_Gold||
INV_Scarab_Silver||
INV_Scarab_Stone||
INV_Scroll_01|Deptecated White Stallion Summoning (Mount); Scroll of Intellect; Scroll of Spirit; Maybell's Love Letter|legend troll fragment totem iii notes spell torn agamaggan angling arcane beckoning bronzebeard cantation contract controlled create crumpled displacement felhunter first fourth gadrin's glyphs gramma guide healing imp manifestation mummies
INV_Scroll_02|Scroll of Strength; Scroll of Agility II; Remedy of Arugal; Ensorcelled Parchment; Divining Scroll Spell; Delete Me; Adaptability|fortune sayge's iii notes azsharan battle beckoning blackrock bloody celebras consecrated create crest deciphered divined documents endless firewater geomancy important insane kings legashi lessons messaging nagaz overwhelming partial pass plans
INV_Scroll_03|Recipe: Westfall Stew; Marshal McBride's Documents; Stormwind Armor Marker; Verner's Note; Diplomat; Bloodsail Admiral Title|pattern plans schematic boots gloves leggings potion chain briefing elixir task notes shoulders spell plate rocket report belt helm breastplate leather mithril filigreed shirt bag gauntlets saf black dragonscale green
INV_Scroll_04|Sam's Tome; Decrypted Letter; Thun'grim's Instructions; Stormpike Assault Orders; Leggings; Gloves, Shoulders, or Boots; Specialize in Bracers|pattern plans scarlet adaptive grovekeeper justice spiritcaller glory augur's conviction huntsman's infiltrator's soldier's belt spaulders gauntlets grips handguards legguards mantle pauldrons recipe schematic cloak demonheart flask girdle greaves grimstitch manaflare
INV_Scroll_05|Pattern: Rich Purple Silk Shirt; Knowledge: Defias Disguise; Knowledge: South Seas Pirate Disguise; Knowledge: Dark Iron Dwarf Disguise; Create Scroll|plans leggings recipe thorium black breastplate core darkrune enchanted girdle gloves helm runed schematic stygian armor boots bracers chain destroyer dragonscale felcloth fiery flight insight kit race sageblade swift ticket
INV_Scroll_06|Pattern: Fine Leather Boots; Pattern: Fine Leather Gloves; Pattern: Dark Leather Tunic; Recipe: Elixir of Minor Agility|plans schematic azure belt cloudy shoulders mail scorpid pants armor leggings bracers gauntlets iron helm gustwoven potion skyforged stormsewn windraveled mender's skycaller's blue thorium defender's hood red vest brawler's goggles
INV_Scroll_07|Scroll of Stamina; Scroll of Protection II; Scroll of Protection III; Divining Scroll; Fading Knowledge; Litany of Light|secret note notes plans spell beckoning bundle create endless fiery flux fortitude glowing gordunni harpy mending partial raschal's report reports scepter screed secrecy spatial torn
INV_Scroll_08|Brown Horse Summoning; Furlbrow's Deed; Fine Parchment; Fizsprocket's Clipboard|advertisement blinding consecrated ezra faded grimm's grocery hive'regal lesser light list mending neeka's note photograph report rubbing scrolls spatial tattered warosh's zizplink's
INV_Scroll_09|Hive'Ashi Rubbing; Secrets of the Dreamers; Scroll of Spatial Mending; Torn Spell Notes|
INV_Scroll_10|Town Meeting Notice; Autographed Picture of Tigule; Hive'Zora Rubbing; Twilight Page|
INV_Scroll_11|Scroll: KWYJIBO; Scroll: WUBBA WUBBA; Scroll: CWAL; Scroll: CHAP BALK WELLES; Character Title Unlock|letter recommendation mysterious 'darnassian' alchemy attax blacksmithing clef dost enchanting engineering foci forgot hoof keep kesa leatherworking longwalker lower lunate malah's omit orem peatchy ping radar rare report servichi shoobeedoop
INV_Scroll_12|Nar'thalas Almanac, Vol. 74; Scroll of Arcane Protection - Frost I; The Second Tablet of I'lalai; Tale of I'lalai in Zandali|
INV_Scroll_13|Scroll of Arcane Power I; Gimashi's Findings; Azore's Transcription; The Third Tablet of I'lalai; Legislate|
INV_Scroll_14|Scroll of Arcane Recovery I; The Fourth Tablet of I'lalai; Parchment of Chaos; Scroll: Wrath of the Swarm|
INV_Scroll_15|Goaz Scrolls; Scroll of Arcane Accuracy I; Translated Tale of I'lalai; Alchemy Certification; Redeem Certification|blacksmithing enchanting engineering leatherworking tailoring
INV_Scroll_16|Scroll of Arcane Protection - Fire I; The First Tablet of I'lalai; Seal of Armorcrafting|
INV_Seed_ArcaneEnergy|Lunar Trace|
INV_Seed_CrystallineWorldSoul|Prickly Pinecone|
INV_Seed_Normal|Seed of the Ancients|
INV_ShadeBeastMount_Gray|Ferocious Rush|
INV_Shadowflame_Debuff|Fractured Soul; Soul Sunder|
INV_Shadowflame_Nova|Soul Vigor|
INV_Shadowflame_Orb|Soul Tether|
INV_Shield_01|Deadskull Shield; Decimate|
INV_Shield_02|Gold Lion Shield; Grom'gol Buckler; Forcestone Buckler; Optomatic Deflector; Gold-plated|aegis battle dragonslayer's
INV_Shield_03|Banded Buckler; Wall Shield; Warrior's Shield; Rectangular Shield|barrier bastion box farholde grant's heavy large metal pavise pikeman plate twilight woodland
INV_Shield_04|Dull Heater Shield; Worn Heater Shield; Faerleia's Shield; Reflective Heater; Forsaken Skill: Defense; Bastion; Kirtonos Gargoyle Passive|kite blackened dwarven huntress' iron
INV_Shield_05|Reethe's Badge; Dwarven Defender; Crest of Darkshire; Furen's Favor; Shield Reflection; Shield Slam; Shield Mastery|grand marshal's aegis premier barricade fury guard light's lordaeron redpath's scarlet tower
INV_Shield_06|Kite Shield; Crested Heater Shield; Protective Pavise; Collection Plate; Shield Specialization; Inspiration; Defense Specialization|summon troops archer artillery bastion cavalry infantry issue mage priest protector sacred standard stormwind welding
INV_Shield_07|Pit Fighter's Shield; Studded Ring Shield; Raider's Shield; Painwalker Buckler|
INV_Shield_08|Goblin Land Mine; Engineer's Shield 1|
INV_Shield_09|Worn Wooden Buckler; Dented Buckler; Small Targe; Large Wooden Shield; Generic|round bark barrier battered battle bear bent blocking bone bramblebark charger's charging constable cpu cracked crag deathguard disk durability elementalist's fire guard hand hardened hewn militia owl's peacekeeper's pioneer plated
INV_Shield_10|Ringed Buckler; Reinforced Targe; Metal Buckler; Ornate Buckler; Polished Armor; Guardian's Durability|anchorhold basalt captain cobalt crested farseer's forgotten guardian ironplate lunar rackmore's vigilant visionary wheel
INV_Shield_11|Tower Shield; Deflecting Tower; Salbac Shield; Tribal Warrior's Shield|ironbark salvaged steelcap wooden
INV_Shield_13|Earthclasp Barrier; Skybreaker Bulwark; Sunderbark Vigil|
INV_Shield_14|Ruga's Bulwark|
INV_Shield_15|Tharg's Disk; Golden Flame; Attuned Dampener; Ornate Mirror|
INV_Shield_16|Driftmire Shield|
INV_Shield_17|Shield Mastery|
INV_SHIELD_18|Starshell; Prismatic Shell|
INV_Shield_19|High Warlord's Shield Wall; Premier High Warlord's Shield Wall; Premier High Warlord's Barricade; Crest of Retribution; Krol'dok Resolve; Ogre Dominance|arcane barrier defias elemental juggernaut meditation summon unearthed violet
INV_Shield_1H_Ironforge_C_01|Banner of Ironforge; Dwarven Tradeskill Signpost|
INV_Shield_1H_Lordaeron_D_01|Crest of Lordaeron|
INV_Shield_1H_RaidHyjalc60_D_01|Evergreen Shield; Bulwark of Lost Seasons|
INV_Shield_1H_ScarletCrusade_B_01|Scarlet Rally; Reborn Inspiration; Scarlet Bastion|dominion
INV_Shield_1H_Skybornec60_B_01|Highlands Defender's Shield; Windshaped Shield; Defender's Aegis|
INV_Shield_20|Lionheart|
INV_Shield_21|Clink Shield; Encrusted Silithid Object; Zukk'ash Carapace|
INV_Shield_22|Jagged Obsidian Shield|
INV_Shield_23|Blessed Qiraji Bulwark; The Burrower's Shell; Ahn'Qiraj Reward Buff (Melee - 20); Ahn'Qiraj Reward Buff (Caster - 20)|
INV_Shield_24|Wormscale Blocker|
INV_Shield_26|Festival Lantern; Protected by Shadows|
INV_Shield_37|Knockdown; Suzerain|
INV_Shield_48|Aegis; Righteous Shield|
INV_shield_garrison_a_01|Royal Aegis of Perenolde|
INV_Shield_Warrior_A_01|Defense of the Dragonflights|
INV_Shield_Zulgurub_D_02|Scale of the Tidebender|
INV_Shirt_01|Squire's Shirt; Neophyte's Shirt; Rugged Trapper's Shirt; Apprentice's Shirt|acolyte's
INV_Shirt_02|Thick Cloth Vest; Fine Cloth Shirt; Padded Armor; Brown Linen Shirt|
INV_Shirt_03|Singed Cloth Robe|
INV_Shirt_04|Twill Vest; Earthen Vest; Crimson Silk Vest|
INV_Shirt_05|Recruit's Shirt; Footpad's Shirt; Ragged Leather Vest; Worn Leather Vest|armor barkshell brown crochet flax linen mesh rags stained stonesplinter sweat tiller's tunic warped
INV_Shirt_06|Heavy Weave Armor; Patchwork Armor; Cracked Leather Vest; Dry Moss Tunic|reclaimer's robes
INV_Shirt_07|Dirty Leather Vest; Trapper's Shirt; Woven Vest; Grunt Vest|tunic armor banshee covered hakkari kossack lace nether pagan primal spore
INV_Shirt_08|Formal White Shirt; White Tuxedo Shirt; Ghostweave Vest; Bloodsail Shirt|archaeologist's gown
INV_Shirt_09|Red Mageweave Vest|
INV_Shirt_10|Knitted Tunic; Soft Leather Tunic; Whispering Vest|
INV_Shirt_11|Astral Knot Blouse|
INV_Shirt_12|Deckhand's Shirt; Simple Dress; White Woolen Dress; Exotic Silk Dress|
INV_Shirt_13|Thick Leather Tunic; Blue Overalls; Durability Chestpiece; Boorguard Tunic|ceremonial dress gown mastery tabard witchdoctor's
INV_Shirt_14|Thug Shirt; Russet Vest; Captain Sander's Shirt; Soft Wool Vest|
INV_Shirt_15|Crimson Hammersmith's Apron|
INV_Shirt_16|Calico Tunic; Rich Purple Silk Shirt|
INV_Shirt_17|Embroidered Armor; Cindercloth Gown|
INV_Shirt_Black_01|Tattered Cloth Vest; Stylish Black Shirt; Dark Silk Shirt; Black Swashbuckler's Shirt|tuxedo builder's demanding jacket master poise premo's uniform
INV_Shirt_Blue_01|Brocade Vest; Blue Linen Shirt; Stylish Blue Shirt; Blue Dinner Suit|
INV_Shirt_Green_01|Green Linen Shirt; Stylish Green Shirt; Green Holiday Shirt|
INV_Shirt_Grey_01|Canvas Vest; Gray Woolen Shirt; Common Gray Shirt|
INV_Shirt_GuildTabard_01|Guild Tabard; Tabard of Stormwind; Frostwolf Battle Tabard; Stormpike Battle Tabard|aidan arathor argent contest dawn defilers kirin project silverwing tor warsong winner's
INV_Shirt_Orange_01|Orange Martial Shirt; Orange Mageweave Shirt; Common Brown Shirt|
INV_Shirt_Purple_01|Lavender Mageweave Shirt; Purple Dinner Suit|
INV_Shirt_Red_01|Thin Cloth Armor; Red Linen Shirt; Stylish Red Shirt; Red Swashbuckler's Shirt|dinner mageweave pink sawbones suit
INV_Shirt_White_01|White Linen Shirt; White Swashbuckler's Shirt; Common White Shirt|
INV_Shirt_Yellow_01|Cross-stitched Vest; Bold Yellow Shirt; Bright Yellow Shirt|
INV_Shoulder_01|Broken Armor of Ana'thek; Black Dragonscale Shoulders; Champion's Chain Pauldrons; Champion's Dreadweave Shoulders|spaulders mantle premier satin defiler's highlander's commander's feralheart lamellar lieutenant plate shoulderpads confessor's darksoul felweave mooncloth plateau silken whitemane's zandalar
INV_Shoulder_02|Moonlit Amice; Imperial Plate Shoulders; Mooncloth Shoulders; Durability Shoulderpads|mantle premier marshal's silk commander's lieutenant champion's dreadweave field satin spaulders virtuous voidcloth breeze crystal ethereal invoker's magus orchid
INV_Shoulder_03|Brigand's Pauldrons; Twain's Shoulder; Cracked Silithid Carapace; Enforcer Pauldrons; Stoneskin|mantle shoulderpads deathdealer's doomcaller's enigma genesis oracle spaulders stormcaller's
INV_Shoulder_04|Intact Silithid Carapace; Tough Scorpid Shoulders; Champion's Mail Shoulders; Armored Chitin|premier pauldrons flatmail linked linkmail ringmail scalemail
INV_Shoulder_05|Silk Mantle of Gamn; Rough Bronze Shoulders; Mantle of Honor; Feathered Mantle|chain cultist desert durable elite faerie glorious stormshroud ternary twilight voodoo
INV_Shoulder_06|Patched Leather Shoulderpads; Mesh Mantle; Strapped Shoulderpads; Palm Frond Mantle|shoulders pauldrons aboriginal darkspear double earthen ironfeather lupine pads pagan stitched theramore woolen
INV_Shoulder_07|Blackrock Pauldrons; Laced Mail Shoulderpads; Linked Chain Shoulderpads; Reinforced Chain Shoulderpads|premier shoulders spaulders dragonhide epaulets general's rogue champion's darkmantle green kodohide pads warlord's wyrmhide bashing commander's double dreamhide epic frost grim heavy laminated leather lieutenant lunarhide mantle metal nightscape paint
INV_Shoulder_08|Rawhide Shoulderpads; Tough Leather Shoulderpads; Hardened Leather Shoulderpads; Thick Leather Shoulderpads|shoulders barbaric darkshire feral hillman's inscribed pads raptorclaw shoulderguards smooth spaulders
INV_Shoulder_09|Canvas Shoulderpads; Brocade Shoulderpads; Cross-stitched Shoulderpads; Silvered Bronze Shoulders|amice iron mantle crochet dark golden green interlaced luminescent mithril mystic's ornate pads reinforced ritual rose scale seer's twill woolen
INV_Shoulder_10|Field Marshal's Chain Spaulders; Beastmaster's Mantle; Soulforge Spaulders; Beastmaster's Shoulders|pauldrons blessed chainmail eternity plate premier
INV_Shoulder_11|Champion's Plate Pauldrons; Warlord's Plate Shoulders; Lieutenant Commander's Plate Shoulders; Premier General's Mortarplate Shoulders; Bonespike|hermit's pauldron
INV_Shoulder_12|Dark Leather Shoulders; Mithril Plate Shoulders|
INV_Shoulder_13|Shimmering Amice; Light Plate Shoulderpads; Buccaneer's Mantle; Volcanic Shoulders|argent
INV_Shoulder_14|Wrangling Spaulders; Champion's Leather Mantle; Redemption Spaulders; Cryptstalker Spaulders|shoulders commander's dreamwalker earthshatter glacial icy lieutenant premier scale shadowhide
INV_Shoulder_15|Overlinked Chain Shoulderpads; Snarkshaw Spaulders; Savage Mail Shoulders; Runic Leather Shoulders|pauldrons warrior green bloodsoul epic
INV_Shoulder_16|Arcmetal Shoulders; Icebane Pauldrons; Lieutenant Commander's Chain Shoulders; Golem Fitted Pauldrons|
INV_Shoulder_17|Zandalar Illusionist's Mantle; Zandalar Demoniac's Mantle|
INV_Shoulder_18|Green Silken Shoulders; Wild Leather Shoulders; Kaylari Shoulders; Blue Dragonscale Shoulders|pauldrons spaulders chain chainmail commander's lieutenant living plow premier sagebrush sylvan wood
INV_Shoulder_19|Warlord's Silk Amice; Duskwing Mantle; Armor Scraps; Warlord's Dreadweave Mantle|general's premier mail pauldrons satin defiler's felweave hakkari highlander's magus primal shawl silken timbermaw
INV_Shoulder_20|Dawnbringer Shoulders; PVP Plate Shoulder Alliance; Lieutenant Commander's Plate Pauldrons; Field Marshal's Lamellar Pauldrons|premier general's shoulderguards chevalier luminous scaled
INV_Shoulder_21|Runecloth Shoulders|
INV_Shoulder_22|Heavy Mithril Shoulder; Zandalar Predator's Mantle|
INV_Shoulder_23|Crimson Silk Shoulders; Barbaric Iron Shoulders; Red Mageweave Shoulders; Raider's Shoulderpads|mantle marshal's premier spaulders epaulets field frost beasthide commander's dragonhide dreadweave green leather lieutenant sorcerer's blood bloodspattered chain cloth crusader dreamhide epic felcloth festival fiery fire flarecore grand horde lunarhide
INV_Shoulder_24|Loreskin Shoulders; Shadowskin Spaulders; Highlander's Leather Shoulders; Highlander's Lizardhide Shoulders|defiler's epaulets
INV_Shoulder_25|Failed Flying Experiment; Black Mageweave Shoulders; Shadoweave Shoulders; Stormcloth Shoulders|shoulderpads leather premier spaulders commander's emboldened faith frostfire lieutenant plagueheart seal
INV_Shoulder_26|Emerald Peak Spaulders; Golden Mantle of the Dawn|
INV_Shoulder_27|Defender Spaulders; Scouting Spaulders; Azure Shoulders; Bandit Shoulders; Pauldrons of Shattered Summits|outrunner's
INV_Shoulder_28|Burnished Pauldrons; Bark Iron Pauldrons; Lieutenant Commander's Lamellar Shoulders; Premier Chevalier Shoulders|luminous scaled
INV_Shoulder_29|Sanguine Pauldrons; Warlord's Chain Shoulders; Warlord's Mail Spaulders; Zandalar Madcap's Mantle|premier general's marshal's five thunders bonescythe dreadnaught flatmail linked linkmail ringmail scalemail unrelenting
INV_Shoulder_30|Clouddrift Mantle; Arcanite Barding; Mantle of Wicked Revenge; Spaulders of Heroism|shoulders
INV_Shoulder_31|Blessed Arcanite Barding|
INV_Shoulder_35|Conqueror's Spaulders; Avenger's Pauldrons|
INV_Shoulder_36|Striker's Pauldrons|
INV_Shoulder_Plate_PVPDeathKnight_C_01|Shattered Pauldron of Rivendare|
INV_Sigil_Freya|Freya's Sigil; Sigil of Living Dreams|
INV_Sigil_Hodir|Enchanted Sigil: Flowing Waters|
INV_Sigil_Mimiron|Enchanted Sigil: Innovation|
INV_SkeletonSpinePet_Bone|Echoes of the Enraged|
INV_Skinning_80_BloodSoakedBone|Twilight Finger Bone; Skinned to the Bone|
INV_Skinning_SunlessCarapace2|Intact Raptor Hide|
INV_Skullsplitter|Deathblow|
INV_SmallAzeriteCluster|Windstone Cluster|
INV_Spear_01|Branding Rod; Roughshod Pike; High Warlord's Pig Sticker; Premier High Warlord's Pig Sticker; Spearing Strike|
INV_Spear_02|Nimboya's Laden Pike; Final Message to the Wildhammer; Devilsaur Barb; Omnuron's Spear; Wyvern Sting; Wyvern Strike; Poultry Precision (Guns) - Wyvern Sting|800m bows crossbows experiment
INV_Spear_03|Reforged Spear; Decisive Strike|
INV_Spear_04|Pitchfork; Ice Barbed Spear; Broken Bone Trident; Healing Stream Totem; Corrupted Healing Stream Totem; Temporal Anchor|
INV_Spear_05|Iron Pike; Iron Strut; Broken Spear; White Bone Spear; Whirling Barrage; Whirling Trip; Furious Fists|bloodsnout fighting fish nimboya's short stick striker unbalanced
INV_Spear_06|Soul Stained Pike; Blood Stained Pike; Heavy Spear; Fishing Harpoon; Polearms; Gnarled Harpoon; Headhunter's Barbed Spear|covered rot
INV_Spear_07|Blight; Dragonslayer's Lance; Aimed Shot; Poultry Precision (Guns) - Aimed Shot; Poultry Precision (Bows) - Aimed Shot|800m crossbows experiment
INV_Spear_08|Darkspear; Thunderstrike; Grand Marshal's Glaive; Blackfury; Ancestor's Vengeance|light premier purveyor
INV_Spear_14|Hologram-ify|
INV_SquirrelFlying_albino|Shadowgale Squirrel; Summon Shadowgale Squirrel|
INV_Staff_01|Iron Shaft; Silver Rod; Runed Silver Rod; Staff of Prehistoria; Natural Weapons; Nature's Majesty; Strength of the Moon|shadowscythe
INV_Staff_02|Withered Staff; Short Staff; Adept Short Staff; Charred Razormane Wand; Lesser Magic Wand; Lesser Mystic Wand; Novice's Practice Wand|branch cleansing rod totem broken alchemist's ancient baton burning chilton cinder durable dwarven elven excavation flamestick flaring gloom gnarlybark ironwood militia people's pitchwood primitive purified reconstructed simple spark stick thunderhorn
INV_Staff_03|Arcane Star; Wand Mastery|
INV_Staff_05|Torch of Flame; Morbent's Bane; Torch of Holy Flame|
INV_Staff_06|Vitreous Focuser; Rudimentary Necromancy Staff; Enhanced Necromancy Staff; Ultimate Necromancy Staff; Create Staff; Raise Dead; Reduce Mechanic Duration - Snare/Root 10|dispel type disease poison
INV_Staff_07|Ceranium Rod; Ataeric's Staff; Rod of Sorrow; Elder's Amber Stave; Greater Magic Wand; Create Draenethyst Staff; Dispel Curse|archmage blackwood corrupted failed master's opulent pagan protection ritual scepter selwyn uthek's
INV_Staff_08|Bent Staff; Long Bo Staff; Militia Quarterstaff; Chipped Quarterstaff; Staves; Staff Mastery; Staff Specialization|stick stave walking balanced broom captain cauldron cedar durability farmer's fighting forsaken increased novice's oaken oakthrush pole polearms power rackmore's rod satyr's skill small stirrer tiller troyas' war weapon
INV_Staff_09|Rough Wooden Staff; Thistlewood Staff; Driftwood Branch; Staff of Soran'ruk|hirzek's
INV_Staff_10|Gnarled Staff; Metal Stave; Arcane Staff; Golden Rod; Runed Golden Rod; Staff of Westfall; Staves|forsaken guide healer's mavoris's sarah's speed swamp uthek's warstaff weapons
INV_Staff_104|Mysterious Relic|
INV_Staff_11|Frostmane Staff; Smooth Walking Staff; Truesilver Rod; Runed Truesilver Rod; Blazerunner Dispel|beacon brutal cunning guse's ichman's jeztor's magebane mulverick's ohk'zi ryson's sanctimonial scion slidore's vipore's
INV_Staff_115|Brinescale Trident|
INV_Staff_12|Staff of Dar'Orahil; Anathema|
INV_Staff_13|Executor Staff; Nimboya's Mystical Staff; Enchanted Azsharite Felbane Staff; Bloodwoven Rod|abyssal crop gryphon hyjal radiant rider's scarlet scepter summit trash weapon
INV_Staff_14|Acolyte Staff; War Staff; Celestial Stave; Tyrande's Staff|grand marshal's dreamstaff eternal noh'orahil premier rod
INV_Staff_15|Frostbit Staff; Icicle Rod; First Relic Fragment; Second Relic Fragment; Frost Arrow|fourth nordrassil splinter third
INV_Staff_16|Darkwood Staff; Greenweave Branch; Runic Stave; Scepter of Celebras|altek bough diseased nature
INV_Staff_17|Quarter Staff; Gnarled Short Staff; Elder's Cane; Sage's Stave|
INV_Staff_18|Heavy War Staff; Stout War Staff; Truesilver Transformer; Fel Elemental Rod|apprentice's spellstaff
INV_Staff_19|Arcanite Rod; Celebrian Rod; Atiesh, Greatstaff of the Guardian; Glimmering Staff|
INV_Staff_20|Long Staff; Stave of Equinex; Journeyman's Stave; Stonecloth Branch|qiraji blessed acolyte atiesh augur crackling feral frame imperial polished regalia walking
INV_Staff_21|Vile Fin Oracle Staff; Handcrafted Staff; Blemished Wooden Staff; Ley Staff|ancient keepers lok'delar stave big dep stick
INV_Staff_22|Crooked Staff; Dreamwatcher Staff; Gritroot Staff; Ancient Rune Etched Stave; Makeshift Stickin' Spear|deadwood key
INV_Staff_23|Staff of the Purifier; Sanguine Star; Bonecaster's Star|
INV_Staff_24|Sceptre of Light; Imperial Qiraji Armaments|
INV_Staff_25|Strength of the Treant; Advisor's Gnarled Staff; Staff of the Mountain; Broken Staff of Incinerator Gar'im|
INV_Staff_26|Staff of Command; Summon Magic Staff|
INV_Staff_27|Staff of Lore|
INV_Staff_28|Embersilk Stave; Lorekeeper's Staff|
INV_Staff_29||
INV_Staff_2H_Inscription_C_01_Green|Faintly Glowing Staff|
INV_Staff_2H_RaidHyjalc60_D_01|Soulrip|
INV_Staff_2H_Skybornec60_B_01|Balanced Quarterstaff; Winged Beast Staff|
INV_Staff_30|Benediction; Whiteout Staff; Reverence; Staff of the Deeproar|
INV_Staff_31|Soulstaff|
INV_Staff_32|Geomancer's Rod; 90 Epic Frost Staff; 90 Green Frost Staff|
INV_Staff_33|Jin'do's Judgement|
INV_Staff_42|Gla'sir|
INV_Staff_52|Arcane Tunneling|
INV_Staff_61|Fealty|
INV_Staff_66|Depleted Scythe of Chaos (Mischief); Depleted Scythe of Chaos (Void); Depleted Scythe of Chaos (Enthralling); Depleted Scythe of Chaos (Devouring)|
INV_Staff_78|Mysterious Relic|
INV_Staff_80|Rae'lar|
INV_Staff_90|Fury of Stormrage|
INV_Staff_97|Twin's Pact|
INV_Staff_98|Condemned; Condemnation|
INV_Staff_99|Fire Cat Form|
INV_Staff_Draenei_A_01|Legion Portal Tuner|
INV_Staff_Draenei_A_03|Overcharged Portal Tuner|
INV_Staff_Goldfeathered_01|Wind Rider Staff; Runed Copper Rod; Feather Charm; The Shaft of Tsol; Create Elemental Totem; Force Create Elemental Totem|aboriginal feathers voodoo
INV_Staff_Medivh|Atiesh, Greatstaff of the Guardian|
INV_Stave_2H_PVP400_C_01|Spire of Astral Awakening|
INV_Stave_2H_Warlock_A_01|Scythe of Chaos|
INV_Stone_01|Burning Rock; Essence of the Exile; Frostsaber E'ko; Winterfall E'ko|chillwind frostmaul ice shardtooth thistle wildkin
INV_Stone_02|Imbel Essence; Gordunni Cobalt; Fractured Elemental Shard; Elemental Shard Sample; Magnetize|fel flawless necrotic azshara core cracked crystal dark guardian jaedenar portal rune sharpening water
INV_Stone_03|Glowing Shard; Nightmare Shard|
INV_Stone_04|Brimstone; Empty Greater Bloodstone; Empty Minor Bloodstone; Healthstone; Create Healthstone; Lesser Healthstone; Create Healthstone (Major)|encrusted grime healing improved infernal lifestone ring
INV_Stone_05|Infernal Stone; Smoldering Embers; Core of Earth; Fel Iron; Greater Deathstone; Boulder|alien ashes coral egg elemental enchanted forgotten intact kroshius'
INV_Stone_06|Rough Stone; Kodo Horn Fragment; Dry Hardened Barnacle|
INV_Stone_07|Balloo's Memorial; Small Stone Shard; Large Flat Tooth; Primitive Rock Tool|fragment keystone
INV_Stone_08|Alterac Granite; Large Stone Slab; Dry Salt Lick; Pet Rock; Bash; Earthen Shroud; Lodestone of Retaliation|
INV_Stone_09|Ados Fragment; Coarse Stone|
INV_Stone_10|Golm Fragment; Smooth Stone Chip; Lifeless Stone; Rock Chip; Boulder on your Shoulder|bad chunk good pumice solid
INV_Stone_11|Modr Fragment; Flint and Tinder; Smooth Boulder; Stoneform Shoulders|
INV_Stone_12|Neru Fragment; Heavy Stone; Well Stone|
INV_Stone_13|Jagged Piece of Stone; Fragments of Rok'Alim|
INV_Stone_14|Shiny Polished Stone; Dull Kodo Tooth; Piece of Coral; Pet Stone; Boulder Toss; Arcane Bloom|
INV_Stone_15|Obsidian Golem Shard; Metallic Fragments; Irontree Heart; Neltharion's Tear|holy large mightstone permanent
INV_Stone_16|Crude Flint; Silver Ore; Unrefined Ore Sample; Lump of Coal|
INV_Stone_GrindingStone_01|Rough Grinding Stone; Sharpening Wheel|
INV_Stone_GrindingStone_02|Coarse Grinding Stone|
INV_Stone_GrindingStone_03|Heavy Grinding Stone|
INV_Stone_GrindingStone_04|Solid Grinding Stone|
INV_Stone_GrindingStone_05|Dense Grinding Stone|
INV_Stone_SharpeningStone_01|Rough Sharpening Stone; Elementium Ore|
INV_Stone_SharpeningStone_02|Coarse Sharpening Stone; Consecrated Sharpening Stone; Keystone Fragment|
INV_Stone_SharpeningStone_03|Heavy Sharpening Stone|
INV_Stone_SharpeningStone_04|Solid Sharpening Stone|
INV_Stone_SharpeningStone_05|Dense Sharpening Stone|
INV_Stone_SharpeningStone_06|Trogg's Lucky Rock|
INV_Stone_WeightStone_01|Rough Weightstone|
INV_Stone_WeightStone_02|Coarse Weightstone|
INV_Stone_WeightStone_03|Heavy Weightstone; Inert Scourgestone|
INV_Stone_WeightStone_04|Solid Weightstone; Keystone Fragment|
INV_Stone_WeightStone_05|Dense Weightstone; Symbol of Divinity|
INV_Stone_WeightStone_08|Sooty Obsidian Core; Cracked Windstone; Watcher's Eye; Bolder'ok Boulder|
INV_SummerFest_FireDrink|Fiery Festival Brew; Triple-Brewed Molten Lager; Quicklatch Sparker|
INV_SummerFest_FireFlower|Burning Blossom|
INV_SummerFest_FirePotion||
INV_SummerFest_FireSpirit|Fire Festival Fortitude; Obsidian Edged; Incendiary Orb|flames searing
INV_SummerFest_Smorc|Toasted Smorc|
INV_SummerFest_Symbol_Medium|Ribbon Pole Channel; Ribbon Dance|
INV_Sword_01|Shard of the Defiler; Brilliant Sword of Zealotry; Bloodthrill|
INV_Sword_02|Runic Darkblade; Sheathed Trol'kalar; Goodsteel's Balanced Flameberge|
INV_Sword_03|Twain Random Sword; Twain Random Sword FOO|
INV_Sword_04|Worn Shortsword; Shadow Sword; Nature Sword; Fire Sword of Crippling; Forsaken Skill: Swords; Attack; One-Handed Swords|blade agamand aura bronze clipper commoner's damage daryl's deadman defias dull durability elunite family feeble frostmane haggard's harpy heirloom militia peon pitted proc raider stock thistlewood thun'grim's umbral used warped
INV_Sword_05|Broadsword; Frost Tiger Blade; Grand Marshal's Swiftblade; High Warlord's Quickblade; Improved Overpower; Soporific Strike; Frostburn|premier end handed swords two wit's
INV_Sword_06|Bastard Sword; Crude Bastard Sword; Blunt Claymore; Standard Claymore|blade brushwood elegant forsaken humbert's long rusted scratched shortsword tarnished
INV_Sword_07|Corruption; Demonbane Blade; Bladewind; Ironwood Blade; Might of Vis'era|
INV_Sword_08|Archeus; Sacred Arbiter|
INV_Sword_09|Heated Ancient Blade; Glaive|
INV_Sword_10|Dacian Falx; Ancient War Sword; Emil's Brand; Wicked Mithril Blade; Attack; Perfected Form; Improving Form|heroes broken reforged
INV_Sword_11|Grand Marshal's Longsword; Frostguard; High Warlord's Blade; Premier High Warlord's Blade; Devastate; Annihilation|
INV_Sword_12|Poniard; Talonstrike; Bland Dagger|
INV_Sword_122|Decisive Strike|
INV_Sword_13|Blessed Claymore; Orcish War Sword; Ceremonial Elven Blade; Sageclaw|mindfang
INV_Sword_137|Kajind's Blade; Blademaster's Fury|
INV_Sword_14|Two-handed Sword; Heavy Copper Broadsword|
INV_Sword_15|Zweihander; Deathstalker Shortsword; Whirlwind Sword|
INV_Sword_17|Heartseeker; The Thunderwood Poker; Serrated Blades; Crimson Tempest|
INV_Sword_18|Worn Greatblade; Twilight Carver|
INV_Sword_19|Truesilver Champion|
INV_sword_1H_Arakkoa_c_02|A'sharahm, the Roiling Tempest|
INV_Sword_1H_KaldoreiMoonglaive_C_01|Moon Glaive|
INV_Sword_1H_nature_D_01|Wild Slash|
INV_Sword_1H_RaidBarrowc60_D_01|Avatar of Vengeance; Lydros' Inspection|
INV_Sword_1H_RaidHyjalc60_D_01|Rumination; Yjn'raathma, Sword of the Still Wind|
INV_Sword_1H_Skybornec60_B_01|Curved Scimitar; Binding|
INV_Sword_1H_UndergroundQuest_B_01|Jagged Orcish Sword|
INV_Sword_20|Phytoblade; Gladius; Hardened Iron Shortsword; Enamelled Broadsword; One-Handed Weapon Specialization|blade briarsteel bronze cuthbert's greatsword militant silvia's squire
INV_Sword_21|Copper Claymore; Fiendish Skiv; Shivsprocket's Shiv|
INV_Sword_22|Thorium Greatsword|
INV_Sword_23|Longsword; Broad Claymore; Linken's Tempered Sword; Claystone Shortsword|blade house jameson's perenolde training
INV_Sword_24|Short Cutlass; Short Sabre; Light Scimitar; Smotts' Cutlass; Debt Collection|blade feral fine frostfall glimmer
INV_Sword_25|Edge of the People's Militia; Moonsteel Broadsword; Dwarf Captain's Sword; Valiant Shortsword; Weaponsmith|blade moonsilver
INV_Sword_26|Night Watch Shortsword; Flamberge; Copper Shortsword; Ironpatch Blade; Forsaken Skill: 2H Swords|intrepid
INV_Sword_27|Knightly Longsword; Sharp Shortsword; Seraph's Strike; Fine Longsword; Weaponmaster; Hack and Slash; Extra Attack|protector's specialization
INV_Sword_28|Executioner's Sword; Treated Ancient Blade; Unfinished Masterwork Sword; Phantasmal Blade; Epoch's End|
INV_Sword_29|The Lobotomizer|
INV_Sword_2H_ArtifactAshbringer_D_01|Ashbringer; Wrath of the Ashbringer; Summon Ashbringer|
INV_Sword_2H_AshbringerCorrupt|Ashbringer; AB Effect 000; AB Effect 001|blade corrupted agility call darkgraven onslaught reassemble shattered strength thisalee will
INV_Sword_2H_Blacksmithing_03|Leogan|
INV_Sword_2H_Blood_B_01|Worn Greatsword; Ott's Masterwork|
INV_Sword_2H_Blood_C_01|Tools of the Nathrezim|
INV_Sword_2H_Paladin_A_01|Truthbearer; Ending Azgaloth; Call Aeonas|
INV_Sword_2H_RaidBarrowc60_D_01|Hexcalibur|
INV_Sword_2H_Skybornec60_B_01_White|Empyrean Greatsword|
INV_Sword_30|Blazing Rapier|
INV_Sword_31|Rondel; Enchanted Azsharite Felbane Dagger; Legionnaire's Sword; Ritual Dagger; Venom|
INV_Sword_32|Kris; Pip's Skinner; Improved Skinning; Boot Knife|
INV_Sword_33|Scimitar; Beaststalker Blade; Slatemetal Cutlass|
INV_Sword_34|Falchion; Steady Bastard Sword; Hameya's Slayer|
INV_Sword_35|Polished Doomguard Edge; Flawless Execution|
INV_Sword_36|Cutlass; Jade Serpentblade; Zorbin's Mega-Slicer; Blackwater Scimitar|damaged
INV_Sword_37||
INV_Sword_38|Ravenholdt Slicer|
INV_Sword_39|Whetted Claymore; Linken's Superior Sword; Arcanite Champion; Tapered Greatsword; Strength of the Champion|blade grand marshal's bandarion blackguard blessed dormant kissed premier thunderfury tidecrest wind windseeker
INV_Sword_40|Claymore; Sword of Hammerfall; Phantom Blade; Wildgore Greatsword; Guard; Aviation Survival Kit|
INV_Sword_41|Master Swordsmith|
INV_Sword_42|Woodsman Sword; Master Hunter's Spellsword|
INV_Sword_43|Espadon; Jang'thraze the Protector|
INV_Sword_44|Waning Moon|
INV_Sword_45|Practice Sword; Rusty Propeller Blade; Propellerstorm|
INV_Sword_46|Trogg Slicer; Samophlange Screwdriver|
INV_Sword_47|Rockjaw Blade; Stonesplinter Blade; Rodentia Shortsword; Linken's Training Sword|ancient dull elven flat marduk shattered unfired
INV_Sword_48|Ashbringer; Dark Iron Reaver; High Warlord's Greatsword; Premier High Warlord's Greatsword; Execute; Improved Execute|
INV_Sword_49|Ravencrest's Legacy|
INV_Sword_51|Runesword of the Red; Sageblade|
INV_Sword_55|Twin Blades of the Hakkari|
INV_Sword_56||
INV_Sword_57|Blade of Eternal Justice; Blade of Vaulted Secrets; Monstrous Spider Fang; Gift of the Spider; Summon Spider|
INV_Sword_58|Sharpened Silithid Femur|
INV_Sword_59|Ancient Qiraji Ripper|
INV_Sword_60||
INV_Sword_61|Mysterious Relic|
INV_Sword_63|Acid-Etched Blade|
INV_Sword_87|Coup|
INV_Sword_90|Decisive Strike; Allstrike|
INV_Tabard_Darkspearc60|Darkspear Battle Tabard|
INV_Tabard_Legacyc60_B_01|Spectral Bear Tabard|
INV_Tabard_Lordaeronc60_B_01|Lordaeron Forever Tabard|
INV_Tabard_ScarletCrusade_B_01|Scarlet Guardian; Recently Guarded|
INV_Tabard_Theramorec60|Theramore Battle Tabard|
INV_Tailoring_80_Needle|Geenia's Enchanted Sewing Needle|
INV_Tailoring_80_TidesprayLinen|Loom|
INV_Tailoring_ModifiedCraftingReagent_Orange|Sewing Machine|
INV_ThanksGiving_Stuffing|Unappetizing Leftovers|
INV_ThrowingAxe_01|Worn Hatchet; Anvilmar Hand Axe; Crescent Axe; Dwarven Tree Chopper|pointed primitive sharp thick throwing war
INV_ThrowingAxe_02|Rough Broad Axe; Copper Battle Axe|
INV_ThrowingAxe_03|Stone Tomahawk; Rusty Hatchet; Unbalanced Axe; Inferior Tomahawk|throwing ceremonial flint heavy jagged weighted
INV_ThrowingAxe_04|Waterlogged Axe|
INV_ThrowingAxe_05|Battle Axe; Crude Battle Axe; Short-handled Battle Axe; Deadly Throwing Axe|brave's iron massive
INV_ThrowingAxe_06|Beaten Battle Axe; Double-bladed Axe; Great Axe; Splintering Battle Axe|throwing assassin's balanced gleaming war
INV_ThrowingKnife_01|Keen Throwing Knife; Redirect; Shadow Strike|
INV_ThrowingKnife_02|Small Throwing Knife; Boot Knife; Thrown|
INV_ThrowingKnife_03|Heavy Throwing Dagger; Wicked Throwing Dagger; Dusksteel Throwing Knife; Master's Throwing Dagger; Throwing Specialization|stars vicious
INV_ThrowingKnife_04|Shiv|
INV_ThrowingKnife_05|Forsaken Skill: Daggers|
INV_ThrowingKnife_06|Carve|
INV_ThunderLizardPrimal_Black|Decaying Spirit|
INV_Torch_Lit|Grayson's Torch; Smoky Torch; Dim Torch; Torch of the Eternal Flame; Torch Toss; Torch Toss (land); Guiding Torchlight|ablaze beacon bearing blossoming burning demon enchanted firebrand light night shadowforge starlight summoning survivor's throw vigilant watchman's
INV_Torch_Thrown|Irrepressible Blaze; Scorching Torchlight; Brandish|grab swing
INV_Torch_Unlit|Cudgel; Burnt Out Torch; Unlit Poor Torch; Torch of the Dormant Flame|extinguished festival firework nian
INV_TradeskillItem_01|Simple Wood; Whitestone Oak Lumber; Khaz Modan Timber|
INV_TradeskillItem_03|Bundle of Charred Oak; Bundle of Akiris Reeds; Wood Pulp; Sundried Driftwood|lumber dry firewood log logs mostly rotting shipment splintered star steppe stranglethorn sturdy thick
INV_TRADESKILLITEM_SORCERERSWIND_TONG|Signet of Akir|
INV_Trinket_80_Titan01d|Dismissal|
INV_Trinket_80_Titan02c|Stasis|
INV_Trinket_HonorHold|Combine Insignias; Create Scarlet Hearthstone|
INV_Trinket_Naxxramas01|Warmth of Forgiveness; Eye of the Dead|
INV_Trinket_Naxxramas02|Eye of Diminution|
INV_Trinket_Naxxramas03|Slayer's Crest; Failsafe Phylactery|
INV_Trinket_Naxxramas04|Kiss of the Spider|
INV_Trinket_Naxxramas05|Glyph of Deflection; Loatheb's Reflection|
INV_Trinket_Naxxramas06|The Restrained Essence of Sapphiron; Pile of Portiporters; Teleport Somewhere; Place Portiporter|
INV_ValentineCologneBottle|Cologne Bottle; Gniodine Side Effect; Gniodine Dispel|
INV_ValentinePerfumeBottle|Perfume Bottle|
INV_ValentinesBoxOfChocolates01|Pledge of Friendship: Darnassus; Pledge of Friendship: Ironforge; Pledge of Friendship: Orgrimmar; Pledge of Friendship: Thunder Bluff|gift collection stormwind undercity alliance horde
INV_ValentinesBoxOfChocolates02|Pledge of Adoration: Stormwind; Gift of Adoration: Darnassus; Gift of Adoration: Ironforge; Pledge of Adoration: Orgrimmar; Adored; They love me...|bluff thunder undercity
INV_ValentinesCandy|Heart Candy|
INV_ValentinesCandySack|Bag of Candies|
INV_ValentinesCard01|Love Token; Valentine's Day Stationery; Valentine's Day Card; Amorous; Love is in the Air|
INV_ValentinesCard02|Creased Letter; Carefully Penned Note; Immaculate Letter; Slightly Creased Note|card guard's bluffwatcher's composed grunt's guardian's hollee's ironforge lovingly moldy sentinel's stormwind written
INV_ValentinesCardTornLeft|Primal Attraction|
INV_ValentinesCardTornRight|Primal Attraction|
INV_ValentinesChocolate01|Buttermilk Delight|
INV_ValentinesChocolate02|Very Berry Cream|
INV_ValentinesChocolate03|Sweet Surprise|
INV_ValentinesChocolate04|Dark Desire; Copy of Dark Desire|
INV_VentureCo_Ring02_Color4|Gandling's Signet Ring|
INV_WAEPON_BOW_ZULGRUB_D_01|Forgotten Loa Idol; Serpent's Ascension; Blessing of Hethiss; Collateral Sting|aspect embraced recently venoxis
INV_WAEPON_BOW_ZULGRUB_D_02|Invocation of the Wickerman|
INV_Wand_01|Woven Wand; Rod of Order; Dartol's Rod of Transformation; Bolt Charged Bramble; Wand Specialization; Siphon Leyline|biting chillnail cold mana replica siphoning splinter
INV_Wand_02|Broken Wand; Trelane's Wand of Invocation; Gnomish Zapper; Consecrated Wand; Wand Power|star cheer flash highborne holiday regal watcher's
INV_Wand_03|Traitor's Finger; Eyepoker; Witherbark Totem Stick; Native Branch|arachnidian eye fireshooter hunter's master nether scoutmaster's smokey's twisted
INV_Wand_04|Brewing Rod; Wand of Decay; Pestilent Wand; Shimmering Stave|scepter baton councillor's dreambough gaea's ironbark jadefinger retribution staff torch
INV_Wand_05|Spellcrafter Wand; Icefury Wand; Blue Sparkler; Silver Totem of Aquementas; Mana Channeling|frost green scepter buccaneer's councillor's dowsing epic eternal high lesser orb raincaller rod stormrager
INV_Wand_06|Smoldering Wand; Combustible Wand; Red Sparkler; Imperial Red Scepter; Transformed|performer's
INV_Wand_07|Battle Staff; Dusk Wand; Rod of Channeling; White Sparkler; Greater Mystic Wand; White Obsidian; Incinerator|brander brilliant cairnstone clear crystal force kodo moonstone nether silver sliver stingshot thread wands
INV_Wand_08|Divino-matic Rod; Charged Lightning Rod; Imbue Wand; Combine Power|
INV_Wand_09|Helcular's Rod; Rod of Helcular; Ragefire Wand; Scepter of Vectus; Runed Arcanite Rod; Wyvern Taming Wand|neophyte's
INV_Wand_10|Royal Scepter of Vek'lor|
INV_Wand_11|Burning Sliver; Goblin Igniter; Moonbeam Wand; Elegant Scepter; Quickening|beckoning fire felflick's flicker stone thunder water
INV_Wand_12|Snufflenose Command Stick; Yeh'kinya's Bramble; Thistlefur Branch; Nature's Breath; Rod of Necromancy|hallowed bat ghost gnome leper ninja pirate random skeleton wisp
INV_Wand_14|Greater Eternal Wand|
Inv_Wand_1h_EmeraldDreamOutdoor_D_01|Emerald Communion|
INV_Wand_1H_Skybornec60_B_01|Windbough Wand|
INV_Wand_1H_Stratholme_D_02|Scourge Shadow Scalpel|
INV_Wand_27|Gnarled Wand of Wild Magic|
INV_Wand_28|Modified Shadow Scalpel|
INV_Weapon_Bow_01|Laminated Recurve Bow; Heavy Recurve Bow; Ashwood Bow; Lunaris Bow|longbow ancient keepers rhok'delar dep harvester's massive pestslayer
INV_Weapon_Bow_02|Polished Shortbow; Light Hunting Bow; Daryl's Hunting Bow; Reinforced Bow; Forsaken Skill: Bows; Copy Ranged Weapon; Corrupted Whetstone|long balanced compound durability fine junior's longbow outrunner's plunder primitive recurve specialization taut thistlewood
INV_Weapon_Bow_03|Mishandled Recurve Bow; Raptor's End; Sandstrider's Mark|
INV_Weapon_Bow_04|Gorewood Bow; 90 Epic Rogue Bow; 90 Green Rogue Bow; Precision Bow|
INV_Weapon_Bow_05|Worn Shortbow; Cracked Shortbow; Feeble Shortbow; Stiff Recurve Bow; Bows; Auto Shot|bloodstained broken cadet's hickory merrick's windswept
INV_Weapon_Bow_06|Thornflinger; Outrider's Bow|
INV_Weapon_Bow_07|Longbow; Fine Shortbow; Dense Shortbow; Sturdy Recurve; Bows|raider's sylvan
INV_Weapon_Bow_08|Orcish Battle Bow; Cliffrunner's Aim; High Warlord's Recurve; Highland Bow|longbow bland bloodstained blunderflame bone cremation premier steadiness stillwind string
INV_Weapon_Bow_10|Heroic Shot|
INV_Weapon_Bow_11|Hornwood Recurve Bow; Master Hunter's Bow|
INV_Weapon_Bow_12|Blackwood Recurve Bow; Grand Marshal's Bullseye; Premier Grand Marshal's Bullseye|
INV_WEAPON_BOW_14|Huhuran's Stinger|
INV_Weapon_Bow_15|Refined Shortbow|
INV_Weapon_Bow_30|Strand of Fate|
INV_Weapon_Crossbow_01|Broken Dart Trap; Crossbows|
INV_Weapon_Crossbow_02|Light Crossbow; Fine Light Crossbow|
INV_Weapon_Crossbow_03|Heavy Crossbow|
INV_Weapon_Crossbow_04|Grand Marshal's Repeater; Fahrad's Reloading Repeater; Premier Grand Marshal's Repeater; Crossbows|
INV_Weapon_Crossbow_07|Bloodseeker; Abigail's Hope|
INV_Weapon_Crossbow_10|High Warlord's Crossbow; Premier High Warlord's Crossbow; Focused Fire|
INV_Weapon_Crossbow_11|Deadliness|
INV_Weapon_Crossbow_19|Focus Fire|
INV_Weapon_Halbard_01|Tok'kar's Murloc Chopper|
INV_Weapon_Halberd14|Edge of Oblivion|
INV_Weapon_Halberd_02|Zhovur Axe; Dark Iron Sunderer|
INV_Weapon_Halberd_04|Ecks'av's Tribal Guardian; Windwalker's Yari|
INV_Weapon_Halberd_05|Will of the Mountain Giant; Ichor Spitter; Bestial Focus|
INV_Weapon_Halberd_06|Bullova; Blitzcleaver; Crippling Dread|
INV_Weapon_Halberd_08|Razor's Edge|
INV_Weapon_Halberd_11|Huge Thorium Battleaxe|
INV_Weapon_Hand_01|Fist Weapons|
INV_Weapon_Hand_05|Gnomeregan Smash|
INV_Weapon_Hand_06|Rage of the Sleeper; Tarnished Breath|
INV_WEAPON_HAND_08|Amethyst Cleave; Jagged Wounds; Crystal Breaker|
INV_Weapon_Hand_09|Lightning's Grasp|
INV_Weapon_Hand_15|Tidebringer's Claw|
INV_Weapon_Hand_21|Activate Auxiliary Anti-Tamper Grapplers|
INV_Weapon_Hand_30|Mercy by Fire; Hack and Smash; Rotted Strike|
INV_Weapon_Rifle_01|Dirty Blunderbuss; Shoddy Blunderbuss; Oiled Blunderbuss; Skorn's Rifle; Guns; Forsaken Skill: Guns; Between the Eyes|musket barreled burnside coalbeard's dwarven fishing gun long pellet pole primed sentinel shoot stoneanvil's sunhammer's
INV_Weapon_Rifle_02|Ornate Blunderbuss; Shrapnel Blaster; Booty Bay Bruiser Buckshot|
INV_Weapon_Rifle_03|Rust-covered Blunderbuss; Cheap Blunderbuss; Daryl's Hunting Rifle; Large Bore Blunderbuss|bkp 2700 arcanite boomstick captain enforcer flawless lucky rough sander's shooter ultra
INV_Weapon_Rifle_04|Hunter's Boomstick; Privateer Musket; Blasting Hackbut; Hunting Rifle|dalson's deadwood farmer owlsight pellet shotgun shottie sidegunner
INV_Weapon_Rifle_05|"Mage-Eye" Blunderbuss; Master Hunter's Rifle; Egan's Blaster; Core Marksman Rifle; Big Game Hunter; Fair Game!; Conjure Rifle|gun warrior green deluxe epic favorite hyper second sniper walton's xvii
INV_Weapon_Rifle_06|Moonsight Rifle; High Warlord's Street Sweeper; The Purifier; Premier High Warlord's Street Sweeper; Ranged Weapon Specialization|
INV_Weapon_Rifle_07|Solid Blunderbuss; Flash Rifle; Deadly Blunderbuss; Lovingly Crafted Boomstick|mithril anvilmar bore heavy hunting light musket plated shotgun silver thorium
INV_Weapon_Rifle_08|Dark Iron Rifle; Smokey's Explosive Launcher; Grand Marshal's Hand Cannon; Premier Grand Marshal's Hand Cannon|
INV_Weapon_Rifle_10|Larvae of the Great Worm; Privateer's Ornate Pistol; Activate MG Turret|
INV_Weapon_Rifle_11|Blessed Qiraji Musket|
INV_Weapon_Rifle_13|Locked and Loading|
INV_Weapon_Rifle_19|The Hum Gun|
INV_Weapon_Rifle_22|Holstered Replica Ironforge Air Rifle|
INV_Weapon_ShortBlade_01|Whittling Knife; Scuffed Dagger; Fisherman Knife; Small Dagger; Fletching Wood Bundle|blade bloodstained camping catelyn's dirk hook pruning serrated shiny simple skinning
INV_Weapon_ShortBlade_02|Blackfang; Jagged Dagger; Diabolist's Blade; Beguiler's Blade|
INV_Weapon_ShortBlade_03|Verimonde's Last Resort|
INV_Weapon_ShortBlade_04|Jambiya; Big Bronze Knife; Razormane Backstabber; Broad Bladed Knife|curved dagger orcish
INV_Weapon_ShortBlade_05|Worn Dagger; Sharpened Letter Opener; Anvilmar Knife; Craftsman's Dagger; Hack and Slash; Dagger Specialization; Daggers|blade small stiletto agamand balanced bayonet bronze compact curvewood deadly deadman deft elunite family fighting fine forsaken glinting golden green hand handled ira's keen long militia pearl pointed poniard primitive
INV_Weapon_ShortBlade_06|Glacial Blade|
INV_Weapon_ShortBlade_07|Grand Marshal's Right Hand Blade; Premier Grand Marshal's Right Hand Blade|
INV_Weapon_ShortBlade_08|Trogg Dagger|
INV_Weapon_ShortBlade_09|Glyphed Oaken Branch; Broken Wand; Novice's Practice Wand; Petrified Bark|
INV_Weapon_ShortBlade_10|Ceremonial Knife; Linken's Boomerang; Thornspike|
INV_Weapon_ShortBlade_11|Shadow Hunter Knife|
INV_Weapon_ShortBlade_12|Black Amnesty; Cleansed Ritual Kris|
INV_Weapon_ShortBlade_13|High Warlord's Razor; Premier High Warlord's Razor; Chef's Knife; Prepare Fish|
INV_Weapon_ShortBlade_14|Dirk; Sharp Kitchen Knife; Harpy Skinner; Copper Dagger|beasthunter blade ebon edward's plated ranger's scout sentinel's shiv thorium
INV_Weapon_ShortBlade_15|Main Gauche; Hunting Knife; Thornblade; Haggard's Dagger|blade daring dirk electrified heirloom hunt kanai's madman's militia mindslicer scarlet scout's tracker umbral
INV_Weapon_ShortBlade_16|Sathrah's Sacrifice; Silvery Spinnerets; Dragontooth Blade|
INV_Weapon_ShortBlade_18|Silent Hunter; Tok'kar's Murloc Shanker; Hoof-Holstered Blade|
INV_Weapon_ShortBlade_20|Black Crystal Dagger; Letter Opener|
INV_Weapon_ShortBlade_21|Pristine Yeti Horn; Unfinished Skeleton Key|
INV_Weapon_ShortBlade_24|Discarded Knife|
INV_Weapon_ShortBlade_25|Jagged Arrow; Shadowsong's Sorrow; Acolyte Blade|
INV_Weapon_ShortBlade_26|Blade of Cunning; Enchanted Azsharite Felbane Sword; Grand Marshal's Dirk; Grand Marshal's Mageblade|premier high spellblade warlord's
INV_Weapon_ShortBlade_27|Blood Talon; Dagger of Veiled Shadows; Kris of Unspoken Names|
INV_Weapon_Shortblade_29|Blood Scythe; Fang of Korialstrasz|
INV_Weapon_Shortblade_33|Death's Sting|
INV_Weapon_Shortblade_35|Blessed Qiraji Pugio|
INV_Weapon_Shortblade_38|Combat Potency|
INV_Weapon_Shortblade_39|Barnacle Encrusted Blade; A Curious Blade; Skyshatter|
INV_Weapon_Shortblade_54|Fang of the Forlorn|
INV_Weapon_Shortblade_59|Poisoned Knife|
INV_Weapon_Shortblade_70|Thunderstomp Stegodon Horn|
INV_Weapon_Shortblade_84|Queensfall; Fallen Regality|
INV_Weapon_Shortblade_92|Dream Eater; Fallen Regality|
INV_wildfireBomb|Wild Detonation|
INV_ZerglingPet_c60|Zergling Leash; Summon Zergling|
INV_ZulGurubTrinket|Qiraji Lord's Insignia; Primal Hakkari Idol; Mar'li's Brain Boost; Corrupted Whetstone|
ITEM_AQUATICFIN_10|Bruuz's Dorsal Fin|
ITEM_AQUATICFIN_15|Naga Spinefin|
Item_cutmetagem|An'she's Radiance|
Item_elementiumbar|Heavy Thorium Bar|
Item_HerbC|Marefoil|
Item_HerbD|Nord'el; Germinate; Spores; Blinded|begin ritual
Item_icecrownnecklaceD|Brooch of the Wardens|
Item_pristinehide|Pristine Leather|
Item_spellcloththread|Linen Moonthread; Woolen Moonthread; Silk Moonthread; Mageweave Moonthread|runecloth
Mail_GMIcon|Gnome Head on a Stick; Tony's God Mode; Execute; No Man's Land|
Misc_Torgast_TheBoxofManyThings|Index Esoteria|
PALADIN_HOLY|Holy Hand Grenade|
Racial_Dwarf_FindTreasure|Unadorned Seal of Ascension; Find Treasure; Performance Bonus; Opening|compass smotts'
RACIAL_ORC_BERSERKERSTRENGTH|Blood Fury|
RACIAL_TROLL_BERSERK|Berserking; Will of Weavil; Soulflayer's Fervor|summon burn claim drinker gasher gore hukku loro mijan out soul zolo zul'lor
Rogue_Leeching_Poison|Leeching Strike|
Sha_Ability_Warrior_BloodNova_nightmare|Nightmare Detonation|
Sha_INV_Elemental_Primal_Shadow_nightmare|Nightmare Detonation|
Sha_Spell_Fire_FelFire_nightmare|Profane Protection|
Sha_spell_warlock_demonsoul|Conjure Spirit; Souldrained; Fel Imp Siphoned|
Sha_spell_warlock_demonsoul_nightborne|Out With a Bang; Felhunter Siphoned|
Sha_spell_warlock_demonsoul_nightmare|Felguard Siphoned|
Shaman_PVP_RipplingWaters|Blessed Water; Merciless Flood; Hydraulic Press|
Spell_AnimaMaldraxxus_Orb|The Coldbringer's Eye|
Spell_Arcane_Arcane02|Chronostatic Preservation; Energized|
Spell_Arcane_Arcane03|Starsurge; Genesis; Transfusion|wrath
Spell_Arcane_Arcane04|Lunar Decay; Mana Void|
Spell_Arcane_ArcanePotency|Portal: Elsewhere|
Spell_Arcane_ArcaneResilience|Arcane Resilience; Advanced Warding; Guard of the Innovator|astral bulwark aegis presence prismatic umbral
Spell_Arcane_ArcaneTorrent|Arcane Surge; Arcane Charge; Arcane Shards - Give Rune|aegis prismatic
Spell_Arcane_Blast|Malfunction; Summon Arcane Companion; Open Portal|
Spell_Arcane_Blink|Dark Insight; Primal Insight; Twin Teleport; Wisdom of Agamaggan; Summon Kurzen Mindslave|distracting shot poultry precision reflect 800m blinked bows casting cooldown copy crossbows embrace experiment fire focus focused frost guns illusion kiss majordomo mind mirage phantim probe reduction resist shadow spiritual
Spell_Arcane_FocusedPower|Distracted; Attuned|
Spell_Arcane_Invocation|Arcane Cascade; Starsurge; Arcane Bloom|mark raven
Spell_Arcane_ManaTap|Mana Well; Enlightenment; Siphoned Mana; Mana Burst|
Spell_Arcane_MindMastery|Enlightenment; Mind's Eye; Torment's Illusion|boosted insight intellect power recovery
Spell_Arcane_PortalDalaran|Portal to Dalaran; Portal to the Violet Chamber; Portal Effect: Dalaran|dismissal grom'gol menethil orgrimmar southshore stormwind theramore transference undercity
Spell_Arcane_PortalDarnassus|Force Reactive Disk; Portal: Darnassus; Portal Effect: Darnassus; Ritual of Doom Effect|glowy black red sacrifice andorhal arrival auberdine blood blue bursts chamber dalaran eyes green icoke ironforge loa mana many nocolor old orange orgrimmar promotion purple reflection resurrection rohaashi shader skyborne
Spell_Arcane_PortalIronForge|Portal: Ironforge; Princess Summons Portal; Portal Effect: Ironforge|teleport maraudon burrow chamber channeling dragon emperors eruption final immol'thar orb summon twin use vacuum vanish
Spell_Arcane_PortalOrgrimmar|Portal: Orgrimmar; Haleh's Will; Portal Effect: Orgrimmar|scale cloak hourglass lapse onyxia sand shifting talisman time
Spell_Arcane_PortalShattrath|Rift-ripping Roar; Rift Portal|
Spell_Arcane_PortalSilvermoon|Scarlet Portalis|
Spell_Arcane_PortalStonard|The Nightmare; Transplanar Dislocation|
Spell_Arcane_PortalStormWind|Portal: Stormwind; Portal Effect: Stormwind; Portal Effect: Deathknight Wing|enclave scarlet valanaar
Spell_Arcane_PortalTheramore|Rift Portal|
Spell_Arcane_PortalThunderBluff|Portal: Thunder Bluff; Visitor|
Spell_Arcane_PortalUnderCity|Portal: Undercity; Copy of Portal: Undercity; Portal: Karazhan|
Spell_Arcane_Rune|Selfless; Arcane Resistance|
Spell_Arcane_StarFire|Starshards; Arcane Bolt; Moonflare|improved blinkmissile cascade channeling chaos charged chromatic detonation dispel fire fortitude greater ice intellect lunar potency starfall stun
Spell_Arcane_StudentOfMagic|Arcane Bomb; Elixir of Endless Intellect|
Spell_Arcane_TeleportDarnassus|Teleport: Darnassus|
SPELL_ARCANE_TELEPORTHALLOFTHEGUARDIAN|Teleport: Dalaran|
Spell_Arcane_TeleportIronForge|Teleport: Ironforge; Arcane Focus; Summon Mana Fiend|fiends
Spell_Arcane_TeleportMoonglade|Teleport: Moonglade; Lunar Invititation; Holiday - Lunar Teleport Cap: Stormwind|darnassus ironforge orgrimmar thunderbluff undercity come self
Spell_Arcane_TeleportOrgrimmar|Teleport: Orgrimmar; Scarshield Portal; Summoning Portal|blessing demon madness shadows warchief's
Spell_Arcane_TeleportStormWind|Teleport: Stormwind; Might of Stormwind|
Spell_Arcane_TeleportThunderBluff|Teleport: Thunder Bluff; Portal Effect: Thunder Bluff|
Spell_Arcane_TeleportUnderCity|Teleport: Undercity; Portal Effect: Undercity; Portal Effect: Karazhan|
spell_brew_bolt_dark|Fresh Manure|
Spell_BrokenHeart|Heartbroken; Perished at Level; Unbound Soul|love not they crazed heartbreak
Spell_ChargeNegative|Negative Charge; Magnetic Pulse|
Spell_ChargePositive|Positive Charge|
Spell_DeathKnight_AntiMagicZone|Corroded G-7 C.O.R.E. Processor|
Spell_DeathKnight_BloodBoil|Blood for the Blood Loa; Blood Alchemy; Bubbling Blood|bloody explosion puddle wounded
Spell_DeathKnight_BloodPlague|Void Plague; Blood Plague|
Spell_DeathKnight_BloodTap|Bloodlash|
Spell_DeathKnight_Butcher|Fresh Meat|
Spell_DeathKnight_Butcher2|Spinning Axes|
Spell_Deathknight_ClassIcon|Obliterate|
Spell_DeathKnight_FrostFever|Frost Fever|
Spell_DeathKnight_Gnaw_Ghoul|You're a Ghoul!; Ghoul Form|
Spell_DeathKnight_IceTouch|Supercooled Smash|
Spell_DeathKnight_MindFreeze|Carved Mind|
Spell_Deathknight_Necroticplague|Rotting Breath; Breath of Decay|
Spell_DeathKnight_PathOfFrost|Frozen Ground|
Spell_Deathknight_PlagueStrike|Debilitating Strike; Debilitate|
Spell_DeathKnight_ScourgeStrike|Strand of Fate|
Spell_DeathKnight_SpellDeflection|Main Gauche; Quietus; Shadow Cleave|
Spell_DeathKnight_Strangulate|Infusion of Shadow; Death Grip|
Spell_DeathKnight_SummonDeathCharger|Dark Presence; Marching Orders; Class Call|
Spell_DeathKnight_Thrash_Ghoul|Toxic Vigor; Irradiated Cloud; Grasping Spirits|
Spell_Deathknight_UnholyPresence|Unholy Icon; Unholy Might; Necrotic Breath; Lock On|wyvern's
Spell_druid_bearhug|Rage of the Blackmaw|
Spell_Druid_BloodyThrash|Sliced Ankle|
Spell_druid_displacement|Shifting Power|
Spell_Druid_Equinox|Lunar Saturation|
Spell_Druid_feralchargecat|Feral Charge (Cat); Gore|
Spell_Druid_Germination_Rejuvenation|Cleanse Bough|
Spell_druid_ironbark|Barkskin|
Spell_druid_massentanglement|Greater Entangling Roots|
Spell_Druid_Savagery|Predatory Discipline|
Spell_Druid_stamedingroar|Bestial Roar; Empowering Roar|
Spell_Druid_stampedingroar_cat|Kalimdor Speed|
Spell_Druid_Sunfall|Dreamfall|
Spell_druid_swarm|Wither; Burst|
Spell_druid_wildcharge|Wild Heart|
Spell_druid_wildmushroom_bloom|Poke; Energized|
Spell_druid_wildmushroom_frenzy|Peculiar Fungus|
Spell_Fel_ElementalDevastation|Fel Drenched; Phase Explosion|
Spell_Fel_FireBolt|Fel Blast|
Spell_Fel_Incinerate|Mark of Chaos|
Spell_Fire_BlueFireward|Arcane Protection - Frost|
Spell_Fire_BlueFlameBolt|Spellfrost Bolt; Desolation|
Spell_Fire_BlueFlameBreath|Frost Breath; Triple Bolt|
Spell_Fire_BlueFlameRing|Temporal Anomaly; Overcharged; Frost Bomb|
Spell_Fire_BlueFlameStrike|Glacial Crash|
Spell_Fire_BlueRainOfFire|Deluge|
Spell_Fire_BurningSpeed|WoW Variety Show - Blazing Speed!; Tinker: Nitro Boosts; Wicked Fast|
Spell_Fire_Burnout|Incinerate; Backfire; Burning|blast charge ethereal
Spell_fire_burnoutgreen|Unstable Dream|
Spell_Fire_Elemental_Totem|Fanning the Flames; Fiery Intuition; Blistering Heat|summon assistant
SPELL_FIRE_ELEMENTALDEVASTATION|Chimaeric Epiphany; Reciprocal Epiphany; Anodyne Epiphany; Manifold Epiphany; Elemental Devastation|aperitive apocryphal harmonious jubilant luminous nihilist oneiric psychosophic resolute tenebrous
Spell_Fire_EnchantWeapon|Improved Weapon Totems; War Machine; Two-Handed Mastery|split toofbreak
Spell_Fire_FelFire|Caustic Overflow; Animate Flame; Undying Fel Fire|flames blood chaos corrupted fuel mark smoke timbers
Spell_Fire_FelFireNova|Infernal Fault|
Spell_Fire_FelFireward|Fel Infusion|
Spell_Fire_FelFlameBolt|Chaotic Attack|
Spell_Fire_FelFlameRing|Fel Lifeblood; Fel Mote; Ambient Radiation; Radioactive Bomb; Fel Timbers|hellfire
Spell_Fire_FelFlameRing_RED|Solar Burst|
Spell_Fire_FelFlameStrike|Animate Flame; The Fumigator; Obsidian Edged|detonation withering
Spell_Fire_FelHellfire|Infernal Slash|
Spell_Fire_FelImmolation|Immolation Aura; Mannoroth's Fury; Fel Kindling|
Spell_Fire_FelPyroblast|Mote of Mannoroth|
Spell_Fire_FelRainOfFire|Rain of Chaos; Mark of Chaos|
Spell_Fire_Fire|Elemental Fire; Fel Fire; Essence of the Pure Flame; Cinder of Cynders; Explode Bug; Basic Campfire; Spirit Burn|burning summon plague wave flames campsite create effect heat accessories felguard malfunction rocket boots breath damage explosive molten passive portal area aura backfire brood controller emberseer enraged eruption explosion goblin
Spell_Fire_FireArmor|Fire Ward; Elemental Fury; Fire Shield|improved blocking protection renewing arcane blaze blazing champion check cloak damage emblem flame healer iii resist resistance warmth
Spell_Fire_Fireball|Fire Blast; Flame Lash; Fire Specialization|flames hand amplify arcane buffet conflagrate conflagration debuff felfire firebelch firebolt iceknife impact manablade mark metal molten power ragnaros resist scald sear searing spark striking thaurissan torture tortured worm
Spell_Fire_Fireball02|Red Fireworks Rocket; Red Firework; Torch Toss; Soul Fire; Exploding Shot|meteor baby barrage blossom blunderflame call crash cremate decimation diablo elemental eruption explosive fallen fireball flame flare mortar murloc passive pyroblast pyroclast raging serpentbane shard spice star
Spell_Fire_FireBolt|Explosive Shell; Sleep; Kev; Fiery Burst|balefire bolt breath collar fetish flames flare heating improved mischief pimgib's
Spell_Fire_FireBolt02|Firebolt II; Firebolt III; Southsea Cannon Fire|annihilate crash fireball frostburn hydra incendiary strike
Spell_Fire_FlameBlades|Smelting; Flameblade; Incite Flames|assault ignite imbued incinerator weapon xorothian
Spell_Fire_FlameBolt|Goblin Dragon Gun; Fiery Core; Fireball; Explosive Shot; Defias Tower II|flame ruby volley accelerant bolt breath cannon corrupted flamespit fury iii molten orb radiant totem whirl
Spell_Fire_FlameShock|Fiery Gland; Flame Mantle of the Dawn; Flame of Orgrimmar; Flame of Stormwind; Flame Shock; Immolation Trap; Devastation|launcher poultry precision 800m blast bows cinder crossbows experiment explosive guns heart incinerate incineration lash magma overheat sand
Spell_Fire_FlameTounge|Flametongue Weapon; Flametongue Weapon Proc; Flametongue Attack|elemental blade burning righteous weapons
Spell_Fire_Flare|Red Streaks Firework; Starburst; Flame Throwing; Fling Torch|precision poultry totem bows crossbows earthen explosive fiery guns immolation shell trap vitality
Spell_Fire_FrostResistanceTotem|Winterfall Ritual Totem|
Spell_Fire_Immolation|Hand of Gehennas; Fire Shield; Immolate; Chaos Shield|effect flames burning heat flame iii magma melt torch affinity armor aura best blade blast burn burst cadaver call cast cold fanatic flesh heart helboar improved intense intolerable lash lava
SPELL_FIRE_INCINERATE|Hellfire; Hellfire Effect; Spiritual Domination|flame breath holiday fury ignite npc alive armor arrow avatar blaze blossom brew burned burning chili combust concoction conditional conflagration crimson dragon dragonbreath engulfing festival fiery flames flamethrower forgewright freezing
Spell_Fire_LavaSpawn|Heart of Fire; Burning Essence; Flame of the Undercity; Flame of Ironforge; Summon Fire Elemental; Improved Fire Blast; Summon Spawn of Bael'Gar|son red emberseer ragnaros anxiety clear core curse emerge form geddon's grace growing hound intensity launch lord magmakin melting onyxian point separation skulls sons tag transform unrest volcanic wake warder
Spell_Fire_MasterOfElements|Master of Elements; Fire Protection; Living Flame|
Spell_Fire_MeteorStorm|Impact; Magma Spit; Melt Weapon|crash bolts breath brimstone divine incendiary inferno liquid meteor obsidian spellstone throw
Spell_Fire_MoltenBlood|Otherworldly Treasure; Burn; Crimson Flare; Doomfire|debug projected texture
Spell_fire_moltenbloodgreen|Assimilation|
Spell_Fire_PlayingWithFire|Shadow and Flame|
Spell_Fire_Rune|Noble; Fire Resistance|
Spell_Fire_SealOfFire|Encased Fiery Essence; Sulfuron Ingot; Duke's Seal; Flame of Thunder Bluff; Resist Fire; Fire Resistance; Anti-Holy|summon focus nova red totem illusionary lotwil's nightmare quick ward aura black blast brand chaotic circle combustion complete corrupted darnassus disruption ectoplasm evolving flames flight frost fury glow illusions immunity
Spell_Fire_SearingTotem|Twisted Fire Totem; Searing Totem; Attack; Scorching Totem|buffet corrupted flame fury molten summon totems
Spell_Fire_SelfDestruct|Goblin Sapper Charge; Essence of the Firelord; Hellfire; Flamestrike; Hellfire III|bomb dynamite flame thro saf explode explosive grenade bronze copper totem trap big detonation flames iron launcher lava passive poultry precision blast dark demonic fiery frag immolation magma mishap mortar
Spell_Fire_SoulBurn|Scorch; Searing Pain; Improved Scorch|ragnaros agonizing blast brand burn cast demonic destroy device flames heal pushback reduction soul suppression vulnerability wrath
Spell_Fire_TotemOfWrath|Firestorm Totem; Burning Totem; Totemic Wrath|
Spell_Fire_TwilightImmolation|Curse of Twilight|
Spell_Fire_Volcano|Essence of Fire; Elemental Leatherworking; Elemental Fury; Pyroclasm|eruption ragnaros submerge anxiety apocalypse base burst cauterizing despawn effect exploding fade fiery flames heart immolation lava massive separation trap
Spell_Fire_WindsofWoe|Cool Heat; Flames of Chaos; Cataclysm; Speed Burst|breath aerie aura buff cone destruction flame gryphon lava massive sand soul suppression trance
Spell_FireResistanceTotem_01|Tempest Icon; Fire Resistance Totem|
Spell_Frost_ArcticWinds|WoW Variety Show - The Winds of Inspiration!; Coolant Discharge; Frost Aura|chill biting
Spell_Frost_ChainsOfIce|Steel Weapon Chain; Chains of Ice; Freezing Trap; Ice Lock|launcher poultry precision 800m bows chill crossbows deathly experiment guns inhume mark
Spell_Frost_ChillingArmor|The Immovable Object; Immunity: Frost; Evolving Ectoplasm (Blue); Arcane Protection|aura iceblock plague polished slime
Spell_Frost_ChillingBlast|Geyser; Winter's Chill; Aqua Jet|azure breath freezing arrow bolt burn caer chilled chilling claw creeping darrow frozen glaciate hacker hydrojet hydroling iceblade snowdrift solid summon warblade wind
Spell_Frost_ColdHearted|Icy Veins; Freezing Field|
Spell_Frost_FireResistanceTotem|Elemental Flux|
Spell_Frost_FreezingBreath|Improved Frost Nova; Frost Trap; Ice Blast|freeze freezing viscidus
Spell_Frost_Frost|Encrusted Crystal Fragment; Elemental Armor; Ice Block; Hiding Behind Ice|crystallize frozen solid
Spell_Frost_FrostArmor|Brain Freeze; Frostbite; Chilling Touch|end fright hallow's
Spell_Frost_FrostArmor02|Frost Armor; Frost Resistance; Chilled|ice glacial aegis barrier greater protection totem
Spell_Frost_FrostBlast|Ice Threaded Bullet; ImmuneSleep (JEFFTEST); Summon Ice Totem; Ice Lance|arrow freezing
Spell_Frost_Frostbolt|Piercing Ice; Bloodrager's Requiem; Frosty Zap|buriza energy enigma's icy solitude spike waterbolt
Spell_Frost_FrostBolt02|Frostbolt; Weak Frostbolt; Frostbolt Volley|blast carrion copy debug dreadfrost frostwalker greater hail hydra icebolt icicle improved mechano passive revert saber storm strike
Spell_Frost_FrostBrand|Frostbrand Weapon; Frostbrand Attack; Chilling Blade|
Spell_Frost_FrostNova|Frost Nova; Frost Breath; Glacial Roar|trap freezing ice aqua blast chill crash flash freeze frozen guns hold launcher poultry precision specialization strike waves
Spell_Frost_FrostShock|Frost Mantle of the Dawn; Ice Guard; Frost Shock; Frost Vulnerable; Shatter|winter reveler female male christmas festival elf night dwarf flamekeeper human orc tauren troll aura darkmaster gandling goblin lunar master merchant midsummer summon undead 238 anvilcrack biting blackhand blazerunner's burst
Spell_Frost_FrostWard|Frost Ward; Blessing of Blackfathom; Frost Warding|reflector resistance reverberation
Spell_Frost_FrozenCore|Frozen Orb|
Spell_Frost_Glacier|Cone of Cold; Freeze; Improved Cone of Cold|ice block cryomantic freezing mishap absorb blast chill cooling despawn down field fire howling icebolt solid summon tomb trap
Spell_Frost_IceClaw|Ice Claw; Freezing Claw; Thrash (Bear)|cat rime slam
Spell_Frost_IceFloes|Frigid Current; Fel Portal Creation|
Spell_Frost_IceShard|Ice Threaded Arrow; Ice Shards; Ice Field; Stalagmite Upheaval|
Spell_Frost_IceShock|Freeze III; Counterspell; Forsaken Skill: Frost|frosty improved silenced
Spell_Frost_IceStorm|Chilled; Manastorm; Chill|aqua strike void volley zone
Spell_Frost_ManaBurn|Mana Sieve; Icy Grasp; Arcane Rot; Spell Warding|glorious polymorph
Spell_Frost_ManaRecharge|Resist Frost; Sol L; Frost Affinity|breathing water focus greater power tidal
Spell_Frost_Stun|Dazed; Freeze III PROC; Skull Crack|concussive shot charge poultry precision slam inferno reduction stunning summon 800m assimilate berserker blast blow bludgeon bows breath cathedral channeling clip collapsing companion concussed cooldown corrupted crossbows crushing daze demolishing
Spell_Frost_SummonWaterElemental|Tidal Charm; Elemental Slayer; Elemental Tracking|burst companion mana summon tide water blessing death drowning elementals fiery form geyser lure massive neptulon pet scaling shallows swimming torrential totem track warlock watery
Spell_Frost_SummonWaterElemental_2|Water Elemental Scaling; Summon Decayed Elemental; Oath of the Sea|esoteria index
Spell_Frost_WindWalkOn|Snowmaster 9000; Windwalk; Water Walking; Inner Focus|benediction bridge rathiril's reflection treading waltz weightless wind
Spell_Frost_Wisp|Stray Wisp Essence; Chilling Breath; Feed Sarilus Effect; Foul Chill|spirit particles water aura big summon ancient aqua awaken bubble call channeling chilled cooling critter depths down end frigid ghost ghostly green guardian hallow's invisibility kirith light memory minion mist
Spell_Frost_WizardMark|Hippogryph Muisek; Resist Frost; Frost Resistance; Frost Focus|aura broken cold efficiency messenger pagle's purification reel serpent snap summon
Spell_FrostResistanceTotem_01|Frost Resistance Totem|
Spell_Holiday_ToW_SpiceCloud|Silithyst; Radiation?|
Spell_Holy_ArcaneIntellect|Arcane Brilliance|
Spell_Holy_AshesToAshes|Immunity: Disease; Weakened Soul; Last Stand|burst charred energy grow mightstone power relentless skin strikes swelled
Spell_Holy_Aspiration|Guarded by the Light; Spell Specialization; Sunsurge|devoted offering
Spell_Holy_AuraMastery|Aura Mastery; Deliverance; Nemesis Aura|light overflowing
Spell_Holy_AuraOfLight|Retribution Aura; Ironfoe; Improved Retribution Aura|
Spell_Holy_AvengersShield|Avenger's Shield; Target: Avenger's Shield; Scarlet Bulwark|
SPELL_HOLY_AVENGINEWRATH|Avenging Wrath; Avenging Shield|
Spell_Holy_BlessedRecovery|Blessed Recovery; Unwavering Blade|
Spell_Holy_BlessedResillience|Light's Hope; Libram of the Consecrated; Wrath of the Crusade|sunlight unsealed
Spell_Holy_BlessingOfAgility|Pet Resistance; Agility; Heart of the Wild|effect aberrant bear blessing bloat boosted cat claw guidance savage stats
Spell_Holy_BlessingOfProtection|Aegis of Preservation; Proudmoore's Defense; Holy Protection; Elemental Protection|armor burst circle faith fire healing judgement resistance righteous ritual shield smite
Spell_Holy_BlessingOfStamina|Blessing of Aman; Anger Management; Furor|instinct killer
Spell_Holy_BlessingOfStrength|Holy Word: Might; Holy Strength; Reckoning|expertise weapon
Spell_Holy_BlindingHeal|Binding Heal; Ritual Leader; Restore Essence|
SPELL_HOLY_BORROWEDTIME|Rewind Time; Timeworn Strike; Timeworn Shot|damage decay expertise healing increase lapse lost over pyromancy
Spell_Holy_ChampionsBond|Mission Complete; Escort Complete; Squire Despawn|aura guardian
Spell_Holy_ChampionsGrace|Dominance Aura|
Spell_Holy_Chastise||
Spell_Holy_CircleOfRenewal|Circle of Healing; Hallowed Dive|
Spell_Holy_CircleOfRenewal_Shadow|Shadowstep; Shadow Wave; Shadow Barrage|
Spell_Holy_Crusade|Hallowed Ground; Emergency; Dominion of the Ashbringer|
Spell_Holy_CrusaderAura|Divine Steed|
Spell_Holy_CrusaderStrike|Crusader Strike; Wake of Ashes|
SPELL_HOLY_DEVINEAEGIS|Divine Aegis; Dying Light; Holy Conduit|
Spell_Holy_Devotion|Arcane Focus; Toughness; Banish Frost Spectres|power blessed sunfruit totemic
SPELL_HOLY_DEVOTIONAURA|Devotion Aura; SHOWLABEL Only ON; Guardian|damage protection absorb argent burrower's dawn defensive effect improved physical sacrifice savior's shell sigmoid tactics
SPELL_HOLY_DISPELMAGIC|Mature Black Dragon Sinew; Enchanted Black Dragon Sinew; Dispel Magic; Immune Root/Snare/Stun; Mass Nullify|fear polymorph charm antimagic arcane arrival effect forbidden immunity lurch not pulse purge pvp restoration spirit subtlety there transporter trinket unpowered walk
Spell_Holy_DivineHymn|Sing|
Spell_Holy_DivineIllumination|Blinding Flare; Holy Precision; Reverence|
Spell_Holy_DivineIntervention|Menethil Statuette; Divine Shield; Sacrifice; Invulnerability|arcane bubble duty off sacred unkillable
Spell_Holy_DivineProvidence|Lightforge; Divine Bulwark; Divine Strike|c'thun essence radiance summon
Spell_Holy_DivinePurpose|Wrath|
Spell_Holy_DivineSpirit|Divine Spirit; Soul Engraving; Soul of the Tactician|master alpha ascendant beast elemental sage seer tender absorber abyssal aftershock alternator altruist ancestors ancestral animalistic arbiter arcanist archbishop armorer arsonist astral avoidant barbaric bastion battle belt benevolent black blade
Spell_Holy_Dizzy|Strider Presence; Harvest Swarm; Bethor's Potion|curse effect blow cracked elemental fel fell jammed malfunction mechanism show skull slightly stunning tipsy transporter variety vulnerability wow
Spell_Holy_ElunesGrace|Elune's Grace; Spell Vulnerability; Tranquil Spirit|astral elune victory blaumeux call crescent dreamwalker favor hippogryph lunar mark perfect plagueheart ride secrets smash
Spell_Holy_EmpowerChampion|Liberation Aura; Spiritual Protection; Dedication|
Spell_Holy_Excorcism|Holy Wrath; Fear Ward; Firegut Fear Storm|blast blazewind cleaver forgefire libram searing stun wilt wound
Spell_Holy_Excorcism_02|Exorcism; Sacred Cleansing; Blast Wave|improved shock altered bolt boon burst cauldron crusader excommunication flame flamebreak flameshocker's hammer inferno lava life lightning molten panic revenge righteous righteousness shield stormstrike strike toxin weapon windfury
Spell_Holy_EyeforanEye|Eye for an Eye|
Spell_Holy_Fanaticism||
Spell_Holy_FistOfJustice|Ground Smash; Haste Aura; Heaven's Blessing|might battlegear frenzy improved lawbringer
Spell_Holy_FlashHeal|Amplify Magic; Flash Heal; Gift of the Xavian|light binding bless bonfire cast cure empathy grenade improved item leper purify pushback reduction revival sale soul superbuff
Spell_Holy_GreaterBlessingofKings|Greater Blessing of Might|
Spell_Holy_GreaterBlessingofLight|Oath of Light|
Spell_Holy_GreaterBlessingofSanctuary|Strength of Soul; Shieldsworn|
Spell_Holy_GreaterBlessingofWisdom|Greater Blessing of Wisdom|
Spell_Holy_GreaterHeal|Greater Heal; First Aid; Enchant Bracer - Inferior Stamina|weapon lesser minor chest gloves cloak spirit agility power intellect shield superior boots strength healing resistance imbue oil grand mana wand impact necklace protection stats striking crusader deflection fire hand
Spell_Holy_HarmUndeadAura|Rabies; Volatile Infection; Noxious Catalyst|corrupted agility decayed muculent rot strength biletoad breath creeping decay dysentery fever fungus ghoul highland intellect irradiated light mirkfallon mold plague putrid rediscovering slaying slime spirit stamina tetanus undead venom
Spell_Holy_Heal|First Aid; Holy Word: Shield; Shadow Word: Befuddle|healing potion self drink light great tongue bastion block cookie's cooking copy divine druid's eternal favor flash invulnerability leeching mana minor pet power quest recovery resurrect revelation righteous saved spike
Spell_Holy_Heal02|Heal; Healing Wave of Antu'sul; Improved Healing|cheaper druid shapeshifting
Spell_Holy_HealingAura|Helping Hand; Uther's Light; Master Healer; Health Regeneration|judgement blessed copy crusader echo heal healing instant justice lasting rapid sanctified seal wisdom
Spell_Holy_HealingFocus|Twilight Focus; Ghost Vision; Awakening|
Spell_Holy_Heroism|Eruption!|
Spell_Holy_HolyBolt|Yellow Rose Firework; Snake Burst Firework; Holy Light; Forsaken Skill: Holy; Moist Towelette|nova all bolt cleanse demon devotion effects enchanted fire heal healing improved kill prayer purity reaper remove resurrection righteous sacred shield shock smite spinal tome
Spell_Holy_HolyNova|Holy Nova; Holy Power; Totemic Power|purpose
Spell_Holy_HolyProtection|Exorcism Censer; Rohan's Exorcism Censer; Prophetic Aura; Zayus's Exorcism Censer; Prayer of Protection; Uber Heal Over Time; Divine Spirit|slayer undead dragon slaying 108 141 198 altar beast bounty charismatic copy corrupted crafted debuff fear heart hope light mana moment nature's renewed shadows surging unleashed valor wild
Spell_Holy_HolySmite|Smite; Crusader Strike; Judgement of Light Intermediate|conversation zephras seal increase sit while alvarion bear caught cult data destroy disguise dispel duration eavesdropped fire free gathered gift gloves good high improved leyline magic make might omarion's order
Spell_Holy_HopeAndGrace|Increased Fortitude|
Spell_Holy_ImprovedResistanceAuras|Improved Sanctuary; Iron Creed|
Spell_Holy_InnerFire|Righteous Flame On; Inner Fire; Holy Word: Protect|sanctuary bind consecration moonlight beacon blanket complete consecrated copy cremation divine effect escort flower ground iii improved lake level omen's picnic shower spotlight zeal
Spell_Holy_LayOnHands|Lay on Hands; Levitate; Holy Affinity|ward healing water alterac altruist apply blessed blessing controller inspiration juice poultice powerful shahram spring sunfruit superior walk
Spell_Holy_LesserHeal|Lesser Heal|
Spell_Holy_LesserHeal02|Heal; Slip'kik's Savvy; Oracular Heal|sacrifice bloodbonded bloodstorm health bloodlight cleanse coeffecient grove idol invigorate jewel libram life offering purification sanctuary sanguine talisman totem vampirism
Spell_Holy_LightsGrace|Light's Grace; Grace of the Seven|
Spell_Holy_MagicalSentry|Arcane Spirit II; Arcane Spirit III; Arcane Intellect|burning fist healthy insight mana reactive righteousness seal stone
Spell_Holy_MindSooth|The Eye of Divinity; Comprehension Charm; Mark of the Queen; Mind Soothe; Fury of Ragnaros; Arcane Might|aura concentration ironweave battlesuit calaboulder cannon charms conjure decipher divine fire improved invis khadgar's manaling precision priest protection research see summon unlocking
Spell_Holy_MindVision|Red, White and Blue Firework; Mind Vision; Sleep; Firebolt|shot arrow fire flaming light lightning power sanctity songflower analyzing area aura blast brilliant cannonball chromatic discharge electric ephemeral fireball flame frost heal infusion keeper's kill lash legacy libram lullaby
Spell_Holy_NullifyDisease|Occult Poison I; Cure Disease; Black Rot|
Spell_Holy_PainSupression|Pain Suppression|
Spell_Holy_Penance|Mass Penance; Cremation|
SPELL_HOLY_PERSECUTION|Radiant Light; Hallowed Dive|
Spell_Holy_PersuitofJustice|Pursuit of Justice; Holy Might|
Spell_Holy_Power|Inspiration Exemplar|
Spell_Holy_PowerInfusion|Power Infusion; Degreelessness Mode; Fire's Glow|decharge enchanted other
Spell_Holy_PowerInfusion_Shadow|Dark Sacrifice|
Spell_Holy_PowerWordBarrier|Divine Sacrifice; Sacrifice Redeemed; Power Word: Barrier|conjure portal
Spell_Holy_PowerWordShield|Shield of the Faith; Zandalar Signet of Serenity; Power Word: Shield; Uther's Light Effect; Harm Prevention Belt|500 deal divine improved protection
Spell_Holy_PrayerOfFortitude|Prayer of Fortitude|
Spell_Holy_PrayerOfHealing|Syncretist's Sigil; Scarlet Illusion; Humanoid Slaying; Track Humanoids|black dragonkin repentance squire summon
Spell_Holy_PrayerOfHealing02|Prayer of Healing; Arcane Protection; Healing Circle|blessing divinity gift libram life light sun totem
Spell_Holy_PrayerOfMendingtga|Prayer of Mending|
Spell_Holy_PrayerofShadowProtection|Prayer of Shadow Protection; Summon Portal Ground State; Ethereal Charge|
Spell_Holy_PrayerofSpirit|The Friends We Made Along the Way; Prayer of Spirit; Lordaeron's Blessing|
Spell_Holy_PureOfHeart|Soul Warding|
Spell_Holy_Purify|Item - Purify; Dispel Poison; Holy Reach|box cleansing destroy after phase ritual venomclasp
Spell_Holy_PurifyingPower|Purifying Power|
Spell_Holy_Rebuke|Rebuked; Aura of Zeal|
Spell_Holy_RemoveCurse|Remove Curse; Disenchant; Forbearance|ghostly greater strike
Spell_Holy_Renew|Cleanse; Julie's Blessing; Flow of the Northspring|dark decay feed fungal greater heal heroism improved lifeforce pain refinance regrowth resolve reward vitality warrior's
Spell_Holy_Restoration|Divine Protection; Indomitable Spirit; Hammertoe's Sacrifice|healing aura desperate elune jarkal's light malleable necklace pacify powerful prayer psychometry repair self talvash's translation ward
Spell_Holy_Resurrection|Waiting to Resurrect; Summon Hammertoe's Spirit; Revive Dig Rat|heal override redemption scarlet channel elune hyper life prayer resurrected revall sec symbol
Spell_Holy_Retribution|Extract Essence; Exorcist|
Spell_Holy_RetributionAura|Conviction; Seal of Fury; Judgement of Fury|echo enraging light
Spell_Holy_ReviveChampion|Crusader's Zeal|
Spell_Holy_RighteousFury|Forge Verigan's Fist; Judgement; Improved Judgement|
Spell_Holy_RighteousnessAura|Righteous Aura III; Seal of Wisdom; Judgement of Wisdom|tap battlegear echo eternal fury improved justice life pain
Spell_Holy_Rune|Holy Power|
Spell_Holy_SealOfBlood|Seal of Martyrdom; Judgement of Martyrdom|
Spell_Holy_SealOfFury|Seal of Fury; Improved Righteous Fury; Grip of Command|libram alacrity avenging awe consecrated devoted divinity hand plenty reckoning wrath
Spell_Holy_SealOfMight|Hammer of Justice; Crusader's Hammer; Improved Hammer of Justice|cooldown crimson crusade hammers highlord's judgement loa reduction stormstrike
Spell_Holy_SealOfProtection|Blessing of Protection; Seal of Protection; Guardian's Favor|improved rajaxx shield
Spell_Holy_SealOfSacrifice|First Aid; Apprentice First Aid; Journeyman First Aid|sacrifice artisan blessing crafting expert hand leech pulse sanctuary sanguine seal
Spell_Holy_SealOfSalvation|Holy Specialization; Charisma; Deaden Magic|anathema benediction blessing criticals improved increased salvation
Spell_Holy_SealOfValor|Blessing of Freedom; Seal of Fortitude (NSE); Seal of Fortitude III (NSE)|fire frost shadow aura battle
Spell_Holy_SealOfVengeance|Twin Disciplines|
Spell_Holy_SealOfWisdom|Wisdom Aura; Blessing of Wisdom; Improved Blessing of Wisdom|
Spell_Holy_SealOfWrath|Presence of Might; Proxy of Nozdormu; Fist of Ragnaros; Seal of Reckoning; Seal of Reckoning Effect|justice divine echo fury judgement
Spell_Holy_SearingLight|Holy Fire; Attuned Dampener; Focus|light blessing blinding bolt judgement nordrassil power shock
Spell_Holy_SearingLightPriest|Searing Light; Infusion of Light; Light and Dark|
Spell_Holy_SenseUndead|Bottled Screams; Sense Undead; Visions of the Past; Copy of Visions of the Past|dimensional extra ghost pirates revealer summon vanquisher
Spell_Holy_Serendipity||
SPELL_HOLY_SILENCE|Prophecy of a King's Demise; Prophecy of a Desecrated Citadel; Prophecy of a Broken Vow; Prophecy of a Thousand Lights; Shadow Word: Silence; Silencing Shot; Arcane Bomb|affliction awakened chaos city confession curse enthralled fetish gehennas' good grim imprisoned infatuation lost malice mana manners megabomb path pity quickened seven thro tribe unstable verdant visitors winter
Spell_Holy_SpellWarding|Spell Warding; Never Known Defeat; Last Rites|
Spell_Holy_SpiritualGuidence|Spiritual Guidance; Holy Power; Lightning Shield|enlightenment totemic
Spell_Holy_Stoicism|Vampiric Touch|
Spell_Holy_SummonChampion|Boosted Stats|
Spell_Holy_SummonLightwell|Lightwell; Lightwell Renew; Thunder Stomp|divine heart light reach
Spell_Holy_SurgeOfLight|Divine Light; Secrets of the Light;  Secrets of Elune|dying loa reclamation shrinker surge undeath world
Spell_Holy_SymbolOfHope|Spire of Sacrifice|
Spell_Holy_TestOfFaith|Benevolence; Absolution|
Spell_Holy_TurnUndead|Turn Undead; Hunger...; Turn Evil|
Spell_Holy_UnyieldingFaith|Hand of Reckoning|
Spell_Holy_Vindication||
Spell_Holy_WeaponMastery|Righteous Strength; Righteous Fire; Righteous Blasting|
Spell_Holy_WordFortitude|Arcane Mantle of the Dawn; Power Word: Fortitude; Improved Power Word: Fortitude|
Spell_Hunter_ExoticMunitions_Frozen|Freezing Trap; Freezing Arrow|
Spell_Hunter_ExoticMunitions_Incendiary|Incendiary Shot|
Spell_Hunter_IceTrap|On Thin Ice; Freeze Water|
Spell_Hunter_LoneWolf|Greeting Bark|
Spell_Ice_Lament|Bindings of the Windseeker; Infallible Mind; Ice Barrier; Cold Blood|frostbitten
Spell_Ice_MagicDamage|Blue Firework; Distracting Spit; Claw Cover; Minor Scorpion Venom|ray shrink frost blast freez grow matic precision shot super transmogrify
Spell_Ice_Rune|Fool; Swift Judgement; Frost Resistance|
Spell_lfieblood|Undying Leaf|
spell_lifegivingseed|Slimy Pinecone|
SPELL_LIFEGIVINGSPEED|Hidden Boots; Hidden Bracers|
Spell_Lightning_LightningBolt01|Identify Brood; Thundershock; Create Witherbark Totem Bundle|shot hand activate arrow bomb charge disjunction disk elemental flaming force justice power reactive static strike vaelastrasz wind alacrity arcano argent ascendance avenger ball blackhand blades blast blaster blasting bolt
Spell_Mage_AlterTime_Active|Time Stop|
Spell_Mage_ArcaneOrb|Arcane Bloom; Arcane Orb|
Spell_Mage_ArcaneOrb_nightborne|Lunar Expulsion|
spell_Mage_Flameorb|Spirit of Retribution|
Spell_Mage_FocusingCrystal|Geode Pulse|
spell_Mage_NetherTempest|Runic Tempest|
Spell_MageArmor|Mage Armor|
Spell_Magic_FeatherFall|Rough Vulture Feathers; Jungle Stalker Feather; Tribal Raptor Feathers; Long Elegant Feather; Slow Fall; Noggenfogger Elixir; Magic Wings|aviana's blessing muisek parachute pawne's quill sharpbeak's swoop trophy washte wildkin
Spell_Magic_GreaterBlessingofKings|BM Only ON; Greater Blessing of Kings|
Spell_Magic_LesserInvisibilty|Lesser Invisibility; Charm (Possess); Fade|teleport simple arcane invis manifestation mirage rift shahram shroud spawn animation anticipation apparition banish block cantation chained copy coward curse cutting desert diminution dream elemental elusiveness emerald eranikus eye group
Spell_Magic_MageArmor|Iron Will; Gnomish Mind Control Cap; Unbreakable Will|power arcane blessing cloud heart holy kings off only purple resistance ride stout tag totemic vehicle
Spell_Magic_ManaGain|Arcane Recovery; Astral Power; Naga Form|imbue flame frost greater mana accuracy baleflame balefrost boosted chillknife chronosalvage elixir endless essence fast iceknife lesser manablade precision quickening regeneration restorative spark striking
Spell_Magic_PolymorphChicken|Kim'Jael's Stuffed Chicken; Gnomish Battle Chicken; Polymorph: Chicken; Chicken Other; Flee|summon cluck caravan crystal farm gizelton hex mechanical peasant poultry prairie precision quitter recombobulate resonite scope transform wild wood
Spell_Magic_PolymorphPig|Goretusk Snout; Battleboar Snout; Summon Tamed Boar; Summon Boar Spirit; Polymorph|pig
Spell_Magic_PolymorphRabbit|Miniature Morphologic Mimic Encabulator; Trapped Game; Out of breath!; Miniature Morphologic Mimic Encabulate|
spell_Mekkatorque_bot_redwrench|Activate; Cable; Gears|applied cooldown elbow grease hard lift lower pull
Spell_Misc_ConjureManaJewel|Gem Explosion; Wolfshead Helm Energy; Arcane Resistance|archmagister's perception wisdom
Spell_Misc_Drink|Resupply; Potion Toss; Special Brew|
Spell_Misc_EmotionAfraid|Scared; WoW Variety Show - Health Drain!; Threatening Roar|concerned curse despair flee stomp thunder
Spell_Misc_EmotionAngry|Hot Blooded|
Spell_Misc_EmotionHappy|WoW Variety Show - Healthy Competition!; Feeling much better, thank you!; Dreamharvest|create fireworks friend object permanence pupper
Spell_Misc_EmotionSad|WoW Variety Show - Unhealthy!; Despair; Curse of Despair|arcane defeated frightened idiocy scolded
Spell_Misc_Food|Well Fed|
Spell_Misc_HellifrePVPHonorHoldFavor|Veteran of the Third War|
Spell_Misc_WarsongBrutal|Timbermaw War Banner; Battle Hardened|
Spell_Misc_WarsongFocus|Ashenvale Rallying Cry|
Spell_Nature_AbolishMagic|Green Firework; High Potency Radioactive Fallout; Living Essence; Arcane Quickener; Dampen Magic; Abolish Magic; Wrath|summon viscidus cloud corrupted disease passive spores egg dream earthstrike fog gas hive'zora poison power slime slowed spore toxic agility amplify attunement beacon bestial blood breath burst chest choking copy
Spell_Nature_Acid_01|Essence of Water; Fel Creep; Corrosive Acid; Acid Spit; Acid of Hakkar|breath slime armor bile burst corroding corrupted deadly dissolve earthborer poison shock shot spray tunneler volley vomit
Spell_Nature_AgitatingTotem|Rot Totem; Blackmaw Ritual Totem; Blood Offering|
Spell_Nature_AncestralGuardian|Combat Endurance; Wolfshead Helm Rage; Berserker Rage|battle fury improved inner thrill unleashed
Spell_Nature_AstralRecal|Astral Recall; Detect Gahz'ridian; Reckless Charge|brood power arko'narin black blue bronze green red strength
Spell_Nature_AstralRecalGroup|Faerie Dragon Muisek; Powerful Mojo; Group Astral Recall; Choose Power; Teleport to Azshara Tower|bonus shield absorption answer avenger battlegear elemental enigma's eternal judgment justice magic mana secrets trappings vaulted
Spell_Nature_BloodLust|Bloodlust III; Quick Bloodlust; Unholy Frenzy|blood bloodthirst fury berserking blessing corrupted creeping dedication deep farseer plague primal rage scar shirvallah untamed
Spell_Nature_Brilliance|Meditation; Brilliance Aura; Slavedriver's Cane|air greater polymorph tranquil
Spell_Nature_CallStorm|Lightning Storm; Lightning Cloud; Call of Thunder|beam conduit energized entropic eye furious shield static sting
Spell_Nature_ChainLightning|Chain Lightning; Chained Bolt; Forked Lightning|lighting megavolt strike thundercrack wave
Spell_Nature_CorrosiveBreath|Wailing Essence; Poison; Corrosive Poison; Poisonous Spit|bolt toxic venom volley acid spider toxin abomination ancient anguished aspect aura baneful bloodpetal bottle breath caustic charge copy deadly effect fatal fel foul gas instant lethal localized mind minor
Spell_Nature_CrystalBall|Omen of Clarity|
Spell_Nature_Cyclone|Breath of Wind; Mountain Giant Muisek; Enveloping Winds; Azrethoc's Flight; Windfury Weapon|sand summon blast burning downpour dust energize field frostbolt greater harden howler howling hurricane mender skin stilled stoned storm thunderfury torrential vortex
Spell_Nature_DiseaseCleansingTotem|Disease Cleansing Totem; Disease Cleansing Totem Effect; Disease Cleansing Totem Passive|
Spell_Nature_DoublePolymorph2|Mass Polymorph|
Spell_Nature_Drowsy|Wither Touch; Cursed Blade; Banshee Curse|shot tranquilizing poultry precision 800m blood bows consume crossbows dreadmaul experiment guns impotence out shadowhorn spit tuten'kash
Spell_Nature_DryadDispelMagic|Handstitched Leather Pants; Minor Mana Potion; Lesser Healing Potion|vest wild scale cloak glacial icy boots breastplate cured frosty gauntlets gloves hide polar bag black bracers greater heavy leggings mageweave wrists armor belt blood brown cloud cowl crimson curse
Spell_Nature_EarthBind|Essence of Air; Summon Prismatic Exiles; Encasing Webs; Gust of Wind|wing buffet teleport web azshara enveloping flap sand tower winds windwall bronze brood channel colossals cyclonian delayed disease exile gryphon harsh magma mischievous power shackles spider spin spirit storm storms
Spell_Nature_EarthBindTotem|Strength of Earth Totem; Uldaman Boss Agro; Uldaman Sub-Boss Agro|emberseer enhancing start summon totems vigor
Spell_Nature_EarthElemental_Totem|Call of the Earth|
Spell_Nature_Earthquake|Lava Core; Fertile Soil Sample; Mining; Find Minerals; Cracking Stone|summon earth earthen tremor awaken elemental ground guards mind quake rumbler wild aperture bound cave crumbling destroy destroyed dig dirt dive draw dwarf effect empathy eruption etc fissure forging gelkis
Spell_Nature_EarthShock|Earth Shock; Conjure Fel Salve; Concussion|blessing bonus crit crystal shaman theradras
Spell_Nature_ElementalAbsorption|Shield of the Elements; Shamanistic Focus; Devour|elemental rebuke
Spell_Nature_ElementalPrecision_1|Elemental Instability|
Spell_Nature_ElementalShields|Fiery Infernal Core; Corrosive Pool; Elemental Instability; Toxic Emission|concoction emerald rad radical recomposed reflector resistance unstable ventilation ward
Spell_Nature_EnchantArmor|Stone Slumber; Presence of Mind; Improved Tactical Mastery|mental stoneskin strength
Spell_Nature_EyeOfTheStorm|Eye of the Storm; Smoke; Void|
Spell_Nature_FaerieFire|Faerie Fire; Phantom Strike|
Spell_Nature_FarSight|Far Sight|
Spell_Nature_FocusedMind|Waking Nightmare; Immersed|
Spell_Nature_ForceOfNature|Parrot Cage (Green Wing Macaw); Parrot Cage (Hyacinth Macaw); Parrot Cage (Senegal); Parrot Cage (Cockatiel); Summon Silithid Grub; Force of Nature; Charm Beast|form moonkin treant allies ally call corrupt demented draconic dragon druid faerie falcon's forces passive scorpok shadra spawn speak spirit strike
Spell_Nature_GiftoftheWaterSpirit|Boon of Water; Living Spirit|
Spell_Nature_GiftoftheWild|Sigil of the Keeper; Kingly Conviction|
Spell_Nature_GroundingTotem|Grounding Totem; Grounding Totem Passive; Slow|energize armor ar'lia blast clip crippling crusader's exhaustion head hunter magnetic nullify pull purge rogue rush shock summon wrath
Spell_Nature_GuardianWard|Forked Tongue; Black Kingsnake; Brown Snake; Crimson Snake; Cobrahn Serpent Form; Flametongue Totem; Flametongue Totem Proc|summon boa cobra jungle albino attack green reflexes ribbon scarlet slayer water
SPELL_NATURE_HEALINGTOUCH|Healing Touch; Nature Channeling; Arei Transform|grace collect elixir endless full heal hot lifebloom mistletoe natural naturalist rejuvenation springs water weak
Spell_Nature_HealingWaveGreater|Chain Heal; Heal Brother; Nature's Focus|healing ages improved restore wave
Spell_Nature_HealingWaveLesser|Lesser Healing Wave; Healing Focus|
SPELL_NATURE_HEALINGWAY|Healing Way; Healing Echoes; Healing Ward|aura
Spell_Nature_InsectSwarm|Insect Swarm; Locust Swarm; Idol of the Swarm|focus bee butterfly carrion celestial cruelty feline float like mass sting
Spell_Nature_InvisibilityTotem|Grace of Air Totem; Calm Dragonkin; Air Totems|
Spell_Nature_Invisibilty|Haste; Dodge; Blur III|out camouflage fade invisibility phase smoke bomb bonus cloaking cloud dryad enchanted faded greater lightning magic mastery onin's passive phantom's potion quick quickness reflexes shadowskin sidestep unseen veil
Spell_Nature_Lightning|Lightning Bolt; Lizard Bolt; Polymorphic Ray|blast shield souls totem wrath arcane aura breath cell chain corrupted cosmic discharge electricity electrostatic faulty innervate jumping lightning's polarity power ribbon shift sonic spark spear static storm unleashed wail
Spell_Nature_LightningBolt|Flash; Memory of Wushoolay; Best Served Cold|
Spell_Nature_LightningOverload|Lightning Overload; Lightning Volley; Thunder Stomp|roar
Spell_Nature_LightningShield|Lightning Shield; Crystal Protection; Gahz'rilla Fang|thorns dmg barrier static altar aura binding blazing bramble brambles bristlecone burden corrupted detection electricity fiery gauntlets give gloomshroud green heretic hide improved razor razorsteel resistance root rune shadowguard shell
Spell_Nature_MagicImmunity|Healing Wave; Wither Strike; Moss Covered Hands|increased cost reduced reduction totem seal shock chance cooldown damage duration heal holy improved increase lesser shield cast chain cleanse faster feet fire flame judgement light lightning proc raging regrowth
Spell_Nature_ManaRegenTotem|Mana Spring Totem; Rising Spirit; Silent Resolve|totems regeneration restorative water
Spell_Nature_MassTeleport|Mol'dar's Moxie|
Spell_Nature_MentalQuickness|Mental Dexterity|
Spell_Nature_MirrorImage|Anticipation; Setup; Focused Mind|image mirror transparent
Spell_Nature_MoonGlow|Replenish Spirit; Detect Elven Gems; Quickness|astral aura auras blessing collapse collapsing druidic earthen elune elune's fire's focus glow guardian healing influence light lunar mark mastery meditation moonfury moonkin moonsurge moonwell's power powered sigil spiritual star
Spell_Nature_MoonKey|Conjure: Lockpick; Pick Lock; Lockpicking|ashcrombe's command rack staff summon thieves' tool transponder unlock
Spell_Nature_NatureResistanceTotem|Idol of Ursine Rage; Idol of the Raging Shambler; Vilebranch Totem; Nature Resistance Totem; Spirit Totem; Attuned|nature's splendor
Spell_Nature_NaturesBlessing|Resist Nature II; Tree Form (Passive) 2; Nature's Grace|force healing
Spell_Nature_NaturesWrath|Talon of Tethis; Raptor Talon Amulet; Windfury Talon; Plainstrider Talon; Guile of the Raptor; Nature Specialization; Trample|nature's barkskin claw curse giantstalker grasp grip mine rampage sharptalon's talons thorn thorns volley witchwing wrath
Spell_Nature_NatureTouchDecay|Petrified Bark; Tree Form; Free Master; Aura of Rot|poison earthgrab cloud corrosive itch ooze passive planted snare totem
Spell_Nature_NatureTouchGrow|Timberling Sprout; Branch of Cenarius; Heartswood; Heartswood Core; Herbalism; Moss Hide; Quest - Summon Treant|cultivation nature's reach
Spell_Nature_NullifyDisease|Mind-numbing Poison; Mind-numbing Poison III; Abolish Disease; Infected Wound; Jin'Zil's Curse|plague fevered arthas blight dark dredge effect enzyme fatigue festering foul gift mist odor pox putrid rash sickness silithid wither
Spell_Nature_NullifyPoison|Scorpid Stinger; Stonelash Scorpid Stinger; Stonelash Pincer Stinger; Gorishi Sting; Cure Poison; Nullify Poison; Leech Poison|deadly venom atal'ai barbed bees bites bloom creeper festering gland immature killer milking resist sac stalker stinging trauma unruptured wicked
Spell_Nature_NullifyPoison_02|Abolish Poison; Abolish Poison Effect; Anti-Venom|potent powerful protection smolderweb strong
Spell_Nature_NullWard|Earthen Sigil; SHOWLABEL Only OFF; Stasis Effect; Chant of Regeneration III|totem elemental protection aura decoy leatherworking mastery totemic tribal
Spell_Nature_PoisonCleansingTotem|Poison Cleansing Totem; Poison Cleansing Totem Passive; Poison Cleansing Totem Effect|serpent atal'ai sting
Spell_Nature_Polymorph|Explosive Sheep; Silenced; Pacified; Hex|backfire binary bleat comprehension effect failure glorious heal wild
Spell_Nature_Polymorph_Cow|Soft Cow Doll; Inactive|
Spell_Nature_Preservation|Enhanced Restoration|
Spell_Nature_ProtectionformNature|Treant Muisek; Packet of Tharlendris Seeds; Nature Mantle of the Dawn; Savage Frond; Summon Timberling; Summon Ghost Saber; Summon Deepmoss Matriarch|bot party aspect baby blessing copy cultivate distiller ectoplasmic enchanted felvine form gift greater idol longevity mushroom nature's polly renewal seal shard slumbering snufflenose spirit swiftbloom swiftearth tarantula wild
Spell_Nature_Purge|Vodouisant's Vigilant Embrace; Frost Resist; Fire Resist; Summon Spirit of Old|permanent magic blackhand devour evocation guard air apparatus assay awak boar bolster bolts booming cerebral charged cocktail compound cortex crimson decoy defibrillate defibrillated dreadweaver echeyakee's effect electricity epiphany field flap
Spell_Nature_RavenForm|Owl Form; Aspect of the Hawk; Nature's Swiftness|armor power aspects brittle deadly dread fragile mercurial raven restless shield stormcrow strength unrestrained unstable
Spell_Nature_Regenerate|Ancestral Spirit; Poison Cloud; Spider Poison|meditation poisonous abyss affinity afrasa bile blood boosted chained essence ethereal form healing loa mana minor nimble override putrid regeneration rejuvenation reputation scorpion shard sludge stab stamina stormpike touch toxin
Spell_Nature_Regeneration|First Sigil Fragment; Second Sigil Fragment; Third Sigil Fragment; Mark of the Wild; Beast Claws; Beast Claws III|gift improved
Spell_Nature_Regeneration_02|Spirit Bond; Emerald Weakness; Emerald Influence|nature's wrath
Spell_Nature_Reincarnation|Animist's Caress; Taunt; Improved Taunt; Endurance Training|giant hunter nether rebirth stalker twisting
Spell_Nature_Rejuvenation|Regeneration; Demon Breath; Wild Regeneration|duration increased bang bonus drum improved infinite lift light mending pain renew shadow wisdom word
Spell_Nature_RemoveCurse|Remove Lesser Curse; Sentry Totem; Siphon Health|cursed domination doom fel infinite midnight shatter
Spell_Nature_RemoveDisease|Skeletal Artifact; Cure Disease; Nullify Disease; Tharnariun Cure 1|
Spell_Nature_ResistMagic|Summon Viper|
Spell_Nature_ResistNature|Ancient Petrified Leaf; Mending; Nature Resist; Nature Affinity|regrowth dream emerald improved power resistance
Spell_Nature_Riptide||
Spell_Nature_RockBiter|Rockbiter Weapon; Rockbiter Weapon (Passive); Rockbiter Weapon Taunt|cenarion favor proc
Spell_Nature_Rune|Heart of the Treant; Nature Resistance|
Spell_Nature_Sentinal|Perceptive; Moonglow; Fury of the Frostwolf|general's salvation stormpike's warcry
Spell_Nature_ShamanRage|Consumed By Rage; Shamanistic Rage; Overconfidence|love overwhelming quenched vengeful
Spell_Nature_SicklyPolymorph||
Spell_Nature_SkinofEarth|Earth Shield; Grounded Lightning|
Spell_Nature_Sleep|Slumber; Slumber III; Hibernate|meditation deep dream dreamless freeze sling blink camping chained cloud crystalline dead debilitated dirt divine druid's dust essence fog gneuromantic greater health improved ink intellect just mental mindfulness minor mud
Spell_Nature_Slow|Infernal Lasso; Shackle Undead; Slowing Ooze; WoW Variety Show - Lethargy!|blessed chains dead fetters sleep wake zeal
Spell_Nature_SlowingTotem|Imbued Skeletal Fragments; Summon Gorishi Grub; Force of Will; Totem Challenge|
Spell_Nature_SlowPoison|Slow Poison II; Slowing Poison|
Spell_Nature_SpiritArmor|Savage Guard; Spirit Armor; Nature Protection; Immunity: Nature|elemental green shield aligned aura earthmother ectoplasm evolving fury gift guardian mark natural nature's persistent plague roar slime warding
Spell_Nature_SpiritWolf|Echo of the Alpha; Feral Spirit; Beast Slayer; Dismiss Pet|increased wolf ghost damage giantstalker ally crit dragonstalker form speed summon swiftness tamed armor avoidance bloodscalp cat dire feline greater health improved increase instant move nature's skullsplitter stalker's tree wolves
Spell_Nature_StarFall|Arcane Missiles; Arcane Missile; Moonfire|improved moon wrath fire lunar 000 attack bite blast bolt bombardment channeling copy ferocious holy mangle moonshadow moonweave nefarius power radiant resistance rip shield shred stars stormcaller's swipe umbral waxing
Spell_Nature_StoneClawTotem|Stoneclaw Totem Passive; Stoneclaw Totem Effect; Unbridled Wrath|barkskin battlegear earth's grasp improved might
Spell_Nature_StoneSkinTotem|Mysterious Relic; Crystal Unlocking Mechanism; Stoneskin Totem; Guardian Totems; Corrupted Stoneskin Totem|
Spell_Nature_StormReach|Elemental Reach; Electrostatic Discharge; Faulty Wiring|accuracy arcane bolt bouncing channel charged energized hyperconductor overload rebirth static summon vessel winds
Spell_Nature_StrangleVines|Entangling Roots; Naraxis Web; Miring Mud|brambles crushing entangle whipweed bloom curse earthbound earthgrab embrace entrapment force fungus improved mirefin mountain nightmare rootbinder's shot will
Spell_Nature_Strength|Massive Mojo; Heroic Strength; Furious Howl; Potion Strength II|acuity agamaggan's ages attack blade bogling boosted buff celebrate destiny enlarge enraged festival fortune full fury good grown indomitable mental physical power prowess rage retrieve spirit surge times
Spell_Nature_StrengthOfEarthTotem02|Essence of Earth; Earthbind Totem; Earthbind Totem Passive; Spirit Totem|disjunction elemental totems
Spell_Nature_Swiftness|Gift of Galloping; Horse Riding; Wolf Riding; Ram Riding|summon charger felsteed nightmare teach alpha apprentice dreadsteed forsaken galestrider horsemanship journeyman kodo mechanostrider not piloting raptor skeletal temp tiger translate undead warhorse
Spell_Nature_Thorns|Claw Cover; Razor Mane; Thorns Aura|lasher phase dmg altar arcane barbs bulwark economy fire frost green improved razorhide reagent shield shield2 spiked spikes sweep thornling tower
Spell_Nature_Thorns_Iron|Malignant Root|
SPELL_NATURE_THUNDERCLAP|Thunder Clap; Thundercrack; Shockwave|fish flameshocker's terminator thundercrash touch
Spell_Nature_TimeStop|Swiftness; Clever Traps; Divine Intervention|beacon exhaustion fevered newtest silithyst stop temporal time traces
Spell_Nature_Tranquility|Elemental Air; Flight of the Peregrine; Naralex's Awakening; Call of the Forest|healing improved martyrdom mastery rain tidal twisted
Spell_Nature_TremorTotem|Tremor Totem; Tremor Totem Passive; Tremor Totem Effect|
Spell_Nature_UndyingStrength|Undying Strength; Frostmane Strength; Ancestral Healing|fengus' ferocity fortitude
Spell_Nature_UnrelentingStorm|Lightning Mastery; Rolling Thunder; Dreamstate|totem astral conductive currents elements flow life spark squall
Spell_Nature_UnyeildingStamina|Great Stamina; Leader of the Pack; Endurance|bloom boosted chance critical endless fortitude fungal scroll
Spell_Nature_Web|Forest Spider Webbing; Spider's Silk; Webwood Spider Silk; Thick Spider's Silk; Entangle; Summon Tamed Spider; Hanging Thread|crystal fang ironweb lethtendris's pristine shadow spidersilk spray sticky surgical webbed wrap
Spell_Nature_Windfury|Windfury Totem; Agamaggan's Agility; Corrupted Windfury Totem|elemental flametongue lightning resistance shield
Spell_Nature_WispHeal|Mind Quickening Gem; Shock; Lightning Bolt Proc V; dmg|arcane injured root agamaggan critical critically dark dead death detonate dmg10 dmg11 dmg2 dmg3 dmg4 dmg5 dmg6 dmg7 dmg8 dmg9 echo electrified escape field immune mass near net power red
Spell_Nature_WispSplode|Arcane Infused Gem; Enthusiastic Wisp; Arcane Burst; Arcane Explosion; Wisp Detonate|mana shapeshifter affinity air all aspects band bloodtooth charged clever collapsing convection convoke depleted detonation dirk's dispell elven failure flame gate illusion illusionary impact inspired jaunt lunar manamorph memory might
Spell_Nature_WispSplodeGreen|Building Inspiration; Roar of the Grove; Transiting Realities|affliction awakened fury nature's prismatic wisp
Spell_Nature_WrathV2|Remove Protection|
Spell_Necro_DischargeNecroticCore|Air Construct Core|
Spell_Necro_NecroticCore|Wind Hollow Essence|
SPELL_NZinsanity_FearofDeath|Dreadful Screech|
Spell_Priest_DivineStar_Shadow|Stalking Shadows|
Spell_Priest_Plea_Blue|Purify|
spell_priest_shadoworbs|Gravity Well|
Spell_Sandbolt|Dust Storm|
Spell_Sandstorm|Desert Winds|
Spell_Shadow_AbominationExplosion|Corruption; Exploding Cadaver; Crypt Scarab Suicide|bile spawn putrid acidic breath burn disease explosion fel improved pervasion slime slimes sludge weakening zombie
Spell_Shadow_AnimateDead|Overwhelming Stench; Chest Pains; Wavering Will|dead cheat corrosive curse death effect eternal frailty might ooze plaguebringer play relentless sap slumber summon touch weakness
Spell_Shadow_AntiMagicShell|Rune Thread; Fragment of the Nightmare's Corruption; Magic Resistance; Natural Resistance; Anti-Magic|immune all barrier black blessing brain channeling doom eye green holy immol'thar kel'thuzad march nefarian's physical protection ritual sacrifice shell shield ward wash
Spell_Shadow_AntiShadow|Shadow Guard; Fortitude of the Scourge; Shadow Protection; Seal of Reckoning; Shadow Ward|summon channeling deviate curse ectoplasm shield wind black emberseer encage evolving ritual aegis aku'mai amnennar barrier blackfathom brand burst cannon channel circle coldbringer consume courage damage dark darkmaster deception devourer
Spell_Shadow_AuraOfDarkness|Bane of Doom; Deafening Screech; Silithid Swarm|summon curse dark darkness phantom shadows bug call confused corrupted creeping death deepening delirious dreadful dupe effect enveloping fright haunted haunting illusions intimidation iron kirtonos madness mark mind offering oppressive
Spell_Shadow_BlackPlague|Life Tap; Feed Sarilus Passive; Forsaken Skill: Shadow|haunting shade backlash breastplate capture clone consume curse demon devouring dimensional fear feast forged grasp jin'do lucifron's malfurion's ooze phantoms plague siphon soul spirits stygian suffering summon swamp void weaving
Spell_Shadow_BloodBoil|Hakkari Blood; Blood Boil; Blood Pact; Blood Nova|bloodstorm drive impact infernal
Spell_Shadow_Brainwash|Intense Concentration; Creeping Nightmare; Brain Damage|
Spell_Shadow_BurningSpirit|Life Tap; Burning Spirit; Splintered Obsidian|assimilate dive focus improved
Spell_Shadow_CallofBone|Plague Cloud; Plague Mind; Wandering Plague|diseased infected rot bite black blooming bone contagion copy disease foul grim injection mutating nightmare putrid reach recurrent retching seething shield shot sludge spine stench
Spell_Shadow_CarrionSwarm|Acceptable Scorpid Sample; Untested Scorpid Sample; Cockroach; Plagued Cockroach; Disease Touch; Pester; Pester Effect|carrion swarm crypt fungal musk overwhelming scarab scarabs summon swarming thoughts undercity
Spell_Shadow_Charm|Head of Baron Rivendare; True Fulfillment; Evil Eye; Enslave|detection arcane corrupted hex invisibility ravenclaw stealth summon ashbringer assassin bag baron's bellowing berserk blessing buru capo corrupt corruption curse deception demon dragon explosion fixate fool's frenzied fury gaze healing
Spell_Shadow_ChillTouch|Shadow Specialization; Call of the Grave; Curse of the Bleakheart|drain draining worg arugal's bleak blow bolt caer collection combo dark darrow debilitate debt destroy disrupt dreamer elements exiled fate firebelch gift hacker horror iceblade incinerate lich lupine mana mending
Spell_Shadow_ConeOfSilence|Curse of Madness; Necrotic Breath; Wyvern's Breath|
Spell_Shadow_Contagion|Decay; Raise Undead Scarab; Amplify Curse|
Spell_Shadow_CorpseExplode|Gor'tesh's Lopped Off Head; Rancid Blood; Rancid Ooze; Rancid Ooze Effect|cloud radiation explosion plague suffering summon affliction bolt corpse corrupted corruption destructive disease embalming exploding fat finger five heart immolate invocation malathrom minions poison poisoning reach retching sanity shadowflame shock
Spell_Shadow_CreepingPlague|Somatic Intensifier; Dark Sludge; Creeping Mold; Diseased Slime|rot blast cadaver corruption fissure ghoul maggot muculent satyr spit touch void withered worms
Spell_Shadow_Cripple|Banish; Crippling Curse; Shadow Power|collapse deep energy forcefield siphon slumber
Spell_Shadow_Curse|Lash of Pain; Ghostly Strike; Improved Lash of Pain|cleave cooldown corrupted dark reduced rider shadowrush weapon
Spell_Shadow_CurseOfAchimonde|Break Stuff; Break Big Stuff; Shadow Staff|curse harvest malediction mark soul zeliek
Spell_Shadow_CurseOfMannoroth|Curse of Weakness; Voodoo Hex; Enfeeble|cripple curses improved tribes unholy vengeance
Spell_Shadow_CurseOfSargeras|Bane of Agony; Holy Sunder; Wracking Pains Proc|curse agonizing aura banes blackfathom bonereaver's edge improved weakness
Spell_Shadow_CurseOfTounges|Vile Familiar Head; Head of the Broodlord Lashlayer; Curse of Tongues; Spirit Shock; Ancient Dread|plague blade corrupted cursed effect mind ossirian strength
Spell_Shadow_DarkRitual|Power of the Scourge; Dark Ritual; Mana Feed; Nullify Mana|arctic drowning grasp reach
Spell_Shadow_DarkSummoning|Summon Eliza's Guard; Sloth Passive; Undead Slayer|party fever vanquisher bloodpetal bomb burst effect flash mini pests spore time track undying
Spell_Shadow_DeadofNight|Resilience of the Scourge; Touch of Weakness; The Black Sleep; Stygian Grasp|dead grip quick
Spell_Shadow_DeathAndDecay|Death & Decay; Egg Explosion; Slime Stream|red
Spell_Shadow_DeathCoil|Call of the Void; Death Coil; Sul'thraze|bolt burn corrupted damage death's door increase radiation rage revolting strike
Spell_Shadow_DeathPact|Might of the Scourge; Consuming Rage; Enraging Aura; Arcane Blast|death frenzy allistarj's bane demonic empower encouragement pact pet resolve wish
Spell_Shadow_DeathScream|Mask of Death; Howl of Terror; Piercing Howl; Murder|aura bats beckoned beckoning bloodseeker dread energizing frenzied groan gruesome horrifying panic paralyzing presence resurrection rfo shriek sickness summon wail winds
Spell_Shadow_DeathsEmbrace|Bloodletting; Mind Blast; Doom|hungers quel'shalla shriek
Spell_Shadow_DemonBreath|Essence of Hakkar; Water Breathing; Underwater Breathing; Unending Breath|air beam bubble bubbles electrocuted force master pressure submersion swimmer tidal
Spell_Shadow_DemonForm|Metamorphosis; Demonskin|
Spell_Shadow_DemonicCircleSummon|Dark Ritual|
Spell_Shadow_DemonicCircleTeleport|Blood Spattered Tempest|
Spell_Shadow_DemonicEmpathy|Demoralize; Cursed Discovery; Echoes of Madness|demonic corrupt damned depraved destruction dread fear harvest insanity rotting shade spit vision
Spell_Shadow_DemonicFortitude|Mark of Xavius; Shadow Word: Death; Early Demise|
Spell_Shadow_DemonicPact|Demonic Pact|
Spell_Shadow_DemonicTactics|Fel Vitality; Demonic Tactics; Demon-Tainted Blood|
Spell_Shadow_DestructiveSoul|Infusion of Souls; Hand of Doom|
Spell_Shadow_DetectInvisibility|Ectoplasmic Resonator; Powerful Seaforium Charge; Eye of C'Thun; Death's Essence; Detect Invisibility; Spitelash; Furor|all arrival blood corrupted deathstone greater healing immol'thar lesser ryson's scent seeing sleepwalk transporter
Spell_Shadow_DetectLesserInvisibility|Presence of Sight; Mana Shield; Detect Lesser Invisibility; Unholy Shield|absorb alert arcane dimensional high increase shadowblink shielding siphon
Spell_Shadow_DevouringPlague|Devouring Plague|
Spell_Shadow_Dispersion|Rotmending|
Spell_Shadow_EnslaveDemon|Subjugate Demon; Improved Subjugate Demon; Subjugated|channel desecration dominate will
Spell_Shadow_EvilEye|Eye of Kajal; Saltwater Murloc Eye; Eye of Kilrogg; Charging; Eye of Ysera|blinkmissile sorrowful summon wilting
Spell_Shadow_FelArmour|Fel Armor; Fel Corruption|
Spell_Shadow_FelMending|Demonic Energies; Crimson Wrest; Enfeeble|
Spell_Shadow_FingerOfDeath|Blessing of Thule; Fatigued; Ward of Laze Passive|effect touch zanzil zum'rah concentration curse death debilitating enfeeble fel finger frailty grave hex immunity necromancy weakness
Spell_Shadow_FocusedPower|Spectral Rend; Malevolence|
Spell_Shadow_Fumble|Fumble III; Shadow Word: Fumble; Darken Vision|corruption enlightenment initiative setup soul
Spell_Shadow_GatherShadows|The Nightmare's Corruption; Torment; Prismatic Form: Fire; Prismatic Form: Earth|curse veil anguish arugal's blackout bleakwood brand darkness deadwood death defile ebonroc gehennas' hakkar lash link mortal netherwalker pain sevine's shared skullforge smokey soul summon taunt tether thunder trap water
Spell_Shadow_GrimWard|Araj's Scarab; Disarm Trap; Wild Rage; Noggenfogger Elixir|armor curse exhaustion ancestral brittle fragile improved knowledge mercurial shield
Spell_Shadow_Haunting|Nightmare Engulfed Object; Drain Soul; Periodic Shadow Storm; Soul Steal|capture spirit aura dark helcular's puppets bolt breaker channel consuming costume defiling drains draw fear felhound ghost improved infernal netherwalk offering passive rip shadows siphon summon thaumaturgy thistlenettle void whispers
Spell_Shadow_Haunting_grey|Soul Siphon|
Spell_Shadow_ImpPhaseShift|Hoodoo Hex; Phase Shift; Screams of the Past; Silence|banshee breaking eggs forming fury hatch illidan's image imp interrupted master mission out planar projection shriek summoner
Spell_Shadow_ImprovedVampiricEmbrace|Improved Vampiric Embrace; Demonic Knowledge|
Spell_Shadow_LastingAfflictions|Dream Eater|
Spell_Shadow_LifeDrain|Mountain Lion Blood; Dried Bat Blood; Demon's Blood; Onyxia Blood Talisman; Suicide; Health Funnel; Blood Howl|summon force self target create stun banish effect exile seconds wound bow cleansing explosion flesh kick open quest quiet soul tainted worms backhand backlash balefire bear bleeding bloodfang bloodlings bolt
Spell_Shadow_LifeDrain02|Drain Life; Soul Siphon; Soul Tap|mirage beam blood breath carve chain consumption debilitate demonfork demonic energy engulfing grave illusion lightning mind noxious rod rooted sacrifice shadows statue touch
Spell_Shadow_LifeDrain02_purple|Withering Link; Tapped; Drain Mana|
Spell_Shadow_ManaBurn|Periodic Mana Burn; Chain Burn; Arcane Concentration|clearcasting elemental end focus improved wit's
Spell_Shadow_Metamorphosis|Fire Imp; Greater Imp; Nether Imp|slaying demon elemental demonic transform 117 chicken dragon land mine sheep 141 1b3 74a archimonde arlokk attack battle bot breath champion chromatic compact dark deceit demons domesticated domination echo embrace
Spell_Shadow_MindBomb|Arcane Bomb; EZ-Thro Mana Bomb; Holy Hand Grenade of Alterac; Spotted; Violent Shield Effect; Syndicate Bomb|proximity throw explode
Spell_Shadow_MindRot|Mind Rot; Curse of Idiocy; Mind Bomb Effect|battleguard brain hacker lock resolve
Spell_Shadow_MindShear|Mind Sear|
SPELL_SHADOW_MINDSTEAL|Feeblemind; Feeblemind III; Blind|dazed ancient befuddle befuddlement challenger control despair dust glimpse invisibility lesser madness mind parasomnia seduction storm word
Spell_Shadow_MindTwisting|Twisted Faith; Infinite Midnight; Marked|umbral burden convert decay mark war
Spell_Shadow_NetherCloak|Cloak of Shadows; Infiltration|
Spell_Shadow_NightOfTheDead|Impending Doom; Inevitable Doom; You're a Zombie!|grave cessation npc recently siphon siphoned
Spell_Shadow_PainAndSuffering|Pain and Suffering; Only Pain; Crushing Darkness|bough dear holding life shadows
Spell_Shadow_PainfulAfflictions|Mark of Chaos|
Spell_Shadow_PainSpike|Shadow Seep; Aku'mai Phase Transition; Siphon Shadows|amethrax amethyst expulsion fang mind nether soul spike strike vigor void
Spell_Shadow_PlagueCloud|Rabid Maw; Poison State; Bite!|plague breath caustic cloud curse decay disease emanations encroaching illness infection leprosy necrotic nova retch revolting virulent
Spell_Shadow_Possession|Fear II; Spirit Steal; Wail of Nightlash|away frightening howl arcane aura aural banshee cause copy corrupted dead fly frightsome ground insanity lore mastery mind premeditation run self shock terror tortured tremble tremor wailing warlock
Spell_Shadow_PsychicScream|Psychic Scream; Improved Psychic Scream; Air Bubbles|fel aquatic aura burning candy demonic despair duration end energy fear fire frightening hallow's increase miasma piercing sacrifice shriek stamina touch wail wings
Spell_Shadow_RagingScream|Shadow Mantle of the Dawn; Demon Skin; Demon Armor; Shadow Protection|aegis demonic resistance
Spell_Shadow_RainOfFire|Rain of Fire; Corrupted Molten Fury Totem; Creeping Nightmare|volley
Spell_Shadow_RaiseDead|Skeletal Miner Berserk; Sarilus's Elementals Passive; Will of the Forsaken|summon bone skeleton death atal'ai dead ravager servant undead attempt aura broken cadaver copy dying elixir fake feign frail frost lackey left mage mages minion minions noggenfogger permanent raise risen
Spell_Shadow_Requiem|Osseous Agitator; Life Harvest; Touch of Ravenclaw; Tainted Howl|proc poison sludge ages bloodpetal cadaver effect fever instant muculent passive siphon sloth spirit strength tap virulent weak withered withering worms
Spell_Shadow_RitualOfSacrifice|Sinister Strike; Feedback; Curse of Blood|atal'ai bonescythe cauldron ceremony chest corrupted efficient firewater gauche hallow's lash main strikes weapon
Spell_Shadow_Rune|Shadow Resistance|
Spell_Shadow_SacrificialShield|Sacrifice; Hate to Zero; Walking Bomb Passive Proc (100%)|bolt cadaver crypt drunken exploding half rage scarab suicide triple
Spell_Shadow_ScourgeBuild|Death's Embrace; Bone Shards; Shadowburn|
Spell_Shadow_SealOfKings|Glyphs of Calling; Dark Rune; Mote of Darkness; Charred Wolf Meat; Spiced Wolf Meat; Roasted Boar Meat|chain iron boots mithril plate helm leggings copper heavy breastplate bronze belt silvered thorium gauntlets gloves shoulders obsidian bandage bracers stone golden pauldrons stew summon essence gauntlet protector's rough shirt
Spell_Shadow_Seduction|Seduced|
Spell_Shadow_SeedOfDestruction|Felvine Seed; Dreamer's Lament; Umbral Expulsion|
Spell_Shadow_Shadesofdarkness|Lurch!; Dark Ritual; Dark Ritual Failed|darkness sacrifice channel dread fading gloom great hope living moon's overwhelming pyroclasm respite smothering suppressing touch
Spell_Shadow_ShadeTrueSight|Essence of Undeath; Shadow Nova II; Sunder Soul; Presence of Death|screeching 50k aod area aura bell bolt damage fear mastery permanent ritual terror volley
Spell_Shadow_ShadowandFlame|Spicy!; Shadow Spark; Burning|heat incite sweltering truth
Spell_Shadow_ShadowBolt|Shadow Bolt; Void Bolt; Fire Strike|improved wail aggro ash avenging banshee blinding bloodbark clear cleave crash cursed dark death effigy eye gargoyle glare gnomish guardian gutgore holy impalpable impassioned impatient impeccable imperfect imperiling impetuous impish
Spell_Shadow_ShadowEmbrace|Draining...|
Spell_Shadow_Shadowfiend|Mana Leech; Shadowfiend Scaling|
Spell_Shadow_Shadowform|Metamorphosis|
Spell_Shadow_Shadowfury|Shadow Crash; Void Blast|
Spell_Shadow_ShadowMend|Spirit Hunt; Shadow Mend|
Spell_Shadow_ShadowPact|Curse of Stalvan; Curse of Thule; Discombobulate|summoned corpse dark demonologist drain eater energy felguard felhunter frightalon hand imp master mind necropile succubus tainted timmy voidwalker
Spell_Shadow_ShadowPower|Melting Faces|
Spell_Shadow_ShadowWard|Evasion; Endurance; Shadow Affinity|affliction everlasting mark
Spell_Shadow_ShadowWordDominate|Master Ryson's All Seeing Eye; Mind Control; Dominate Mind; Cause Insanity|domination infected you're admiration adrenaline berserk blinding c'thun chaos circle creature dominion hakkar nightmare power rush servant soul unholy whisperings will
Spell_Shadow_ShadowWordPain|Resonating Skull; Shadow Word: Pain; Improved Shadow Word: Pain; Ruin|intense sermon shader
Spell_Shadow_SiphonMana|Drain Mana; Butcher Drain; Soul Bite|blue aura copy corruption dragon wrath arcane baron beam blasting data dire disjunction dream electrical empowerment flay gather grid grip hands holy iron maul meditation mend mind mystical nether open
Spell_Shadow_Skull|Meditation on Undeath; Chill of the Grave; Dreadful Visage|tormented
Spell_Shadow_SoothingKiss|Soothing Kiss; Enchanting Lullaby; Tag: Hearts|
Spell_Shadow_SoulGem|Death Capsule; Amberhall's Soulstone; Create Soulstone; Create Soulstone (Minor); Master Conjuror|ball capture disembodied nether purple resurrection secure spirit tag thrall torment twilight twisting
Spell_Shadow_SoulLeech|Peeled Secrets|
Spell_Shadow_SoulLeech_1|Dreamwalker; Nightmare Siphon; Anguish of the Dream|bounds harness out reap rune scrying shattered soul souls spirit
Spell_Shadow_SoulLeech_2|Improved Mind Flay; Mana Drain; Prayer of Frost|frigid squall
Spell_Shadow_SoulLeech_3|Menace; Loathing; Illimitable Dominion|death defiled grip soul strangulate wickedness
Spell_Shadow_SpectralSight|Crazed; Power Surge; Static Field|being emberglow vision watched
Spell_Shadow_SummonFelGuard|Summon Felguard; Fel Invigoration|
Spell_Shadow_SummonFelHunter|Raptor Head; Zergling Leash; Summon Felhunter; Teach Summon Felhunter; Spell Immunity|chaos demons felhound felhunted hunter improved minion track witherbark
Spell_Shadow_SummonImp|Zalazane's Head; Summon Imp; Terrifying Screech; Teach Summon Imp|blood chaos craze demonic doomguard familiar homunculi improved soulburst transformation
Spell_Shadow_SummonInfernal|Inferno; Demon Tracking; Detect Demon|infernal summon call draw immolation infernals minfernal presence servant spirit strike
Spell_Shadow_SummonSuccubus|Serena's Head; Simone's Head; Summon Succubus; Summon Felhunter; Teach Summon Succubus|darlissa deeds devotee dirty incubus
Spell_Shadow_SummonVoidWalker|Klinfran's Head; Solenor's Head; Artorius's Head; Summon Voidwalker; Voidwalker Guardian; Ilkrud's Guardians|empowerment void call amethyst brain death demonic doom dragon's felhunter frost hukku's improved infestors madness mar'li's matron's peasant shadowform spectres teach twilight voidwalkers walking weakened
Spell_Shadow_Teleport|Befouled Water Globe; Strange Water Globe; Memory of a Devout Champion; Memory of a Dark Purpose; Soul Rend; Shield of Reflection; Spirit of Old|echo summon ward healing passive dismounting arcane burst mana surge acolyte anastari arachnid arathi aspect atal'ai barthilas betrayal blast blow broken bruise cascade clouded copy crystal crystallize data dathrohan deathwalker's
Spell_Shadow_Twilight|Ritual of Summoning; Summon Syndicate Spectre; Death Bed|night trap black darkness eternal fade maypole meeting nightfall poison portal safe secrets spirit stone survivalist trance traps undeath
SPELL_SHADOW_TWISTEDFAITH|Homunculi; Mirage|
Spell_Shadow_UnholyFrenzy|The Eye of Shadow; Fervor; Enrage; Savage Rage|blast curse enraging form mind vengeance frenzy fury aku'mai's ancient anger avatar avenging berserk bite black blessing book cast centaur chicken command consume crazed delusions ding drunken fiend frenzied furious
Spell_Shadow_UnholyStrength|Curse of Recklessness; Absorb Blow; Bone Armor|aura infernal pact ally defiling demonic dreams essence nightmarish power resist restless silence stoneform unholy
Spell_Shadow_UnstableAffliction_1|Mark of Chaos|
Spell_Shadow_UnstableAffliction_2|Pandemic|
Spell_Shadow_UnstableAffliction_3|Mangle!; Unstable Affliction|
Spell_Shadow_UnsummonBuilding|Touch of Death; Mana Funnel; Argus Shadow Mage Transform|piercing screech zanzil bonds copy cure embrace freezing gargoyles helcular's rockwing shared summon suppression trelane's vampiric ward
Spell_Shadow_VampiricAura|Boar Charge; Consume Flesh; Gore|pierce shred ankle armor attacks aura improved lacerate open pester shredding vampiric wound
Spell_Shadow_ZDemonFormGreen|Head of Varrox Bleakhoof|
Spell_Shaman_AncestralAwakening|Echo of the Ancestors; Ancestral Awakening|
Spell_Shaman_AstralShift|Astral Form; Nature's Guardians|
Spell_Shaman_Dropall_01|Call of the Elements|
Spell_Shaman_Dropall_02|Call of the Ancestors|
Spell_Shaman_Dropall_03|Call of the Spirits|
Spell_Shaman_EarthlivingWeapon|Earthliving|
spell_Shaman_Earthquake|Avalanche Wave|
Spell_Shaman_FeralSpirit|Feral Spirit|
spell_Shaman_Firenova|Fiery Burst|
Spell_Shaman_Hex|Summon Wood Frog; Summon Tree Frog; Summon Lifelike Toad|jubling
spell_Shaman_ImprovedFirenova|Fire Nova; Flame Nova; Kindling Flame|
Spell_Shaman_ImprovedStormstrike|Improved Stormstrike|
Spell_Shaman_LavaBurst|Lava Burst; Volcanic Unrest; Fiery Talons|
Spell_Shaman_LavaFlow|Molten Blast; Molten Remains; Molten Basin|
Spell_Shaman_MaelstromWeapon|Maelstrom Weapon; Maelstrom Ready!; Emerald Rains|plains totem
Spell_Shaman_SpiritLink|Coherence|
spell_Shaman_spiritwalkersgrace|Fly Away!|
Spell_Shaman_StaticShock|Forked Lightning; Static Shock; Static Arc|electrocute frayed gathering gneuro hyperconductive logical overcharged storm wiring
Spell_Shaman_StormEarthFire|Storm, Earth, and Fire; Stormfury|
Spell_Shaman_StormTotem|Totem of the Maelstrom; Summon Water Totem|
Spell_Shaman_ThunderStorm|Coming of the Storm; Discombobulation Protocol; Lightning Cloud|conductive currents lava simulacrum stormcharged thunder totem unmaking
Spell_Shaman_TidalWaves|Tidal Waves; Healing Waves; Tidal Force|
Spell_Shaman_TotemRecall|Polished Driftwood Icon; Twisted Earth Totem; Totemic Recall|
spell_Shaman_Unleashweapon_Flame|Fiery Armaments|
spell_Shaman_Unleashweapon_Frost|Frosted Armaments|
Spell_Totem_WardOfDraining|Earth Totem; Fire Totem; Water Totem; Air Totem; Creature - Frog Form; Ward of the Eye; Felstrom Resurrection|dead deceit brain buff carnie charge corrupted dagger deadwood furbolg headmaster's healing hex invisible jammal'an laze loa manifest minion morganth passive ritual sayge's secrets spirit summon venomous wash zanzil zum'rah
Spell_unused|Totemic Recall; Lucid Dreaming; Aligned with Nature|
Spell_Warlock_Demonbolt|Mark of Doom|
Spell_Warlock_DemonicEmpowerment|Fiery Remains|
Spell_Warlock_DemonicPortal_Green|Nether Tear|
spell_warlock_demonsoul|Dark Inspiration|
Spell_Warlock_Demonwrath|Might of the Legion|
spell_Warlock_Soulburn|Writhing Agony; Shadow Vent|
Spell_Warlock_Soulburn_Haunt|Soul Siphon|
Spell_Warrior_DragonCharge|Reveal Form|
Spell_winston_bubble|Abyssal Shield|
spell_yorsahj_bloodboil_blue|Boiling Water|
spell_yorsahj_bloodboil_purple|Rotting Spit|
T_RobotIcon|Ride Meka; Trample|
TalentSpec_Druid_Balance|Lunar Guidance|
TalentSpec_Druid_Feral_Bear|Ursine Heirloom; Mark of Urs'endris; Enraged Idol; Dire Bear Mastery; Mark of Ala'ro|
TalentSpec_Druid_Feral_Cat|Cat Mastery|
TalentSpec_Druid_Restoration|Revitalization|
THUMBSUP|On Break|
ToolTip_CrystallizedFel|Fel-Slime Crystal|
Trade_Alchemy|Sulfuric Acid; Alchemy Sign; Apprentice Alchemist; Journeyman Alchemist; Expert Alchemist|artisan better chemistry living through
Trade_Alchemy_DPotion_A12|Minor Mageblood Elixir|
Trade_Alchemy_DPotion_A17|Minor Cleric's Elixir|
Trade_Alchemy_DPotion_A22|Elixir of Wicked Regeneration|
Trade_Alchemy_DPotion_A25|Elixir of the Phalanx|
Trade_Alchemy_DPotion_C24|Disorienting Smog Potion|
Trade_Alchemy_DPotion_C26|Caustic Smog Potion|
Trade_Alchemy_DPotion_D12|Potion of Predatory Senses; Minor Frenzy Potion|
Trade_Alchemy_DPotion_D13|Minor Mender's Potion; Feltouched Moonwell Water|
Trade_Alchemy_DPotion_D14|Minor Spellblasting Potion|
Trade_Alchemy_DPotion_E2|Revealing Draught|
Trade_Alchemy_PotionA4|Marsh Gas Vial; Riverglades Marsh Gas|
TRADE_ARCHAEOLOGY_ANCIENTORCSHAMANHEADDRESS|Sootfur's Pelt|
TRADE_ARCHAEOLOGY_BLACKENEDSTAFF|Swineherd's Staff; Swat Paletusk|
TRADE_ARCHAEOLOGY_CRACKEDCRYSTALVIAL|Gustberry Juice|
TRADE_ARCHAEOLOGY_DENTEDSHIELD|Warped Metal Scrap|
Trade_Archaeology_DruidPriestStatueSet|Toy Soldier|
TRADE_ARCHAEOLOGY_ENGRAVEDSCIMITARPOMMEL|Ancient Hilt; Place Ancient Hilt; Wield Eluvi'tor; Beckon Ancient Spirit|create item shen'dorei
TRADE_ARCHAEOLOGY_GEMMEDDRINKINGCUP|Unstudied Artifact|
TRADE_ARCHAEOLOGY_HIGHBORNE_ARTIFACTFRAGMENT|Highborne Treasure Fragment; Mathystral Amulet Fragment; Restore Mathystral Amulet|
Trade_Archaeology_HighborneSoulMirror|Mirage Mirror; Mirror's Mirage|
TRADE_ARCHAEOLOGY_MITHRILNECKLACE|Resaan's Heirloom; Museum Keeper's Chain; Retrieve Heirloom|
TRADE_ARCHAEOLOGY_ORC_BLOODTEXT|Last Scrawlings of Edward Heartweaver; Orcish Tradeskill Signpost; Dwarven Tradeskill Signpost|
TRADE_ARCHAEOLOGY_RUSTEDSTEAKKNIFE|Stained Ritual Dagger; Rusty Dagger|
TRADE_ARCHAEOLOGY_SILVERSCROLLCASE|Bundle of Scrolls|
TRADE_ARCHAEOLOGY_SOAPSTONESCARABNECKLACE|Clobrok's Block Rock|
TRADE_ARCHAEOLOGY_STONESHIELD|Rock Sentinel|
TRADE_ARCHAEOLOGY_TROLL_TABLET|Troll's Pendant; Voodoo-Infused Artifact|
TRADE_ARCHAEOLOGY_VRYKUL_RUNESTICK|Carved Centaur Totem; Steelbark Skin; Traveler's Mark; Traveler's Sign|
Trade_Archaeology_WispAmulet|Summon Shen'dorei Wisp|
Trade_BlackSmithing|Blacksmithing Sign; Apprentice Blacksmith; Journeyman Blacksmith; Expert Blacksmith|master artisan axesmith hammersmith skill swordsmith anvil armorsmith tailoring weaponsmith
Trade_BrewPoison|Tincture of Waking Death; Poisons; Warlord|
Trade_Engineering|Engineering Sign; Opening; Rune of Opening; Apprentice Engineer|item bonus deputize mission tier summon give ashenvale druid duskwood feralas hinterlands teleport fragment ritual paladin spawn head protection spirit shaman track create fire aura hit holy warrior elemental learn
Trade_Engraving|Starbreeze Village Relic; Enchanting; Apprentice Enchanting; Journeyman Enchanting|artisan expert rings
Trade_Fishing|Silver Hook; Hook of the Master Angler; Apprentice Fishing; Journeyman Fishing; Expert Fishing|skill 100 artisan helmet kodo kombobulator lure magic mask nightcrawlers ninja poles stone
Trade_Herbalism|Apprentice Herbalism; Journeyman Herbalism; Expert Herbalism|mining artisan plant thornling
Trade_LeatherWorking|Leatherworking Sign; Dragonscale Leatherworking; Elemental Leatherworking; Tribal Leatherworking|scarlet ammo pouch quiver tents upgrade
Trade_Mining|Demon Pick; Pristine Mattock; Apprentice Mining; Journeyman Mining; Expert Mining|artisan
Trade_Tailoring|Tailoring Sign; Apprentice Tailoring; Journeyman Tailoring; Expert Tailoring|scarlet augur's huntsman's infiltrator's soldier's artisan bag bandana belt boots bracers chain chestplate clasp cloth coif crimson crusader's cuffs dawnwoven gloves grips handguards helmet hood knapsack leggings legguards legplates mantle
ui-hud-actionbar-keyring|Scarlet Keyring|
UI_CampCollection|Resting|
UI_darkshore_warfront_alliance_faerie_dragon||
UI_darkshore_warfront_horde_abomination|Head of the Baron; Abominable Head|
UI_darkshore_warfront_horde_banshee|Unstable Possession|
UI_Profession_Engineering|Defender's Grip Stabilizer|
UI_Profession_Herbalism|Bundle of Herbs|
UI_skyriding|Sanctuary of the Shen'dorei|
UI_Transmog_ShowEquippedGear|Clear Current Transmogrifications|
UI_VenthyrAnimaBoss_HeartSword||
Warlock_Curse_Shadow|Curse of the Elements; Harvest Curse; Curse of the Satyr|
Warlock_GrimoireofService|Fel Tainted Journal|
Warlock_PVP_CallFelHunter|Fel Infusion|
Warrior_DisruptingShout|Intruders!|
Warrior_talent_icon_FuryInTheBlood|Grol's Rage|
Warrior_talent_icon_mastercleaver|Axe Pin|
WoW_Store||
WoW_Token01|WoW Token; Winds of Wisdom; Discoverer's Delight|
Wow_Token02|WoW Token|
XP_ICON|Burst of Experience; Favor of Nozdormu; Well Fed XP Boost|
XPBonus_Icon|Boosted Rest|
]==]
