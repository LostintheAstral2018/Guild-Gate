# Guild Gate — Forever capability matrix

Client inspected (read-only) on Thursday, November 12, 2026.

- Path: `C:\Program Files (x86)\World of Warcraft\_forever_\`
- Flavor (`.flavor.info`): `wowf`
- `Wow.exe` product version: **1.60.1.70888**
- TOC Interface number in every installed addon: **16001**
- FrameXML / Blizzard_* UI is **not** exported on disk. There is no `Interface\FrameXML` and no `Blizzard_GuildUI` folder. Only third-party AddOns are present (Questing Gate, Questie, QuestieDB, RareScanner, Social Diary, TomTom, Bagnon).
- Evidence from Questing Gate (in-game, earlier in November 2026) is treated as fact for those specific restrictions.
- Evidence from ASCII string searches in `Wow.exe` means a symbol is present in the binary. That is **not** a runtime proof that the Lua API exists, is complete, or behaves as on another client.
- Every API this addon uses goes through `Core/Compatibility.lua` and fails softly.
- Updated for 0.1.0-alpha.2 on Thursday, November 12, 2026, afternoon PT. New rows record native-function replacement, tabard, and management APIs. Nothing in this table has been called on the live Forever client by this addon unless the status is **supported** (those are Questing Gate findings).

Status vocabulary: **supported** (proven on Forever in-game, usually by Questing Gate), **unsupported** (proven to fail or to be forbidden), **uncertain** (symbol or documentation suggests it, not called on Forever by us yet), **workaround** (a safe path we take because of a restriction or an uncertainty).

## Client and security

| Item | Status | Notes |
|---|---|---|
| Interface 16001 | supported | Declared by every installed addon TOC, including Questing Gate which loads. |
| Flavor `wowf`, version 1.60.1.70888 | supported | Read from `.flavor.info` and `Wow.exe` file info. |
| Classic-era derivative, not Retail | supported | Custom numbering (1.60.x). Do not assume Retail Communities APIs just because `C_Club` strings exist. |
| `InCombatLockdown` | supported | Used by Questing Gate in-game. Symbol in `Wow.exe`. |
| `hooksecurefunc` | supported | Used by Questing Gate in-game. Symbol in `Wow.exe`. This is the replacement path. |
| `C_Timer.After` | uncertain / workaround | Symbol in `Wow.exe`; QG probes it. Compatibility falls back to an OnUpdate timer. |
| `C_EventUtils.IsEventValid` | uncertain / workaround | Symbol in `Wow.exe`; QG uses it when present. We consult it if it exists. |
| `issecretvalue` / `canaccessvalue` (Forever secret values) | **supported / workaround** | The live API on Forever 1.60.1 is `issecretvalue` (and `canaccessvalue`). The older name `issecret` is not present; a guard that only checks that name is a no-op. `Compat.IsSecret` / `Plain` / `SafeEqual` / `SafeLess` / `SafeLower` / `NamesEqual` use `issecretvalue`, then `canaccessvalue`, then a pcall, and skip secret values instead of comparing them. |
| `COMBAT_LOG_EVENT_UNFILTERED` RegisterEvent | **unsupported** | Forbidden on Forever even **out of combat**. Questing Gate 1.6.4 caught `ADDON_ACTION_FORBIDDEN func=Frame:RegisterEvent()`, `InCombatLockdown=false`. We never register any `COMBAT_LOG*` event, even inside pcall. |
| `FontString:SetText` without a font face | **unsupported** | Errors with `FontString:SetText(): Font not set`. Font helpers inherit a stock Blizzard face first, then apply LITA fonts only when `GetFont()` reports a face. |
| `SetText` given a table | **unsupported** | Errors with `bad argument #1 to 'SetText'`. `Theme.AsText` flattens to a string. |
| `SetHighlightTexture(nil)` | **unsupported** | Errors on Forever. We never pass nil; we set a real texture from our media. |
| `HideUIPanel` / `ShowUIPanel` | uncertain / workaround | Not found as ASCII in `Wow.exe` (expected: FrameXML is packed). Questing Gate used `HideUIPanel` in-game, out of combat only. We try it, fail soft, and never call it in combat. |
| Opening or closing our window, or hiding a native guild frame, in combat | workaround | **Queued.** `Compat.QueueUI` records show / hide / toggle / original. Nothing this addon owns opens, closes or hides during `InCombatLockdown`. The queue flushes on `PLAYER_REGEN_ENABLED`. Repeated J presses flip the queued intent. Inspect remains blocked in combat. |
| Assigning to `ToggleGuildFrame` (or other `Toggle*` globals) | **unsupported** (by policy) | Taints secure key bindings. Questing Gate learned this. We never assign to those globals. |
| `SetOverrideBinding` / `ClearOverrideBindings` | **unsupported** (by policy) | Same taint risk. Not used. The previous alpha.1 path that tried override bindings was removed. |

## Guild roster, identity, MOTD, permissions

| Item | Status | Notes |
|---|---|---|
| `IsInGuild`, `GetGuildInfo("player")` | uncertain / workaround | Both strings in `Wow.exe`. Probe at runtime. Empty / no-guild states are honest. |
| `GuildRoster` / `C_GuildInfo.GuildRoster` | uncertain / workaround | `GuildRoster` and `C_GuildInfo` strings in `Wow.exe`. We try the C_ method first, then the global. |
| `GetNumGuildMembers`, `GetGuildRosterInfo` | uncertain / workaround | Both in `Wow.exe`. We normalize the classic-style return list (name, rank, rankIndex, level, class, zone, public note, officer note, online, status, classFile, …, guid). |
| Realm-qualified and non-ASCII names | workaround | Split on the first `-`. Search is a plain substring; Lua 5.1 lowercasing is ASCII-only, raw UTF-8 still matches if the player types the same characters. |
| `GetGuildRosterMOTD` / `GuildSetMOTD` | uncertain / workaround | **Not** found as ASCII in `Wow.exe`. We also try `C_GuildInfo.GetMOTD`, `GetGuildMOTD`, `SetMOTD`, `SetGuildMOTD`, and several aliases. Write is refused unless `CanEditMOTD` is true. |
| `CanEditMOTD`, `CanGuildInvite`, `CanEditPublicNote`, `CanEditOfficerNote`, `CanViewOfficerNote`, `CanGuildPromote`, `CanGuildDemote`, `CanGuildRemove` | uncertain / workaround | All of these strings are in `Wow.exe`. We also try `C_GuildInfo` methods of the same names. We never trust an "I am officer" field, and we never gate on a rank label alone. |
| `CanEditGuildInfo` | uncertain / workaround | Tried as a global and as `C_GuildInfo.CanEditGuildInfo`. Guild-information writing is refused unless this is true. Unverified on Forever; if the flag is missing, the panel stays read-only. |
| `GuildRosterSetPublicNote` / `GuildRosterSetOfficerNote` | uncertain / workaround | **Not** found as ASCII in `Wow.exe`. Phase 1 now offers click-to-edit / an Edit button when the matching `Can*` flag is true (a member may also try to edit their own public note). The Compatibility call may no-op; failure is reported honestly. Private addon notes are separate, local, and character-scoped. |
| `GetGuildRosterLastOnline` | uncertain / workaround | In `Wow.exe`. Used for an honest "last online" line when present. |
| `GetGuildRosterShowOffline` / `SetGuildRosterShowOffline` | uncertain / workaround | In `Wow.exe`. We may set "show offline" to true so the roster is complete, and we record the previous value. This can affect the default guild UI's filter; documented as a known limitation. |
| `GuildControlGetNumRanks`, `GuildControlGetRankName` | uncertain / workaround | In `Wow.exe`. Used for rank names when the roster does not supply them. |
| Guild news (`QueryGuildEventLog`, `GetGuildEventInfo`, `GetNumGuildEvents`) | uncertain / workaround | Both Query and Get are in `Wow.exe`. Chronicle reads them when present (0.1.0-alpha.15), labels entries "from the game", and fails soft if the API is missing. Event-type mapping follows the classic 1–6 log (invite, join, promote, demote, remove, leave); unknown shapes are skipped rather than invented. Unverified on Forever. |
| `C_Club`, `C_ClubFinder`, Communities | uncertain | Strings in `Wow.exe`. Not used as the primary guild source in Phase 1. If a character is in a Community but not a guild, we show the no-guild state rather than invent a roster. `ToggleCommunitiesFrame` is hooked for replacement only. |
| `GUILD_ROSTER_UPDATE`, `PLAYER_GUILD_UPDATE`, `GUILD_MOTD` | uncertain / workaround | Event name strings in `Wow.exe`. We register them through the denylist helper and refresh on them. Unverified on Forever. |

## Guild tabard and emblem

| Item | Status | Notes |
|---|---|---|
| `SetLargeGuildTabardTextures` / `SetSmallGuildTabardTextures` | uncertain / workaround | Preferred apply path, the one Blizzard's guild frame uses. Tried first, with our own emblem / background / border textures. Unverified on Forever. |
| `C_GuildInfo.GetGuildTabardInfo` | uncertain / workaround | Tried when present. Flexible parser accepts a table. |
| `GetGuildLogoInfo` | uncertain / workaround | In `Wow.exe`. Parser accepts a 12-value color + file return. |
| `GetGuildTabardFileNames` / `GetGuildTabardFiles` | uncertain / workaround | Tried for 6-filename (upper/lower) and 3-file returns. |
| Tabard colors and layers | workaround | Background, border and emblem are layered with their colors behind a metallic gold rim (`Theme.CreateGuildEmblem`). |
| Fallback when tabard data is missing | workaround | The LITA 9-loop rosette (`Media/rosette.tga`), a byte-identical copy of Questing Gate's title crest. Questing Gate was only read. Not a neutral empty banner; Scott asked for this symbol. |
| Live behavior of any tabard API on Forever | **Not verified on Forever** | The probe records which symbols exist. Apply success and rosette fallback are harness-tested against a mock. |

## Native guild management (Phase 1, so replacement does not lose access)

| Item | Status | Notes |
|---|---|---|
| `GuildInvite` / `C_GuildInfo.InviteByName` | uncertain / workaround | Permission-gated (`CanGuildInvite`). Home shows a name box and "Invite to guild" when permitted. Honest failure. Not a group invite. |
| `GuildPromote` / `GuildDemote` / `C_GuildInfo.Promote` / `Demote` | uncertain / workaround | Permission-gated on the actual `CanGuildPromote` / `CanGuildDemote` flags, never on a rank label. Members detail. |
| `GuildUninvite` / `C_GuildInfo.RemoveFromGuild` | uncertain / workaround | Permission-gated (`CanGuildRemove`). A LITA confirm (Yes/No, ESC cancels) runs before the call. |
| `LeaveGuild` / `C_GuildInfo.LeaveGuild` | uncertain / workaround | Settings, with a confirm naming the guild. Hidden when not in a guild. |
| `GetGuildInfoText` / `SetGuildInfoText` | uncertain / workaround | Distinct from the MOTD. Home panel. Write is refused without `CanEditGuildInfo`. If the API is confirmed missing, the panel shows an honest empty state. **Not** found as a previously confirmed Wow.exe string in the alpha.1 pass; treat as unverified. |
| `ToggleGuildBank` / `C_GuildBank` / `GuildBankFrame` | uncertain / workaround | Phase 1 does **not** reimplement the bank. Home has "Open guild bank", which tries the native toggle and reports combat or unavailability honestly. `C_GuildBank` and `GuildBankFrame` strings are in `Wow.exe`; `ToggleGuildBank` may be FrameXML. |
| `ToggleCalendar` / `C_Calendar` / `CalendarFrame` | uncertain / workaround | Phase 1 does **not** reimplement the calendar. Home has "Open guild calendar", same honest-failure pattern. `C_Calendar` is in `Wow.exe`. `CalendarFrame` / `ToggleCalendar` were not (likely FrameXML). |
| Officer tab (addon officer tools) | not in this slice | Labeled "coming soon." Native rank and roster management is on the Members detail panel so Phase 1 replacement does not take those functions away. |
| Activities, Requests, Chronicle, two-client sync | not in this slice | Phase 2+. Visible as "coming soon," no fake data. |

## Addon messaging

| Item | Status | Notes |
|---|---|---|
| `C_ChatInfo` | uncertain / workaround | Table string in `Wow.exe`. We try `C_ChatInfo.RegisterAddonMessagePrefix` and `C_ChatInfo.SendAddonMessage` first, then the legacy globals. |
| `RegisterAddonMessagePrefix`, `SendAddonMessage`, `CHAT_MSG_ADDON` | uncertain / workaround | All three strings in `Wow.exe`. Prefix `GWYS` (4 characters, under the usual 16-character limit) is registered at load and **not used to send data** in 0.1.0-alpha.2. |
| Payload size | uncertain / workaround | Conservative cap of **255** bytes. Forever's actual cap is unverified. |
| Throttle / `GUILD` channel | uncertain | Not measured. This slice does not send. A real throttle (ChatThrottleLib or our own queue) belongs in Phase 2. |
| Trust model | workaround | All future received messages will be untrusted. We will never accept an "I am officer" field as proof. Not exercised in this slice. |
| Privacy | workaround (by construction) | Private notes, officer notes and whispers are never placed in diagnostics or in addon messages. |

## Guild-window replacement, hooks, whispers, invites

| Item | Status | Notes |
|---|---|---|
| `ToggleGuildFrame`, `ToggleFriendsFrame`, `ToggleCommunitiesFrame` | uncertain / workaround | **Not** found as ASCII in `Wow.exe` (likely FrameXML). `CommunitiesFrame` **is** in `Wow.exe`. Replacement is **always on** (0.1.0-alpha.17). We `hooksecurefunc` these (never assign to them). After the original runs, we hide the native frame (out of combat) and show Guild Gate. A one-frame native flash is possible. |
| Direct `Show` / `ShowUIPanel` / OnShow | workaround | HookScript OnShow and a Show / ShowUIPanel hook on `GuildFrame`, `CommunitiesFrame`, and the Friends guild tab hide the native frame and open Guild Gate. This catches `/guild` and any path that is not a Toggle* we listed. In combat, Hide is not called; the hide and the open are queued until `PLAYER_REGEN_ENABLED`. Harness-confirmed on the mock. |
| Friends frame, non-guild tab | workaround | `ToggleFriendsFrame` is only intercepted when the tab is the guild tab (`FRIEND_TAB_GUILD` or default 3). If the tab cannot be determined, Friends is **not** stolen. Harness-confirmed on the mock. |
| Micro-menu buttons | uncertain / workaround | Optional `HookScript` on `GuildMicroButton`, `CommunitiesMicroButton`, `GuildAndCommunitiesMicroButton` (always, when present) and on `SocialsMicroButton` / `FriendsMicroButton` only if that button opens the guild tab. A re-entry guard stops a Toggle hook and a HookScript on the same click from double-toggling. |
| Opening the original UI | removed | There is no Original guild UI button, no Settings option, and no slash that opens the native window. `OpenOriginalGuildUI` and `/gg orig` open Guild Gate. A leftover bypass flag is ignored. The native guild window must not appear. Guild bank and guild calendar are still opened from Officer when the client allows it; those are not the guild window. |
| Settings option to turn replacement off | removed | `SetGuildKeyHookEnabled` ignores its argument and always enables the hook. The leftover `replaceGuildKey` SavedVariables key is not read. |
| `ChatFrame_SendTell`, `ChatFrame_OpenChat` | uncertain / workaround | Not in `Wow.exe` (FrameXML). Whisper opens a tell; it never auto-sends a message. Guild-chat button opens `/g `. Failure tells the player what to type. |
| `InviteUnit`, `C_PartyInfo.InviteUnit` | uncertain / workaround | Both in `Wow.exe`. Group invite, not a guild invite. Fails soft; combat is reported if every attempt fails while locked down. |
| `InspectUnit` | uncertain / workaround | Only when the selected member is your current target (inspect needs a unit token, not just a name). Blocked in combat. |

## Questing Gate coexistence

| Item | Status | Notes |
|---|---|---|
| Separate folder, saved variables, frames, slash, prefix | supported (by construction) | `/workspace/wow-addon-gw/GuildWaystation` vs `/workspace/wow-addon/QuestingGate`. SV: `GuildWaystationDB` / `GuildWaystationCharDB`. Frame: `GuildWaystationFrame`. Slash: `/gg` (aliases `/gw`, `/guildgate`, `/guildwaystation`). Prefix: `GWYS`. Global: `GuildWaystation`. |
| Hook conflicts | workaround | We do not hook `ToggleQuestLog`, the world map, the minimap, or merchant frames. Optional hooks are only on guild/community toggles, which Questing Gate does not use. |
| Font object names | workaround | We do not create `QGFont*` or other Questing Gate globals. Fonts are applied per FontString. |
| Bindings.xml | workaround | Not shipped, so we cannot reproduce Questing Gate's "binding header loaded more than once" FrameXML error. |
| Visual family | noted | Frame textures, and the rosette fallback, were copied (not edited) from Questing Gate's media. Same owner. Different addon path. Questing Gate `media/crest.tga` mtime is unchanged (2026-11-11 12:40 PT). |
| Load order | noted | No `OptionalDeps`. The two addons do not require each other. |

## Libraries

None bundled. Ace3, LibStub, CallbackHandler, ChatThrottleLib, and LibGuildSync remain Phase 2 candidates, subject to license and Forever tests. Recorded in `THIRD_PARTY.md`.
