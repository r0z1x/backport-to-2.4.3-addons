# PallyPower SmartAssign

A companion addon for **PallyPower** (WoW Classic Anniversary) that makes blessing
auto-assignment **spec- and role-aware** — so a feral druid gets Might while a
boomkin in the same raid gets Wisdom, and tanks never end up with Salvation.

It does not modify PallyPower. It takes over PallyPower's **Auto-Assign** button:

- **Left-click** → Smart-Assign (spec/role aware). Hold **Shift** for PallyPower's
  original battleground behaviour.
- **Right-click** → options menu (rules, per-class priorities, spec/tank overrides,
  reports).

Toggle smart mode off with `/ppsmart toggle` and the button reverts to vanilla
Auto-Assign.

## How it decides

Greater Blessings are **per class**, so the addon works in two passes:

1. **Per-class greater blessings.** It reads the *actual specs* of everyone in each
   class column, merges their blessing wishlists (Borda vote), and assigns each
   blessing to the best paladin. *Which* paladin casts *what* is still decided by
   PallyPower's own `CalcSkillRanks`, so Improved Might / Improved Wisdom / Blessing
   of Kings talents keep mattering. Paladins with those talents are also steered
   toward the matching job.

2. **Per-player exceptions** (normal blessings, which override the greater on one
   target):
   - Tanks (raid Main Tank / Main Assist, or manual override) get Salvation
     **replaced** — with Light if a Holy paladin is present, else Kings/Sanctuary.
   - Minority-spec hybrids get a Wisdom↔Might swap (the lone boomkin in a feral
     druid column, the lone enhance shaman, etc).

   Exceptions are capped per paladin (default 4) because normal blessings are
   short-duration and someone has to re-cast them.

## Spec detection

There is **no API to read another player's talents at range** in Classic. SmartAssign
layers several sources, strongest wins and a weaker one never overwrites a stronger:

| Source | Confidence | Range | Notes |
|--------|-----------|-------|-------|
| Manual override | highest | n/a | Right-click → set spec; pinned forever |
| Inspect | high | ~28 yd | Real talents; grabbed opportunistically when in range |
| Broadcast | medium | any | Other SmartAssign users announce their own talents |
| Heuristic | low | any | Druid form/power, Moonkin/Shadowform auras, combat-log casts |
| Talent proxy | lowest | any | Paladins only, inferred from PallyPower's synced talent data |

Results are remembered **per character GUID** in SavedVariables, so "Silkbear is
feral" survives reloads, relogs and future raid nights.

The button tooltip shows how many specs are known and by what source. Hover it before
assigning to see what the plan is based on.

## Commands

- `/ppsmart assign` — run Smart-Assign
- `/ppsmart report` — print everyone's detected spec + source
- `/ppsmart rescan` — sweep heuristics, reset inspect queue, re-request broadcasts
- `/ppsmart toggle` — smart mode on/off
- `/ppsmart menu` — open the options menu

## Notes / limitations

- Only the raid leader (or anyone in PallyPower free-assignment mode) can assign — same
  rule as PallyPower itself.
- If PallyPower's own **Main Tank** option is enabled it can fight SmartAssign's tank
  handling; the addon warns you. Prefer one or the other.
- Enhancement vs other shaman specs can't be told apart until they cast a
  spec-defining ability (e.g. Stormstrike) — until then the class default applies.
- Battleground/instance groups fall through to PallyPower's PvP templates unchanged.

## Status

Phase 1 (heuristics + rules + two-pass assigner + button takeover + spec memory) is
implemented and unit-tested against a simulated raid. Inspect and broadcast tiers are
wired in but benefit from in-game tuning.
