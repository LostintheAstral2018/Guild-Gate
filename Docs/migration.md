# Saved data and rollback — Guild Gate 0.1.0-alpha.16

0.1.0-alpha.16 does not change the schema (it stays at 2) and does not move or rename any saved data. The addon was renamed to Guild Gate in the UI only: the folder is still `GuildWaystation`, the account store is still `GuildWaystationDB`, the character store is still `GuildWaystationCharDB`, and guild messages still use the `GWYS` prefix. An alpha.15 (or earlier) save loads as-is. `/gw` still works. Prior alpha zips were left untouched. 0.1.0-alpha.16 was not installed as part of this build.

## 0.1.0-alpha.15

0.1.0-alpha.15 does not change the schema (it stays at 2). A new account setting, `reminders` (default on), and a character table `reminded` (once-a-day reminder stamps) are filled in if they are missing; an older save is not rewritten otherwise. Activity signup roles are stored alongside names and are backward compatible with string-only lists from earlier alphas. Chronicle entries may now include a `source` of `game` and a fingerprint for guild news; older entries stay as they are. Activities, requests, chronicle entries and sync peers stay in the guild-scoped `shared` table from alpha.12. The personal `textScale` setting is unchanged. A leftover window-scale setting is still reset to 1. Private notes are unchanged. The window is a fixed 1100×640 (clamped to UIParent). Prior alpha zips were left untouched. 0.1.0-alpha.15 was not installed as part of this build.

## 0.1.0-alpha.13

0.1.0-alpha.13 does not change the schema (it stays at 2). The personal `textScale` setting already lived on the account SavedVariables; this release just makes the control apply it correctly (80%–130% in 5% steps, default 100%). A leftover window-scale setting is still reset to 1. Guild-scoped activities, requests, chronicle entries and sync peers stay in the `shared` table introduced in alpha.12; an older save simply starts with empty tables. Private notes are unchanged. The window is a fixed 1100×640 (clamped to UIParent). Prior alpha zips were left untouched. 0.1.0-alpha.13 was not installed as part of this build.

## Locations (while the game is closed)

Account-wide:

```
World of Warcraft\_forever_\WTF\Account\<your account>\SavedVariables\GuildWaystation.lua
```

Character-specific (private notes and last tab):

```
World of Warcraft\_forever_\WTF\Account\<your account>\<realm>\<character>\SavedVariables\GuildWaystation.lua
```

The exact folder names depend on your account and character. The `_forever_` folder is the one next to `Wow.exe`.

## Back up

1. Close the game completely.
2. Copy both `GuildWaystation.lua` files (account and character) to a safe place, for example a folder named `GuildWaystation-SV-backup-YYYY-MM-DD`.

## Schema

This is schema version 2. `Core/Migrations.lua` runs non-destructive steps when a store is older. Unknown fields are left alone.

Schema 2 has one data change: `replaceGuildKey` is promoted to **true**. 0.1.0-alpha.1 defaulted this option to off. The migration cannot tell an explicit off from that default. 0.1.0-alpha.1 was not installed, so there is no live store this would surprise.

From 0.1.0-alpha.17 the replacement is always on. The `replaceGuildKey` setting is ignored if it is still in a saved store, and there is no Settings control for it. Schema stays 2; a saved off value is not rewritten, it is simply not read.

Private notes, window position, scale, text size and the other personal settings are kept.

## Reset and rollback

- `/gg reset` (or `/gw reset`) restores personal settings (text size, sounds, reminders, window position). It does **not** erase private notes or any later shared records. It cannot turn the guild-window replacement off.
- To go back to a previous addon folder, close the game, replace `Interface\AddOns\GuildWaystation` with the older copy, and optionally restore the SavedVariables files you backed up.
- A personal reset never silently erases another guild's notes. Notes are stored under a guild key; a guild change simply stops showing the previous guild's notes.

## This slice

0.1.0-alpha.11 was not installed as part of this build. Scott has already installed earlier alphas (with 0.1.0-alpha.3 backed up). This package does not change that. Prior alpha zips in `dist/` were left untouched. To roll back after a future install of alpha.8, close the game and replace the AddOns folder with the backup you want.
