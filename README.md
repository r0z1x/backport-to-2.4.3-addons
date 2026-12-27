<p align="center">
  <a href="https://moonwell.su/ru"><img src="assets/banner.svg" alt="Backport to 2.4.3: modern World of Warcraft addons on the original Burning Crusade client" width="100%"></a>
</p>

<p align="center">
  <b>Popular Retail and Classic addons, ported back to the original 2008 Burning Crusade client.</b><br>
  <a href="https://moonwell.su/ru"><b>moonwell.su</b></a>
</p>

---

## Contents

- [Why](#why)
- [Addons](#addons)
- [Client](#client)

## Why

The addons that people actually want to use today (Details, AtlasLootClassic,
PallyPower, LoCA…) are written for Retail or TBC Classic. They will not load
on the original 2.4.3 client: the `C_*` namespaces don't exist, `GetSpellInfo`
can't take a spell ID, the combat log has a different field layout, and the
client reads only one `.toc` file per addon.

This repository collects backports that fix exactly that, so the addons run on
a stock `2.4.3` client with no patched executables. A patched `WoW.exe` for
Moonwell is optional, see [Client](#client).

## Addons

| Addon | Upstream | What changed for 2.4.3 | Status |
|---|---|---|---|
| [**MoonwellTools**](MoonwellTools) (Moonwell suite) | Moonwell | One addon with a shared launcher: MoonwellRaidAnnouncer (boss mods for TBC raids), Moonwell Threat Meter, AtlasLootClassic, PallyPower + PallyPowerSmart, WeaponSwingTimer (2.4.3 combat-log layout), Moonwell Raid Tools (raid notes, visual notes on boss and dungeon maps with ready layouts, reminders, raid check, raid cooldowns; works only on Moonwell servers, `/mw mrt`); bundles the same `!Compatibility` shim (`Compatibility/`), so it works with or without the standalone one | 🟢 Working |
| [**!Compatibility**](!Compatibility) | shared library | Shared shim layer, loads first: `wipe`, `print`, `tostringall`, retail-style `UnitAura`, `GetInstanceInfo`, `SetSize`/`GetSize`, class lists; `GetSpellInfo` by spell ID (numeric strings too, profession ranks in the rank slot), `GetSpellSubtext`, `IsSpellKnown`, `strlenutf8`, `C_Timer`, `C_ChatInfo`, group API (`IsInGroup`, `IsInRaid`, `GetNumGroupMembers`…), `Mixin`, `EasyMenu`, `Settings` stubs. Also draws aura timers on the stock party, pet and raid pullout frames (and the time left in their tooltips) from the server's `MWNPC` feed, so debuffs cast by others get a timer too; raid pullouts show all debuffs of a member, not only the ones you can dispel (`/auratimers all` brings the stock filter back); `/auratimers` switches the module | 🟢 Working |
| [**LoCA**](LoCA) (Loss of Control Alerter) | Retail | `C_LossOfControl` removed; debuffs read with `GetPlayerBuff(i, "HARMFUL")`; TBC Ace3 libs; gradient bars instead of missing `LoC-*` textures; voice alerts from GladiatorlosSA TBC; control effects, immunities and key buffs on the target, focus and party frames, with timers from the Moonwell server | 🟢 Working |
| [**BisTooltipNG**](BisTooltipNG) (TBC Best In Slot Tooltip) | TBC Classic | Standalone (own `Compat.lua`, no `!Compatibility` needed); Ace3 patched for Lua 5.1 `xpcall`; `LibExtraTip` replaced by an `OnTooltipSetItem` hook; retail file IDs → TBC icon paths from the client DBCs; 2.4.3 dropdown/scroll templates. Added: server tier ranks S–E, every BiS item shown with its gems and enchant applied, compact item tooltip (source only), bag/bank highlights, trinket procs per minute, consumable counts, extra consumables, English/Russian UI with Russian item tooltips on the English client, live window scale | 🟢 Working |
| [**ElvUI**](ElvUI) + [**ElvUI_Config**](ElvUI_Config) (UI replacement) | 2.4.3 port | Needs `!Compatibility` from this repo. Nameplates: arena auras (`ArenaPlates` filter, durations table, interrupt lockouts, priorities), enemy cooldowns (`/npcd`), cast bars on every plate from the server's `MWNPC` feed, scale by distance (needs a patched `WoW.exe`, otherwise plain size); `CombatLogPeriodicSpells` left on so damage meters see DoTs and HoTs | 🟢 Working |
| [**Details**](Details) + plugins (`Details_*`, damage meter) | WotLK 3.3.5 port | TBC combat-log layout (crushing, partial resists); spell ranks in rows and tooltips; Interrupts count presses vs landed with the reason for misses; buff uptime by owner; Consumables and Raid Preparation displays; "Not used this fight" cooldowns in the death log; Teron Gorefiend ghost damage ignored | 🟢 Working |
| [**RaidBuffStatus**](RaidBuffStatus) (raid buff and consumable checker) | 2.4.3 | Works only on Moonwell servers (`MoonwellGate.lua`): the addon stays disabled, with no minimap button, options panel or `/rbs`, until the server is known to be Moonwell | 🟢 Working |
| [**RaidSwap**](RaidSwap) (move and swap raid members between subgroups) | Moonwell | Pairs of raid members swapped with one button; a swapped pair goes back by itself once the shaman it brought in has cast Bloodlust/Heroism. Swap All brings a shaman in only while his Bloodlust/Heroism is ready, and a ready shaman is shown in green. Swaps in combat need the [Client](#client) `WoW.exe`. Works only on Moonwell servers (`MoonwellGate.lua`): no window, minimap button or `/rs` elsewhere | 🟢 Working |
| [**Gladdy**](Gladdy) (arena enemy frames) | 2.4.3 | Spec guessed from class buffs (marked `?` until confirmed), spec of an enemy from the buff they put on a teammate; "SETUP: ..." announced 2 s after the gates open, empty frames = stealth classes; announcements go to the party only when there is a teammate. On Moonwell the server sends PvP-trinket use and the buffs of enemies in sight | 🟢 Working |
| [**SoundAlerter**](SoundAlerter) (voice alerts for enemy spells) | WotLK 3.3.5 | 2.4.3 combat-log layout (`SPELL_CAST_START` has no destination columns), spells matched by name instead of rank id | 🟢 Working |
| [**ShadowsightTimer**](ShadowsightTimer) (arena Shadow Sight timer) | 2.4.3 | Timings of the Moonwell server: two eyes, first spawn 90 s after the gates (1v1: 30 s), respawn 150 s after pickup (1v1: 60 s), pickup read from aura 34709 in the combat log; Russian gate messages | 🟢 Working |

> 🟢 working on a live client · 🟡 done, waiting for an in-game test · ⚪ planned

> **Moonwell gate.** An addon marked so runs only when the realmlist points to `moonwell`, or when the server sends the `SMSG_MWT_VER` addon whisper that Moonwell servers send at login; a character confirmed once is remembered, so `/reload` keeps it working.

## Client

[**Client/WoW.exe**](Client) is a patched 2.4.3 executable. On Moonwell servers it adds `[@cursor]`, `[@unit]` and ground spells on `[@player]` in macros, a 200-yard camera, a field of view that fits wide screens, 41-yard nameplates that stay over their units, the nameplate distance for ElvUI and raid subgroup swaps by addons in combat; on any other server those features turn off and the client behaves as stock 2.4.3. [Full list of changes and install steps](Client/README.md).

<p align="center"><sub>World of Warcraft® and The Burning Crusade® are trademarks of Blizzard Entertainment, Inc. This project is not affiliated with Blizzard.</sub></p>
