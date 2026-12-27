# Moonwell WoW.exe (2.4.3, build 8606)

A patched game executable for the 2.4.3 client. Everything that changes how the
game plays works **only on Moonwell servers**; on any other server the client
behaves like stock 2.4.3.

| File | Size | SHA-256 |
|---|---|---|
| `WoW.exe` | 8 271 360 bytes | `93f71db3d9d30b5ca9c2724a3656ce24ec452699a9eddde08e0a49df10cf3ca6` |

## Install

1. Close the game.
2. Rename your current `WoW.exe` (for example to `WoW_old.exe`) to keep it as a backup.
3. Put this `WoW.exe` into the game folder.

To go back, delete it and give the old file its name back.

## What it adds

### Works only on Moonwell servers

The client checks the `realmList` setting (`realmlist.wtf`) every time one of these
features is used. Moonwell means `moonwell.su` or any `*.moonwell.su` address, plus
`localhost` / `127.*` for local test servers; the port is ignored. On any other
realmlist the feature falls back to stock 2.4.3 behaviour at once.

| Feature | Stock 2.4.3 | This build |
|---|---|---|
| **`[@cursor]` in macros**: spells and items aimed at the ground land under the mouse, no second click | not supported | `/cast [@cursor] Blizzard`, `/use [@cursor] Adamantite Grenade` |
| **`[@player]` for ground spells**: spells and items aimed at the ground land at your character's feet, no targeting circle | the unit is ignored and the targeting circle appears | `/cast [@player] Blizzard`, `/use [@player] Adamantite Grenade`; spells with a unit target still land on you as before |
| **`@` shorthand for the target**: `[@focus]`, `[@mouseover]`, `[@party1]`… | only `[target=focus]` | both forms work |
| **Camera distance** | 50 yards at most | up to 200 yards: `/console cameraDistanceMax 50` and `/console cameraDistanceMaxFactor 4` |
| **Field of view on wide screens** | fixed 4:3 view, stretched to the screen | computed from the screen's aspect ratio, so 16:9 and 21:9 show more to the sides |
| **Nameplate range** | 20 yards | 41 yards |
| **Nameplate overlap** | plates are pushed apart and can end up over the wrong unit | every plate stays over its own unit |
| **Nameplate distance for addons** | none | the distance to the unit (squared, in yards) is put into the nameplate frame's `GetID()`; [ElvUI](../ElvUI) uses it to shrink distant plates |
| **Shadowform stays on when you mount** while you look like something else (the Noggenfogger Elixir skeleton, for example) | using a mount item cancels the form | the form stays; druid forms are still cancelled |
| **The quiver no longer hides a weapon on your back** when you draw a bow (Warglaives of Azzinoth, two-handed weapons) | the quiver takes the place of the main-hand weapon | the weapon stays and the quiver is not shown; with nothing from the main hand on the back the quiver shows as before |
| **Raid subgroups can be changed by addons in combat** | an addon's swap or move of raid members is blocked while you are in combat | the swap goes through; [RaidSwap](../RaidSwap) uses it to bring a shaman with Bloodlust or Heroism into a group during a fight. The raid leader or an assistant only, as before |

`[@cursor]` and `[@player]` notes: write `cursor` / `player` in lower case; items work
when named (`/use [@cursor] Adamantite Grenade`), not by bag/slot number (`/use 0 1`,
`/use 13`). For `[@cursor]` the mouse must point at the world, not at a UI frame.

### Always on

| Change | Why |
|---|---|
| **Custom items** take their icon, model, equip slot and sheath position from the server's item data when the client's own `Item.dbc` does not know them | items that do not exist in the original game (rewards, transmogrification, shop items) show up like normal ones |
| **Large Address Aware**: up to 4 GB of memory instead of 2 GB | fewer out-of-memory crashes in big raids with many addons |
| **MPQ signature check off** | patch archives in `Data` load instead of "files are corrupted" |
| **Client marker and machine ID**: at start the client keeps a Moonwell client marker and the Windows installation ID (`MachineGuid` from the registry) in its memory | read by the Moonwell server's anti-cheat |
| **No crash in the Russian combat log**: the Russian client crashed (ERROR #132, "instruction at 0x0042C6C1") on some combat log lines, for example after Shadow Word: Death with the combat log open; the step that puts words into the right grammatical case ran away and wrote past its buffer | the line is shown normally; text without case markup (all English text) comes out exactly as before |
| **No crash on exit**: the stock client often ends with "ERROR #132 ... ACCESS_VIOLATION at 0043DDCF" when you close it; the faulty cleanup step is skipped | the game closes without the error window; settings and addon data were already saved before that point, so nothing changes for them |
| **No random crash in the sound engine**: the stock client could, rarely, end with "ERROR #132 ... ACCESS_VIOLATION at 007FCF5E" in the middle of play; the built-in sound engine moved its sound groups between two lists from two threads at once with no lock | those list updates now take the lock the sound engine already has; sound itself works exactly as before |
| Authenticode signature removed | any change to the file breaks it anyway |

Nothing else in the executable is changed.
