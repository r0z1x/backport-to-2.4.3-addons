-- BisTooltipNG - TrinketProcs.lua
-- Trinket proc data from the server DB (spell_template.ProcChance,
-- spell_proc_event ppmRate / CustomChance / Cooldown). itemId -> proc.
-- ppm = procs per minute; chance = % per hit/cast; cd = internal cooldown (s).

BisTooltipNG_TrinketProcs = {
    [1490]={chance=2}, -- Guardian Talisman
    [11302]={chance=2}, -- Uther's Strength
    [11810]={chance=1}, -- Force of Will
    [11815]={ppm=1}, -- Hand of Justice
    [12805]={chance=1}, -- Orb of Fire
    [14557]={chance=1}, -- The Lion Horn of Stormwind
    [17774]={chance=2}, -- Mark of the Chosen
    [19287]={ppm=4}, -- Darkmoon Card: Heroism
    [19288]={chance=2}, -- Darkmoon Card: Blue Dragon
    [19289]={ppm=2}, -- Darkmoon Card: Maelstrom
    [20147]={ppm=2}, -- Unk Item #100 - Armor - Miscellaneous - Trinket (Heroism)
    [20148]={chance=5}, -- Unk Item #101 - Armor - Miscellaneous - Trinket (Demon Forged Breastplate)
    [22321]={ppm=3}, -- Heart of Wyrmthalak
    [27683]={chance=10, cd=45}, -- Quagmirran's Eye
    [27896]={chance=2}, -- Alembic of Infernal Power
    [27920]={ppm=5}, -- Mark of Conquest
    [27921]={ppm=5}, -- Mark of Conquest
    [27922]={chance=15, cd=15}, -- Mark of Defiance
    [27924]={chance=15, cd=15}, -- Mark of Defiance
    [27926]={chance=15, cd=25}, -- Mark of Vindication
    [27927]={chance=15, cd=25}, -- Mark of Vindication
    [28034]={chance=10, cd=45}, -- Hourglass of the Unraveller
    [28108]={chance=100, cd=10}, -- Power Infused Mushroom
    [28109]={chance=100, cd=10}, -- Essence Infused Mushroom
    [28190]={chance=10, cd=45}, -- Scarab of the Infinite Cycle
    [28370]={chance=10, cd=45}, -- Bangle of Endless Blessings
    [28418]={chance=20, cd=45}, -- Shiffar's Nexus-Horn
    [28579]={ppm=1.5}, -- Romulo's Poison Vial
    [28785]={chance=100, cd=3}, -- The Lightning Capacitor
    [28823]={chance=2}, -- Eye of Gruul
    [28830]={ppm=1.5, cd=20}, -- Dragonspine Trophy
    [30447]={chance=15, cd=45}, -- Tome of Fiery Redemption
    [30450]={chance=25, cd=30}, -- Warp-Spring Coil
    [30619]={chance=15, cd=12}, -- Fel Reaver's Piston
    [30626]={chance=20, cd=45}, -- Sextant of Unstable Currents
    [30627]={chance=10, cd=45}, -- Tsunami Talisman
    [30663]={chance=15, cd=45}, -- Fathom-Brooch of the Tidewalker
    [30664]={chance=3}, -- Living Root of the Wildheart
    [31858]={chance=10}, -- Darkmoon Card: Vengeance
    [32485]={chance=25}, -- Ashtongue Talisman of Valor
    [32487]={chance=15}, -- Ashtongue Talisman of Swiftness
    [32488]={chance=50}, -- Ashtongue Talisman of Insight
    [32493]={chance=20}, -- Ashtongue Talisman of Shadows
    [32496]={chance=10, cd=60}, -- Memento of Tyrande
    [32505]={ppm=3}, -- Madness of the Betrayer
    [32770]={chance=50, cd=10}, -- Skyguard Silver Cross
    [32771]={chance=50, cd=10}, -- Airman's Ribbon of Gallantry
    [34427]={chance=10, cd=45}, -- Blackened Naaru Sliver
    [34470]={chance=10, cd=15}, -- Timbal's Focusing Crystal
    [34472]={chance=10, cd=45}, -- Shard of Contempt
    [34473]={chance=100, cd=30}, -- Commendation of Kael'thas
}
