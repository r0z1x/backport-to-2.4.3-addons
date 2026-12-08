-- BisTooltipNG — RotationData.lua
-- Rotations TBC Classic

RotationData = {}

RotationData["Druid"] = {
  ["Balance"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Faerie Fire",id=9749},{t="text",v=" if assigned."}},
      {{t="text",v="Maintain "},{t="skill",v="Insect Swarm",id=27013},{t="text",v=" if assigned."}},
      {{t="text",v="Maintain "},{t="skill",v="Moonfire",id=26987},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Force of Nature",id=33831},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Starfire",id=26986},{t="text",v="."}},
    },
    aoe = {
      {t="header",v="2-3 targets:"},
      {{t="text",v="Maintain "},{t="skill",v="Moonfire",id=26987},{t="text",v=" on all targets."}},
      {{t="text",v="Proceed with single target rotation."}},
      {t="header",v="4+ targets:"},
      {{t="text",v="Cast "},{t="skill",v="Moonfire",id=26987},{t="text",v=" on as many targets as possible."}},
      {{t="text",v="Cast "},{t="skill",v="Hurricane",id=27012},{t="text",v="."}},
      {{t="text",v="Proceed with single target rotation."}},
    },
  },
  ["Feral DPS"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Faerie Fire (Feral)",id=16857},{t="text",v=" if assigned to it. Normally done by a Balance Druid."}},
      {{t="text",v="Maintain "},{t="skill",v="Mangle (Cat)",id=33987},{t="text",v=" if assigned to it."}},
      {{t="text",v="Use "},{t="skill",v="Shred",id=27002},{t="text",v=" with "},{t="skill",v="Omen of Clarity",id=16864},{t="text",v=" proc."}},
      {{t="text",v="Maintain "},{t="skill",v="Rip",id=27008},{t="text",v=" at 4+ Combo Points. Let it expire before you reapply it."}},
      {{t="text",v="Use "},{t="skill",v="Shred",id=27002},{t="text",v="."}},
      {{t="text",v="Power Shift if 21+ energy below the cost of your next ability."}},
    },
  },
  ["Feral Tank"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Faerie Fire (Feral)",id=16857},{t="text",v=" if assigned to it. Usually done by a Balance Druid."}},
      {{t="text",v="Maintain "},{t="skill",v="Demoralizing Roar",id=26998},{t="text",v=" if assigned to it. Usually done by an Arms Warrior."}},
      {{t="text",v="Use "},{t="skill",v="Enrage",id=5229},{t="text",v=" before pulling."}},
      {{t="text",v="Maintain 5 stacks of "},{t="skill",v="Lacerate",id=33745},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Mangle (Bear)",id=33987},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Swipe",id=779},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Maul",id=26996},{t="text",v=" if you have excess rage."}},
    },
    aoe = {
      {{t="text",v="Use "},{t="skill",v="Swipe",id=779},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Maul",id=26996},{t="text",v=" if you have excess rage."}},
    },
  },
  ["Restoration"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Tree of Life",id=33891},{t="text",v="."}},
      {{t="text",v="Maintain 3 stacks of "},{t="skill",v="Lifebloom",id=33763},{t="text",v=" on the tanks."}},
      {{t="text",v="Maintain "},{t="skill",v="Rejuvenation",id=26981},{t="text",v=" on the tanks."}},
      {{t="text",v="Maintain the "},{t="skill",v="Regrowth",id=26980},{t="text",v=" HoT on the tanks."}},
      {{t="text",v="Cast "},{t="skill",v="Nature's Swiftness",id=17116},{t="text",v=" with "},{t="skill",v="Healing Touch",id=26978},{t="text",v=" for an instant emergency heal. You will need to leave "},{t="skill",v="Tree of Life",id=33891},{t="text",v=" to do this."}},
      {{t="text",v="Cast "},{t="skill",v="Swiftmend",id=18562},{t="text",v=" for an instant emergency heal."}},
      {{t="text",v="Cast "},{t="skill",v="Rejuvenation",id=26981},{t="text",v=" to spot heal the raid."}},
      {{t="text",v="Cast "},{t="skill",v="Regrowth",id=26980},{t="text",v=" as your filler. Downrank if necessary for mana."}},
    },
  },
}

RotationData["Hunter"] = {
  ["Beast Mastery"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Aspect of the Hawk",id=25296},{t="text",v=". Switch to "},{t="skill",v="Aspect of the Viper",id=34074},{t="text",v=" when low on mana."}},
      {{t="text",v="Maintain "},{t="skill",v="Hunter's Mark",id=14325},{t="text",v=" if assigned to it. Normally done by a Survival Hunter."}},
      {{t="text",v="Maintain "},{t="skill",v="Scorpid Sting",id=3043},{t="text",v=" if assigned to it."}},
      {{t="text",v="Use "},{t="skill",v="Rapid Fire",id=3045},{t="text",v=", "},{t="skill",v="Bestial Wrath",id=19574},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Kill Command",id=34026},{t="text",v=" when it procs."}},
      {{t="text",v="Use "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=" or "},{t="skill",v="Steady Shot",id=34120},{t="text",v=" followed by an "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Don't clip your autos with casts."}},
      {{t="text",v="Use "},{t="skill",v="Raptor Strike",id=14266},{t="text",v=" or "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" immediately after a "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=", "},{t="skill",v="Steady Shot",id=34120},{t="text",v=", or "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Weave in and out of melee."}},
    },
  },
  ["Marksmanship"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Aspect of the Hawk",id=25296},{t="text",v=". Switch to "},{t="skill",v="Aspect of the Viper",id=34074},{t="text",v=" when low on mana."}},
      {{t="text",v="Maintain "},{t="skill",v="Hunter's Mark",id=14325},{t="text",v=" if assigned to it."}},
      {{t="text",v="Maintain "},{t="skill",v="Scorpid Sting",id=3043},{t="text",v=" if assigned to it."}},
      {{t="text",v="Use "},{t="skill",v="Rapid Fire",id=3045},{t="text",v=", "},{t="skill",v="Bestial Wrath",id=19574},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Kill Command",id=34026},{t="text",v=" when it procs."}},
      {{t="text",v="Use "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=" or "},{t="skill",v="Steady Shot",id=34120},{t="text",v=" followed by an "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Don't clip your autos with casts."}},
      {{t="text",v="Use "},{t="skill",v="Raptor Strike",id=14266},{t="text",v=" or "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" immediately after a "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=", "},{t="skill",v="Steady Shot",id=34120},{t="text",v=", or "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Weave in and out of melee."}},
    },
  },
  ["Survival"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Aspect of the Hawk",id=25296},{t="text",v=". Switch to "},{t="skill",v="Aspect of the Viper",id=34074},{t="text",v=" when low on mana."}},
      {{t="text",v="Maintain "},{t="skill",v="Hunter's Mark",id=14325},{t="text",v=" if assigned to it."}},
      {{t="text",v="Maintain "},{t="skill",v="Scorpid Sting",id=3043},{t="text",v=" if assigned to it."}},
      {{t="text",v="Use "},{t="skill",v="Rapid Fire",id=3045},{t="text",v=", "},{t="skill",v="Bestial Wrath",id=19574},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Kill Command",id=34026},{t="text",v=" when it procs."}},
      {{t="text",v="Use "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=" or "},{t="skill",v="Steady Shot",id=34120},{t="text",v=" followed by an "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Don't clip your autos with casts."}},
      {{t="text",v="Use "},{t="skill",v="Raptor Strike",id=14266},{t="text",v=" or "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" immediately after a "},{t="skill",v="Multi-Shot",id=27021},{t="text",v=", "},{t="skill",v="Steady Shot",id=34120},{t="text",v=", or "},{t="skill",v="Auto Shot",id=75},{t="text",v=". Weave in and out of melee."}},
    },
  },
}

RotationData["Mage"] = {
  ["Arcane"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Mage Armor",id=27125},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Icy Veins",id=12472},{t="text",v=", "},{t="skill",v="Arcane Power",id=12042},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Cast "},{t="skill",v="Cold Snap",id=11958},{t="text",v=" after "},{t="skill",v="Icy Veins",id=12472},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Presence of Mind",id=12043},{t="text",v=" with "},{t="skill",v="Arcane Blast",id=30451},{t="text",v=" right before "},{t="skill",v="Arcane Power",id=12042},{t="text",v=" ends."}},
      {{t="text",v="Cast "},{t="skill",v="Arcane Blast",id=30451},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Evocation",id=12051},{t="text",v=" when you run out of mana."}},
      {{t="text",v="Cast "},{t="skill",v="Frostbolt",id=27071},{t="text",v=" to conserve mana outside cooldown windows."}},
      {{t="text",v="Cast "},{t="skill",v="Fire Blast",id=27079},{t="text",v=" while moving."}},
    },
    aoe = {
      {{t="text",v="Cast "},{t="skill",v="Arcane Explosion",id=8437},{t="text",v="."}},
    },
  },
  ["Fire"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Molten Armor",id=30482},{t="text",v="."}},
      {{t="text",v="Maintain 5 stacks of "},{t="skill",v="Scorch",id=27074},{t="text",v=" if assigned to it."}},
      {{t="text",v="Cast "},{t="skill",v="Icy Veins",id=12472},{t="text",v=", "},{t="skill",v="Combustion",id=11129},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Cast "},{t="skill",v="Fireball",id=27070},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Fire Blast",id=27079},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Evocation",id=12051},{t="text",v=" when you run out of mana."}},
    },
    aoe = {
      {{t="text",v="Cast "},{t="skill",v="Flamestrike R7",id=27086},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Flamestrike R6",id=10216},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Dragon's Breath",id=31661},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Blast Wave",id=11113},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Blizzard",id=10},{t="text",v="."}},
    },
  },
  ["Frost"] = {
    steps = {
      {{t="text",v="Maintain 5 stacks of "},{t="skill",v="Winter's Chill",id=28595},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Summon Water Elemental",id=31687},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Icy Veins",id=12472},{t="text",v=" and any on-use effects."}},
      {{t="text",v="Cast "},{t="skill",v="Cold Snap",id=11958},{t="text",v=" after "},{t="skill",v="Icy Veins",id=12472},{t="text",v=" and "},{t="skill",v="Summon Water Elemental",id=31687},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Frostbolt",id=27071},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Ice Lance",id=30455},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Evocation",id=12051},{t="text",v=" when you run out of mana."}},
    },
    aoe = {
      {{t="text",v="Cast "},{t="skill",v="Blizzard",id=10},{t="text",v="."}},
    },
  },
}

RotationData["Paladin"] = {
  ["Holy"] = {
    steps = {
      {{t="text",v="Maintain your assigned Aura."}},
      {{t="text",v="Maintain "},{t="skill",v="Seal of Light",id=25890},{t="text",v=" or "},{t="skill",v="Seal of Wisdom",id=27166},{t="text",v=" "},{t="skill",v="Judgement",id=20271},{t="text",v=" debuff."}},
      {{t="text",v="Use "},{t="skill",v="Divine Illumination",id=31842},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Divine Favor",id=20216},{t="text",v=" with "},{t="skill",v="Holy Shock",id=33072},{t="text",v=" or "},{t="skill",v="Holy Light",id=27135},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Lay on Hands",id=27154},{t="text",v=" for an instant emergency heal but keep in mind it consumes all of your mana."}},
      {{t="text",v="Cast "},{t="skill",v="Holy Shock",id=33072},{t="text",v=" on the move or for an instant emergency heal."}},
      {{t="text",v="Cast "},{t="skill",v="Holy Light",id=27135},{t="text",v=" during high damage."}},
      {{t="text",v="Cast "},{t="skill",v="Flash of Light",id=27137},{t="text",v=" as your filler. Downrank if necessary for mana."}},
    },
  },
  ["Protection"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Righteous Fury",id=25780},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Sanctity Aura",id=20218},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Seal of Wisdom",id=27166},{t="text",v=" "},{t="skill",v="Judgement",id=20271},{t="text",v=" debuff if assigned."}},
      {{t="text",v="Use "},{t="skill",v="Avenging Wrath",id=31884},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Holy Shield",id=27179},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Consecration",id=27173},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Judgement",id=20271},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Hammer of Wrath",id=27180},{t="text",v=" on targets below 20% health."}},
      {{t="text",v="Use "},{t="skill",v="Exorcism",id=27138},{t="text",v=" if the target is Undead or Demon."}},
      {{t="text",v="Use "},{t="skill",v="Avenger's Shield",id=32700},{t="text",v=" if talented."}},
      {{t="text",v="Maintain "},{t="skill",v="Seal of Righteousness",id=21084},{t="text",v="."}},
    },
  },
  ["Retribution"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Sanctity Aura",id=20218},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Avenging Wrath",id=31884},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Seal of the Crusader",id=21082},{t="text",v=" "},{t="skill",v="Judgement",id=20271},{t="text",v=" debuff. This will be refreshed with auto attacks."}},
      {{t="text",v="If "},{t="skill",v="Seal of Command R1",id=20375},{t="text",v=" is active, use "},{t="skill",v="Seal of Blood",id=31893},{t="text",v=" right before an "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" to Seal Twist."}},
      {{t="text",v="Use "},{t="skill",v="Crusader Strike",id=35395},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Judgement",id=20271},{t="text",v=", followed by "},{t="skill",v="Seal of Command R1",id=20375},{t="text",v=" if you will have enough time to Seal Twist."}},
      {{t="text",v="Use "},{t="skill",v="Exorcism",id=27138},{t="text",v=" if the target is Undead or Demon."}},
      {{t="text",v="Use "},{t="skill",v="Hammer of Wrath",id=27180},{t="text",v=" on targets that are below 20% health when not in melee range."}},
    },
    aoe = {
      {{t="text",v="Use "},{t="skill",v="Consecration",id=27173},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Holy Wrath",id=27139},{t="text",v=" if targets are Undead or Demons."}},
      {{t="text",v="Perform single target rotation."}},
    },
  },
}

RotationData["Priest"] = {
  ["Holy"] = {
    steps = {
      {{t="text",v="Cast "},{t="skill",v="Shadowfiend",id=34433},{t="text",v=" to regenerate mana."}},
      {{t="text",v="Use "},{t="skill",v="Inner Focus",id=14751},{t="text",v=" with "},{t="skill",v="Greater Heal",id=25213},{t="text",v=" or "},{t="skill",v="Circle of Healing",id=34861},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Renew",id=25221},{t="text",v=" on the tanks."}},
      {{t="text",v="Cast "},{t="skill",v="Circle of Healing",id=34861},{t="text",v=" during high AoE damage."}},
      {{t="text",v="Cast "},{t="skill",v="Greater Heal",id=25213},{t="text",v=" during high damage."}},
      {{t="text",v="Cast "},{t="skill",v="Binding Heal",id=32546},{t="text",v=" if you need be healed as well."}},
      {{t="text",v="Cast "},{t="skill",v="Power Word: Shield",id=25218},{t="text",v=" and "},{t="skill",v="Prayer of Mending",id=33076},{t="text",v=" on the move."}},
      {{t="text",v="Cast "},{t="skill",v="Flash Heal",id=25233},{t="text",v=" as your filler. Downrank if necessary for mana."}},
    },
  },
  ["Shadow"] = {
    steps = {
      {{t="text",v="Cast "},{t="skill",v="Shadowfiend",id=34433},{t="text",v=" to regenerate Mana."}},
      {{t="text",v="Maintain "},{t="skill",v="Vampiric Touch",id=34914},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Maintain "},{t="skill",v="Shadow Word: Pain",id=25368},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Cast "},{t="skill",v="Inner Focus",id=14751},{t="text",v=" with "},{t="skill",v="Mind Blast",id=25375},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Mind Blast",id=25375},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Shadow Word: Death",id=32996},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Mind Flay",id=25387},{t="text",v="."}},
    },
    aoe = {
      {{t="text",v="Maintain "},{t="skill",v="Shadow Word: Pain",id=25368},{t="text",v=" and "},{t="skill",v="Vampiric Touch",id=34914},{t="text",v=" on as many targets as possible."}},
      {{t="text",v="Proceed with single target rotation."}},
    },
  },
}

RotationData["Rogue"] = {
  ["Assassination"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Slice and Dice",id=6774},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Expose Armor",id=26866},{t="text",v=" at 5 Combo Points if assigned."}},
      {{t="text",v="Use "},{t="skill",v="Rupture",id=26867},{t="text",v=" if it won't lead to downtime on the previous steps. Use "},{t="skill",v="Eviscerate",id=27611},{t="text",v=" instead if the target will die before "},{t="skill",v="Rupture",id=26867},{t="text",v=" expires."}},
      {{t="text",v="Use "},{t="skill",v="Cold Blood",id=14177},{t="text",v=" with "},{t="skill",v="Mutilate",id=27576},{t="text",v=" when available."}},
      {{t="text",v="Use "},{t="skill",v="Shiv",id=5938},{t="text",v=" if "},{t="skill",v="Deadly Poison",id=27187},{t="text",v=" is about to expire."}},
      {{t="text",v="Use "},{t="skill",v="Mutilate",id=27576},{t="text",v=" to generate combo points."}},
    },
  },
  ["Combat"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Slice and Dice",id=6774},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Expose Armor",id=26866},{t="text",v=" at 5 Combo Points if assigned."}},
      {{t="text",v="Use "},{t="skill",v="Rupture",id=26867},{t="text",v=" if it won't lead to downtime on the previous steps. Use "},{t="skill",v="Eviscerate",id=27611},{t="text",v=" instead if the target will die before "},{t="skill",v="Rupture",id=26867},{t="text",v=" expires."}},
      {{t="text",v="Use "},{t="skill",v="Blade Flurry",id=13877},{t="text",v=", "},{t="skill",v="Adrenaline Rush",id=13750},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Shiv",id=5938},{t="text",v=" if "},{t="skill",v="Deadly Poison",id=27187},{t="text",v=" is about to expire."}},
      {{t="text",v="Use "},{t="skill",v="Sinister Strike",id=26861},{t="text",v=" to generate combo points."}},
    },
    aoe = {
      {{t="text",v="Perform single target rotation, but use "},{t="skill",v="Eviscerate",id=27611},{t="text",v=" instead of "},{t="skill",v="Rupture",id=26867},{t="text",v=" when "},{t="skill",v="Blade Flurry",id=13877},{t="text",v=" is active."}},
    },
  },
  ["Subtlety"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Slice and Dice",id=6774},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Expose Armor",id=26866},{t="text",v=" at 5 Combo Points if assigned."}},
      {{t="text",v="Use "},{t="skill",v="Rupture",id=26867},{t="text",v=" if it won't lead to downtime on the previous steps. Use "},{t="skill",v="Eviscerate",id=27611},{t="text",v=" instead if the target will die before "},{t="skill",v="Rupture",id=26867},{t="text",v=" expires."}},
      {{t="text",v="Use "},{t="skill",v="Blade Flurry",id=13877},{t="text",v=", "},{t="skill",v="Adrenaline Rush",id=13750},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Shiv",id=5938},{t="text",v=" if "},{t="skill",v="Deadly Poison",id=27187},{t="text",v=" is about to expire."}},
      {{t="text",v="Use "},{t="skill",v="Hemorrhage",id=26864},{t="text",v=" to generate combo points."}},
    },
    aoe = {
      {{t="text",v="Perform single target rotation, but use "},{t="skill",v="Eviscerate",id=27611},{t="text",v=" instead of "},{t="skill",v="Rupture",id=26867},{t="text",v=" when "},{t="skill",v="Blade Flurry",id=13877},{t="text",v=" is active."}},
    },
  },
}

RotationData["Shaman"] = {
  ["Elemental"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Water Shield",id=33736},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Totem of Wrath",id=30706},{t="text",v=", "},{t="skill",v="Mana Spring Totem",id=25570},{t="text",v=", and "},{t="skill",v="Wrath of Air Totem",id=3738}},
      {{t="text",v="Use "},{t="skill",v="Elemental Mastery",id=16166},{t="text",v=" with "},{t="skill",v="Chain Lightning",id=25442},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Chain Lightning",id=25442},{t="text",v=" if mana allows (usually only during short fights)."}},
      {{t="text",v="Cast "},{t="skill",v="Lightning Bolt",id=25448},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Flame Shock",id=25457},{t="text",v=" while moving."}},
    },
    aoe = {
      {{t="text",v="Cast "},{t="skill",v="Chain Lightning",id=25442},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Fire Nova Totem",id=25547},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Magma Totem",id=25552},{t="text",v=" after "},{t="skill",v="Fire Nova Totem",id=25547},{t="text",v=" explodes."}},
      {{t="text",v="Cast "},{t="skill",v="Lightning Bolt",id=25448},{t="text",v="."}},
    },
  },
  ["Enhancement"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Windfury Weapon",id=25505},{t="text",v=" on both weapons."}},
      {{t="text",v="Maintain "},{t="skill",v="Water Shield",id=33736},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Strength of Earth Totem",id=25528},{t="text",v=" and "},{t="skill",v="Mana Spring Totem",id=25570},{t="text",v="."}},
      {{t="text",v="Every 10 seconds, cast "},{t="skill",v="Windfury Totem",id=25587},{t="text",v=" followed by "},{t="skill",v="Grace of Air Totem",id=25359},{t="text",v=" (Totem Twisting)."}},
      {{t="text",v="Cast "},{t="skill",v="Fire Elemental Totem",id=2894},{t="text",v=" before "},{t="skill",v="Bloodlust",id=2825},{t="text",v=" is used."}},
      {{t="text",v="Cast "},{t="skill",v="Shamanistic Rage",id=30823},{t="text",v=" when low on Mana."}},
      {{t="text",v="Sync your weapon attacks."}},
      {{t="text",v="Cast "},{t="skill",v="Stormstrike",id=17364},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Flame Shock",id=25457},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Cast "},{t="skill",v="Earth Shock",id=25454},{t="text",v=". Can usually get 2 casts off in between "},{t="skill",v="Flame Shock",id=25457},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Fire Nova Totem",id=25547}},
      {{t="text",v="Maintain "},{t="skill",v="Searing Totem",id=25533},{t="text",v="."}},
    },
    aoe = {
      {{t="text",v="Use "},{t="skill",v="Fire Nova Totem",id=25547},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Magma Totem",id=25552},{t="text",v="."}},
      {{t="text",v="Perform single target rotation."}},
    },
  },
  ["Restoration"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Water Shield",id=33736},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Earth Shield",id=32593},{t="text",v=" on a tank."}},
      {{t="text",v="Maintain totems that will benefit your group the most."}},
      {{t="text",v="Use "},{t="skill",v="Mana Tide Totem",id=16190},{t="text",v=" when everyone in your group will benefit the most from it."}},
      {{t="text",v="Use "},{t="skill",v="Nature's Swiftness",id=17116},{t="text",v=" with "},{t="skill",v="Healing Wave",id=25357},{t="text",v=" for an instant emergency heal."}},
      {{t="text",v="Cast "},{t="skill",v="Lesser Healing Wave",id=25420},{t="text",v=" if you need to heal someone faster than a "},{t="skill",v="Chain Heal",id=25423},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Chain Heal",id=25423},{t="text",v=" as your filler. Downrank if necessary for mana."}},
    },
  },
}

RotationData["Warlock"] = {
  ["Affliction"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Fel Armor",id=28176},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Summon Imp",id=688},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Amplify Curse",id=18288},{t="text",v=" with "},{t="skill",v="Curse of Doom",id=30910},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Curse of Doom",id=30910},{t="text",v=". Let it expire before you reapply it. If the boss will die in less than 60 seconds, cast "},{t="skill",v="Curse of Agony",id=27218},{t="text",v=" instead. You may be assigned to "},{t="skill",v="Curse of the Elements",id=27228},{t="text",v=" or "},{t="skill",v="Curse of Recklessness",id=27226},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Corruption",id=27216},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Maintain "},{t="skill",v="Siphon Life",id=27264},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Maintain "},{t="skill",v="Immolate",id=27215},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Cast "},{t="skill",v="Shadow Bolt",id=27209},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Shadowburn",id=27263},{t="text",v=" and "},{t="skill",v="Death Coil",id=27223},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Life Tap",id=27222},{t="text",v=" when you need mana, ideally while moving."}},
    },
    aoe = {
      {t="header",v="For large pulls:"},
      {{t="text",v="Cast "},{t="skill",v="Seed of Corruption",id=27285},{t="text",v=" on every target."}},
      {{t="text",v="Cast "},{t="skill",v="Hellfire",id=11683},{t="text",v="."}},
    },
  },
  ["Demonology"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Fel Armor",id=28176},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Summon Succubus",id=712},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Curse of Doom",id=30910},{t="text",v=". Let it expire before you reapply it. If the boss will die in less than 60 seconds, cast "},{t="skill",v="Curse of Agony",id=27218},{t="text",v=" instead. You may be assigned to "},{t="skill",v="Curse of the Elements",id=27228},{t="text",v=" or "},{t="skill",v="Curse of Recklessness",id=27226},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Corruption",id=27216},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Maintain "},{t="skill",v="Immolate",id=27215},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Cast "},{t="skill",v="Shadow Bolt",id=27209},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Shadowburn",id=27263},{t="text",v=" and "},{t="skill",v="Death Coil",id=27223},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Life Tap",id=27222},{t="text",v=" when you need mana, ideally while moving."}},
    },
    aoe = {
      {t="header",v="For large pulls:"},
      {{t="text",v="Cast "},{t="skill",v="Seed of Corruption",id=27285},{t="text",v=" on every target."}},
      {{t="text",v="Cast "},{t="skill",v="Hellfire",id=11683},{t="text",v="."}},
    },
  },
  ["Destruction"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Fel Armor",id=28176},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Demonic Sacrifice",id=18788},{t="text",v=" on "},{t="skill",v="Summon Succubus",id=712},{t="text",v=". If Fire, sacrifice "},{t="skill",v="Summon Imp",id=688},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Curse of Doom",id=30910},{t="text",v=". Let it expire before you reapply it. If the boss will die in less than 60 seconds, cast "},{t="skill",v="Curse of Agony",id=27218},{t="text",v=" instead. You may be assigned to "},{t="skill",v="Curse of the Elements",id=27228},{t="text",v=" or "},{t="skill",v="Curse of Recklessness",id=27226},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Immolate",id=27215},{t="text",v=". Let it expire before you reapply it."}},
      {{t="text",v="Cast "},{t="skill",v="Shadow Bolt",id=27209},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Shadowburn",id=27263},{t="text",v=" and "},{t="skill",v="Death Coil",id=27223},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Life Tap",id=27222},{t="text",v=" when you need mana, ideally while moving."}},
    },
    aoe = {
      {t="header",v="For large pulls:"},
      {{t="text",v="Cast "},{t="skill",v="Seed of Corruption",id=27285},{t="text",v=" on every target."}},
      {{t="text",v="Cast "},{t="skill",v="Hellfire",id=11683},{t="text",v="."}},
    },
  },
  ["Destruction Fire"] = {
    steps = {
      {{t="text",v="Use "},{t="skill",v="Fel Armor",id=28176},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Demonic Sacrifice",id=18788},{t="text",v=" on "},{t="skill",v="Summon Succubus",id=712},{t="text",v=". If Fire, sacrifice "},{t="skill",v="Summon Imp",id=688},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Curse of Doom",id=30910},{t="text",v=". Let it expire before you reapply it. If the boss will die in less than 60 seconds, cast "},{t="skill",v="Curse of Agony",id=27218},{t="text",v=" instead. You may be assigned to "},{t="skill",v="Curse of the Elements",id=27228},{t="text",v=" or "},{t="skill",v="Curse of Recklessness",id=27226},{t="text",v=" instead."}},
      {{t="text",v="Maintain "},{t="skill",v="Immolate",id=27215},{t="text",v=". Let it expire before you reapply it."}},
      {{t="skill",v="Incinerate",id=29722},{t="text",v="."}},
      {{t="text",v="Cast "},{t="skill",v="Shadowburn",id=27263},{t="text",v=" and "},{t="skill",v="Death Coil",id=27223},{t="text",v=" while moving."}},
      {{t="text",v="Cast "},{t="skill",v="Life Tap",id=27222},{t="text",v=" when you need mana, ideally while moving."}},
    },
    aoe = {
      {t="header",v="For large pulls:"},
      {{t="text",v="Cast "},{t="skill",v="Seed of Corruption",id=27285},{t="text",v=" on every target."}},
      {{t="text",v="Cast "},{t="skill",v="Hellfire",id=11683},{t="text",v="."}},
    },
  },
}

RotationData["Warrior"] = {
  ["Arms"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Battle Shout",id=25289},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Bloodrage",id=2687},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Death Wish",id=12292},{t="text",v=", "},{t="skill",v="Recklessness",id=1719},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" followed by "},{t="skill",v="Slam",id=25242},{t="text",v=" and "},{t="skill",v="Mortal Strike",id=30330}},
      {{t="text",v="Use "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" followed by "},{t="skill",v="Slam",id=25242},{t="text",v=" and "},{t="skill",v="Whirlwind",id=1680}},
      {{t="text",v="Use "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" followed by "},{t="skill",v="Slam",id=25242},{t="text",v=" and "},{t="skill",v="Mortal Strike",id=30330}},
      {{t="text",v="Use "},{t="skill",v="Auto Attack",id=6603},{t="text",v=" followed by "},{t="skill",v="Slam",id=25242},{t="text",v=" and either "},{t="skill",v="Execute",id=20662},{t="text",v=", "},{t="skill",v="Battle Shout",id=25289},{t="text",v=", or "},{t="skill",v="Demoralizing Shout",id=25203}},
      {{t="text",v="Repeat Steps 5 - 8."}},
      {{t="text",v="Use "},{t="skill",v="Heroic Strike",id=29707},{t="text",v=" with excess rage if it won't delay a previous step."}},
    },
    aoe = {
      {{t="text",v="Use "},{t="skill",v="Sweeping Strikes",id=12328},{t="text",v="."}},
      {{t="text",v="Proceed with single target rotation, but replace "},{t="skill",v="Slam",id=25242},{t="text",v=" with "},{t="skill",v="Cleave",id=25231},{t="text",v=" when "},{t="skill",v="Sweeping Strikes",id=12328},{t="text",v=" ends and prioritize "},{t="skill",v="Whirlwind",id=1680},{t="text",v=" over "},{t="skill",v="Mortal Strike",id=30330},{t="text",v="."}},
    },
  },
  ["Fury"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Battle Shout",id=25289},{t="text",v="."}},
      {{t="text",v="Maintain "},{t="skill",v="Demoralizing Shout",id=25203},{t="text",v=" if assigned to it. Usually done by an Arms Warrior."}},
      {{t="text",v="Use "},{t="skill",v="Bloodrage",id=2687},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Death Wish",id=12292},{t="text",v=", "},{t="skill",v="Recklessness",id=1719},{t="text",v=", and any on-use effects."}},
      {{t="text",v="Use "},{t="skill",v="Execute",id=20662},{t="text",v=" on targets below 20% health."}},
      {{t="text",v="Use "},{t="skill",v="Bloodthirst",id=30335},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Whirlwind",id=1680},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Heroic Strike",id=29707},{t="text",v=" above 60 rage."}},
    },
    aoe = {
      {{t="text",v="Use "},{t="skill",v="Sweeping Strikes",id=12328},{t="text",v="."}},
      {{t="text",v="Proceed with single target rotation, but replace "},{t="skill",v="Heroic Strike",id=29707},{t="text",v=" with "},{t="skill",v="Cleave",id=25231},{t="text",v=" and prioritize "},{t="skill",v="Whirlwind",id=1680},{t="text",v=" over "},{t="skill",v="Bloodthirst",id=30335},{t="text",v="."}},
    },
  },
  ["Protection"] = {
    steps = {
      {{t="text",v="Maintain "},{t="skill",v="Improved Demoralizing Shout",id=25203},{t="text",v=" if assigned to it. Usually done by an Arms Warrior."}},
      {{t="text",v="Maintain "},{t="skill",v="Improved Thunder Clap",id=15588},{t="text",v=" if assigned to it."}},
      {{t="text",v="Use "},{t="skill",v="Bloodrage",id=2687},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Shield Block",id=2565},{t="text",v=" (Off GCD) against bosses who can crush or if you have excess rage."}},
      {{t="text",v="Use "},{t="skill",v="Shield Slam",id=30356},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Revenge",id=30357},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Devastate",id=20243},{t="text",v="."}},
      {{t="text",v="Use "},{t="skill",v="Heroic Strike",id=29707},{t="text",v=" (Off GCD) if you have excess rage."}},
    },
    aoe = {
      {{t="text",v="Cast "},{t="skill",v="Thunder Clap",id=25264},{t="text",v="."}},
      {{t="text",v="Proceed with single target rotation but replace "},{t="skill",v="Heroic Strike",id=29707},{t="text",v=" with "},{t="skill",v="Cleave",id=25231},{t="text",v="."}},
    },
  },
}
