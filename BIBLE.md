# Guild Gate 0.1.18 release

WoW Forever 1.60.1. Promoted from 0.1.18-rc.2 with the same gameplay changes. Offline evidence is in `Docs/ReleaseChecks/CHECK-RESULTS.txt`. Scott owns in-game verification. Check the themed dialogs, single scrollbars on Settings and Officer, and the return to Home after officer access changes.

# Previous development — Guild Gate 0.1.17

23 November 2026. Implemented an accepted primary-organizer handoff using a successor activity post. The recipient must be a Going guild member with permission to post and must explicitly accept. The original protocol author stays immutable; only the original organizer can close the old post, and only the accepting recipient authors the new one. The new post retains public activity details, attendees, roles and roster. Co-host grants end. Pending approval requests and private notes are not copied; the UI explains the consequence and refuses an offer while known unanswered requests remain.

HO/HR/HC/HA messages are bounded, guild-scoped and validated against their actual sender, offer revision and a consistency fingerprint. That fingerprint is not authentication. Offers, replies and unfinished commits persist with the activity and retry through the existing reopen snapshot. Local admission, recipient receipt and public CurseForge status are separate states.

The shared edit control adds parent-scoped Tab/Shift+Tab, visible focus, hidden/disabled skipping, focus release and ancestor scrolling. Explicit editor groups remain available. Activity tools wrap at their actual widths; confirmation dialogs use measured body height and button widths. English and esES/esMX resources now cover the existing named interface text and 199 additional display strings across 17 UI modules. This is expanded language support, not a claim that every fallback string is Spanish. Dates accept Spanish names and relative words, with day-first ambiguous numeric dates in Spanish; stored epochs are unchanged. English parsing is retained. The bundled text font contains the characters used by these resources.

Focused checks use production stores and transport with four simulated clients including an older peer, and simulated native frame boundaries. Scott owns all in-game verification. Native Spanish linguistic review and actual text fit remain open. Historical failing fixture suites from older versions are not claimed as newly passed.

Earlier entries below retain their stage when written. The release queue records current packaging and CurseForge status.

# Copy review — 0.1.16

Player-facing help and release notes updated on 22 November 2026. This is a wording update; gameplay logic and saved data are unchanged. Existing release ZIPs remain frozen. Scott owns in-game verification.

# Guild Gate — product and maintenance bible

## Guild Gate 0.1.4

- A queued Diplomacy message stays tied to the specific confirmed contact that the officer selected. Changing or removing that contact stops the rest of the transfer, even when the character is also listed under another contact.

## Guild Gate 0.1.3 review candidate, revision 2

- Open Activities > My upcoming for your upcoming sign-ups and hosted activities, ordered by date. Undated activities appear last. The Home shortcut is available in the wide layout. Existing sign-up, withdrawal and detail actions remain available.
- The Home Upcoming Activities card skips past events and shows the soonest events first.
- Home checks the current guild and record revision before changing an activity or request. A changed signup or pending offer refreshes the card before a player can act.
- Home member rows and the subpage artwork transition include the previous screenshot-review fixes. The outer border and existing guild permissions remain in place.

Offline checks cover calendar ordering, guild scoping, the empty state, and stale-card guards. Live layout, cross-client sharing, and authorized two-guild Diplomacy delivery remain open. This candidate has not been submitted.

## Astral Sanctum redesign in working source

Guild Gate keeps its exact outer frame and live guild data. Home uses an illustrated sanctum behind the live guild tabard, curved gold dividers, and illustrated activity cards. The shortcut strip, member and request cards, and approved sub-screens share the violet-and-gold palette. Personal notes stay separate from officer notes. Polls and Mentors stay in Guild Hall.

## Activity cards and calendar rows in working source

- Old Activities cards and Calendar rows ignore clicks after you switch guilds. If your signup status changed since the card was drawn, the card refreshes so you can review the new button before using it.

## Roster and invite repairs in working source

- The activity roster closes if you leave or switch guilds. Its old controls can no longer edit the new guild's events.
- Invite all stops sending when your guild changes. If the list gains someone while a confirmation is open, Guild Gate asks you to review it again.

## Guild Gate 0.1.0-alpha.44.8 activity editor and calendar repairs

- Guild Gate keeps an open activity draft from posting or saving after you switch or leave guilds. It explains why and keeps your draft on screen.
- The Calendar closes an open event when you switch guilds or the event is removed. A button in the old window can no longer act on an event in the new guild.

## Activity reminder repair in working source

- Skip past activities in the sign-in reminder and stop scheduling expired alerts. Upcoming and undated activities still show.
- Keep the advance reminder quiet once an event has started. The start reminder still works.

Focused checks reproduced both problems in 44.6 and passed with the repair. No in-game confirmation yet.

## Next consolidated repairs

- Cancelled joint plans no longer offer invitations. A failed invitation leaves you on the plan with an explanation. A successful invitation opens the new draft for review.
- Diplomacy reports whether a send finished or failed, and prevents a second click from sending a duplicate while the first request is queued.

Working source. Focused checks passed. This change is not in the held build or the latest submitted file.

## Guild Gate 0.1.0-alpha.44.5

- If an activity is renamed, rescheduled, or moved while you are signing up, Guild Gate asks you to check its details and sign up again. Switching guilds also stops the old signup.

Prepared for upload. Focused checks passed. In-game verification remains open.

## Guild Gate 0.1.0-alpha.44.4

- Check that you are still cancelling the activity you reviewed, and use the current signup count in the confirmation message.

Prepared for upload. Focused checks passed. In-game verification remains open.

## Guild Gate 0.1.0-alpha.44.3

- If an activity changes while you are confirming “Add to game calendar,” Guild Gate asks you to check the updated details before posting. Switching guilds closes the old activity confirmation without posting.

Prepared for upload. Seven focused checks passed. In-game confirmation remains open.

## Guild Gate 0.1.0-alpha.44.2

- New Activity uses the exact day you select on the calendar, including its year. This also works when the calendar displays translated month names.

Prepared for upload. Focused checks passed. In-game verification remains open.

## Guild Gate 0.1.0-alpha.44.1

- Clear the old selected date when pressing Today so New Activity starts on today’s date.

Prepared for upload. Focused simulated checks passed. Live verification remains open.

## Guild Gate 0.1.0-alpha.44

- Keep cancelled plans cancelled and prevent open forms from saving to or restoring removed contacts.
- Explain Diplomacy refresh failures and give each guild its own refresh wait.
- Prevent Extend from shortening a help request when the guild lowers its time limit. Includes the approved calendar and invite hotfixes.

Reconstructed from the approved 0.1.0-alpha.43.8 build. Focused simulated checks passed. CurseForge approved file 9701385. Live testing remains open.

## Guild Gate 0.1.0-alpha.43.8

- Keep complete characters when shortening calendar titles and descriptions, including accented letters, non-Latin text and emoji.

CurseForge approved file 9690994. Focused checks passed with simulated interfaces. In-game confirmation remains open.

## Guild Gate 0.1.0-alpha.43.7

Skip queued guildmates who go offline before their invite. Players whose online status is unknown remain eligible.

Submitted as CurseForge file 9688502. Last observed Uploading. Focused simulated checks passed. In-game verification remains open.

## Guild Gate 0.1.0-alpha.43.6

- Give each invite wait its own timeout. An earlier wait can no longer cancel a later wait in the same invite run.

CurseForge approved file 9686099 and downloads are available. Focused checks passed with simulated game events. Live gameplay remains unverified.

## Latest prepared hotfix

Guild Gate 0.1.0-alpha.43.5 — readable officer rule controls

- Officer Guild rules choices now resize and reposition when text size changes.
- Preserve selected values, unsaved choices, permissions and save behavior.
- Includes all 0.1.0-alpha.43.4 fixes.

58 focused assertions passed across supported text sizes. Independent source review completed. Actual game font rendering and multiplayer/native-game checks remain unverified.

CurseForge approved file 9685091.



## Guild Gate 0.1.0-alpha.43.4 — settings and game-action repairs

- Reminder controls no longer overlap or extend outside Settings.
- Replace the ineffective reduced-motion switch with an accurate explanation that current artwork is static; preserve its saved preference.
- Changing text size recalculates scrolling in existing multiline editors.
- Queued group invitations skip players who have already joined.
- Game-calendar submission stops when the game rejects event details instead of continuing with incomplete information.

New focused simulated checks and independent source review cover the changed paths. Existing guild records, permissions and sharing are preserved. Actual game appearance, server confirmation, combat behavior and two-player delivery remain separate live checks. Includes the previous agreement safeguards. No new feature or blanket all-clear is claimed.

Prepared for upload; not submitted. Historical submission notes below retain their recorded dates/status.

Working release **0.1.0-alpha.43.4**, prepared only. Previous **0.1.0-alpha.43.3**. Prior **0.1.0-alpha.43.2** is verified Approved on CurseForge (file9656973). The previous 43.3 release was submitted as file9658089, last observed Processing. Approval not yet observed. Folder and saved-data names remain GuildWaystation. This is the WoW addon, not the Waystation website.

## Guild Gate 0.1.0-alpha.43.3 — agreement safeguards

- Reject invalid agreement and joint-plan states received through guild sharing.
- An accepted agreement's terms, identity and original proposal cannot be silently replaced by a newer sharing update.
- Ended or declined agreements cannot be revived. Changed terms use a new proposal and fresh acceptance.
- Preserve legitimate acceptance, rejection, ending and catching up after being offline.

68 focused checks and a real-code message-receiver check passed using simulated game interfaces. Saved records, sharing format and existing permissions are retained. Real two-guild gameplay remains unverified. This release does not certify every open visual or combat-related issue.


## Latest completed bug-fix batch

## 0.1.0-alpha.43.2 — November 16, 2026 (Beta bug-fix release)

Includes all 43.1 repairs, plus:
- Incomplete wishlist, welcome and crafting messages cannot carry information between guilds after a guild switch.
- A roster stays intact until every part of its replacement arrives. Interrupted updates no longer leave a partial roster.
- Every pending help offer can be reached; decision controls fit their card.
- All eligible activities are available when choosing a recap or thank-you.
- Chronicle entries can be opened in full in a scrollable reader.
- Recruitment prepares neutral chat text rather than assuming channel 2 is Trade. You choose the destination and send it yourself.

Saved records and message compatibility are preserved. New focused checks passed, including a full 40-person roster and 20 bench places, plus 22 UI action assertions and three changed-file syntax checks. No old passing suites were repeated. Live visual and two-player confirmation remain outstanding. The deeper audit lists remaining risks separately; this release is not a blanket claim of perfect operation.

Submitted as CurseForge file **9656973**, last observed **Uploading** after a file record was assigned. Saved Beta type and changelog verified. Earlier43.1 file9656906 is now observed Approved. Await the43.2 processing/approval result; do not retry submission blindly. All ten confirmed UI findings and six confirmed data/sharing findings from this sweep are repaired in this working source. Risk and live-game checks remain separate. Mentor directory displays four rows per page; mentor pairs have independent paging. Same-context drafts survive refreshes; switching guild or member resets the editor context.

## Previous bug-fix batch

## 0.1.0-alpha.43.1 — November 16, 2026 (Beta bug-fix release)

- Rejoining an activity or offering help again now reaches other members correctly.
- Members cannot remove another organizer's recap by changing its author.
- Late approvals cannot reopen closed or expired help requests.
- Queued plans stop being sent publicly when their contact is made hidden.
- Long notes and other text boxes can scroll through wrapped text.
- Automatic updates preserve unfinished message-of-the-day and member-note edits for the same guild/member.
- Organizers can edit their existing activities even when new activity posting is restricted.
- All mentor pairs are reachable through pages; mentor-directory rows no longer overlap the controls.

Existing saved records and integrations are retained. Five new data/sharing check groups and 36 focused UI assertions passed using simulated game interfaces. These checks do not replace live multiplayer or in-game visual confirmation. Additional audit findings remain under repair; this is not a claim that every known issue is fixed.

Uploaded to CurseForge as Beta file **9656906**, last observed **Processing**, with automatic publication after approval. Changelog and game version 1.60.1 verified saved. The alpha.43 receipt above refers to the prior release. Full audit findings are maintained separately; request-offer and Chronicle browsing fixes are included in the newer 43.2 section.

## What it does

Guild Gate replaces the ordinary guild window with a guild workspace. Members can find guildmates, arrange activities, ask for help, find crafters, share wishlists, welcome newcomers and celebrate guild life. Officers also get moderation and organization tools. It is for any guild. It is not a diagnosis, reputation score, compulsory participation tracker or competition between members.

**Already built in the released code:** calendar, activity templates, group/raid roster builder, crafts and loot, Guild Hall, polls, mentors, recruiting, officer tasks and attendance. Do not describe these as future features merely because an older public description does.

“Implemented” below means the current code includes the screen, action and data path. It does not mean every action has been tested in a live two-player session. Never turn a code review into a claim that everything works in game.

## Screens and functions

### Home

The shared Social and Friends shortcuts stay native, including default O. Guild Gate can be opened with J when available, /gg, a dedicated guild button where present, or its own assigned key.

Shows real guild identity, tabard, message of the day, member counts and cards linking to guild activities and help. Uses the game's guild information; it does not invent a guild, members or announcements. Authorized players can edit the message of the day. Empty/no-guild states are supported.

Sources: `UI/Home.lua` (`Home.Create`, `Home.Refresh`), `Data/GuildProvider.lua` (`Snapshot`, `SetMOTD`).

### Members

Search, sort and filter the native guild roster, including rank and online state. Open a member to see available game-provided details and notes; whisper or invite through supported game actions. Public-note editing, officer-note access, promotion, demotion and removal follow the current character's game permissions. Private personal notes are saved on this character under this guild and never put in addon sharing messages. They are different from the game's public/officer notes.

Sources: `UI/Members.lua`, `Data/MemberProvider.lua`, `Core/Permissions.lua`, `Core/Storage.lua`.

### Calendar

Week and month views, previous/next/today navigation, day selection and activity details. When a day has more activities than fit, its Week column has a page button. It cycles through that day’s activities in time order. Selecting a crowded date in Month opens its Week. Times display in the reader's local time; the time helpers translate where necessary. Open activity details, sign up, withdraw, edit, duplicate, cancel or open its roster according to permission. The Calendar footer opens a paged Activities list of current-guild posts without a set time. It includes free-text plans and excludes cancelled and completed posts. Choose All or another Activities filter to leave this view. The count reads activity timestamps directly. The shortcut uses the existing activity details and permission checks.

“Add to game calendar” is a real conditional integration: shown only when the client supplies the needed calendar functions and the player is permitted to add events. It is an explicit click, not automatic. An addon calendar entry and an entry in WoW's own calendar are not the same thing. Do not claim native calendar availability on every Forever client.

Sources: `UI/Calendar.lua`, `Core/Time.lua`, `Core/GameCalendar.lua`, `Data/ActivityStore.lua`.

### Activities

Create and browse guild runs, events and social gatherings. Set title, place, notes, date/time, size, level range and desired roles. Sign up with role/status/note, withdraw, see attendance intentions and available seats. Organizers/officers can edit or cancel as permitted. Duplicate an activity or use a built-in template; save personal templates when guild rules allow. Weekly recurring activity support creates the next occurrence for an organizing player through the actual recurrence path; it is not a hosted service running while everyone's offline.

Templates cover dungeon/raid runs, PvP and social gatherings. Personal templates are account-local, capped at 20. Built-in templates remain available even when saving new personal ones is restricted.

Sources: `UI/Activities.lua`, `UI/SignupDialog.lua`, `UI/TemplatePicker.lua`, `Data/ActivityStore.lua`, `Data/Templates.lua`.

### Activity roster (opened from an activity)

View signups, roles, class/level information, group slots, unplaced people, bench and role balance. Organizer/officers can click or drag people into slots, bench/unassign, clear or autofill. Supports party-sized groups and raids up to eight groups. Read-only for other members. “Invite all” requires an explicit click; invitations are paced and constrained by game permissions/combat/group state. This is organization support, not automatic matchmaking or guaranteed successful invites.

Sources: `UI/Roster.lua`, `Data/Roster.lua`, `Core/Invite.lua`.

### Requests

Post help requests, offer help, withdraw an offer, and approve/deny offers to your own request. Close or extend a request; authorized officers can moderate stale requests. Requests have expiry and reminders; expired/closed requests are not presented as indefinitely open. Requests may also be created from craft/loot actions.

Sources: `UI/Requests.lua`, `Data/RequestStore.lua`, `Core/Reminders.lua`.

### Crafts & Loot

Three views:

- **Crafters:** profession directory, skills and recipe search. Each participating player shares their own professions. Recipes are learned by the addon when that player opens their own profession window; it does not remotely inspect a guildmate's whole recipe book. Request a craft through the help-request path.
- **My wishlist:** add/remove desired items by instance/boss with priority; type an item name when it is not in the list. Maximum 30 items. Your list is shared with other addon users in your guild and only you may update it.
- **Boss loot:** browse the built-in notable-drop reference and who wants items; ask the guild for help. This is a selected notable-drop list, not an exhaustive or guaranteed current Forever loot database.

Sources: `UI/Crafts.lua`, `Data/Crafting.lua`, `Data/LootTable.lua`, `Data/Wishlist.lua`.

### Guild Hall

Six released subpages:

- **Trophy wall:** guild-wide milestones observed by the addon and manual officer-awarded trophies. Award/remove with officer permissions. No actual game achievements, player rankings or rewards are granted.
- **Member spotlight:** officers choose/clear a member highlight; optional suggestion chooses someone not featured recently. Shows observed join anniversaries and recent newcomers. Old unknown join dates are not guessed.
- **Getting started:** officers publish up to eight short optional welcome steps. Each person's ticks and decision to hide the checklist stay private locally.
- **Polls:** create short polls, vote/change vote, see option counts, close/remove when permitted. Up to four options, two open polls per creator, 20 retained polls and 200 recorded votes per poll. The UI does not show who voted for which option; the implementation still stores sender-linked votes for synchronization, so this is **not anonymous or secret-ballot voting**.
- **Mentors:** volunteer as mentor/learner, select topics and note; find potential matches. Officers can create/end pairings according to the model permissions. This is an opt-in directory, not an assessment of someone's competence.
- **Recruiting:** officers maintain guild recruitment preferences and pitch. Build/select copy or place it into the chat box. The player checks it and presses Enter; the addon does not automatically post recruitment spam.

Sources: `UI/GuildHall.lua` (`H.PILLS`), `UI/Community.lua`, `Data/GuildHall.lua`, `Data/Community.lua`.

### Chronicle

A local history of events this client observed, plus native guild news where available. Filters: All; Recaps & thanks; Guild Gate; The game. Entries are grouped by day and identify their source. It cannot reconstruct all past/offline guild activity.

An activity organizer can write a short recap after the activity starts and replace it later; officers can take it down. Members can send optional thanks and withdraw their own; thanks are not member scores. Current limits include 120 characters for recap text, 80 for a thanks note, 60 retained recaps and 100 thanks. Personal settings can clear local Chronicle records without claiming to erase copies on other computers.

Sources: `UI/Chronicle.lua`, `Data/ChronicleStore.lua`, `Data/Recaps.lua`.

### Officer

Four subpages:

- **Tools:** edit guild information/MOTD where permitted, guild invitation, supported native bank/calendar access and moderation of addon activities/requests. Rank changes remain on Members.
- **To-do board:** create, take, finish/reopen and remove short officer tasks. Shared only through the officer channel. Up to 40 open and 20 finished tasks; title/detail are short (50 characters each). Not storage for private member notes.
- **Attendance:** select a recent activity, mark people present, add a name, use “Mark my group”, reload and save. Explicit officer observations, not automatic historical surveillance. Maximum 40 names per record and 60 retained records. No attendance percentages, member rankings or scores.
- **Guild rules:** choose who may post activities/save templates, request maximum duration and cleanup age. Rules can restrict addon behavior but cannot grant game powers.

Sources: `UI/Officer.lua`, `UI/OfficerDesk.lua`, `Data/OfficerDesk.lua`, `Core/Permissions.lua`.

### Settings, welcome and help

Text size, reduced motion, sound, activity reminders, reminder timing, alerts, spoiler-free story mode and welcome prompts. Show welcome tour/card, reset window position, reset personal settings, clear local Chronicle, check sharing, check guild tools, view What's New, show diagnostics and leave guild with the UI's confirmation.

The shell uses fixed window scaling (saved old scale is pinned to 1); text sizing remains adjustable. It remembers last tab and position. It is built lazily when first opened, not as hundreds of frames at login. Combat-sensitive actions wait or refuse safely.

Welcome card: officers write a welcome note and up to five tips. A detected new member can see it once; existing members may get an offer to welcome them. Detection is based on observed join events, not a complete historical roster. Chat greetings are prepared for the player to send.

Sources: `UI/Settings.lua`, `UI/Walkthrough.lua`, `UI/Welcome.lua`, `UI/Alert.lua`, `UI/Shell.lua`, `Data/Welcome.lua`.

## Opening and commands

The normal guild-key/native guild-open routes lead to Guild Gate. `orig`, `original` and `blizzard` aliases also open Guild Gate; they are not an escape to the old window. A key binding is available, and a broker launcher can be supplied when another addon already provides LibDataBroker.

All command prefixes are aliases: `/gg`, `/gw`, `/guildgate`, `/guildwaystation`.

| Command after prefix | Action |
|---|---|
| empty, toggle, open | Toggle the window |
| help, ? | Print usage |
| welcome | Show welcome card |
| orig, original, blizzard | Open Guild Gate |
| resetpos | Reset window position |
| reset | Reset personal settings, preserve private notes |
| caps, diag, diagnostics | Probe supported functions and print diagnostics |
| status | Version and guild/member summary |
| check, sharing, synccheck | Sharing check |
| tools, selfcheck | Local guild-tool checks |
| new, whatsnew, news | What's New panel |
| addons, compat | Known-addon compatibility report |
| cal, calendar | Open Calendar |

Sources: `Core/Addon.lua` (`slash`), `Bootstrap.lua`, `Bindings.xml`, `Core/Compatibility.lua`.

## Permissions and privacy

Game rights are the foundation. A friendly rank name is not authorization. Ordinary members use community and their own records; organizers manage their activities; officers receive extra management tools. True officer status uses guild leadership/officer-note/officer-chat powers. Activity organizer permissions are checked separately and can include guild-management powers such as invitation or MOTD editing. See `Core/Permissions.lua`; do not collapse these two tests into “rank name = officer”.

Account preferences and guild-shared caches use `GuildWaystationDB`. Character-local state uses `GuildWaystationCharDB`. Guild data is bucketed by guild identity; changing guild switches the visible bucket. Private member notes are additionally character-local. Old buckets remain stored rather than being silently erased. Local files are not encrypted; “private” means not sent through addon sharing, not protected from someone with access to the player's computer.

Shared guild records use `GWYS` addon messages. Officer tasks and attendance use OFFICER; ordinary guild records use GUILD with validation. Sharing requires compatible clients and opportunities to exchange messages; it is not a cloud database, permanent server, or proof that offline members have received a change. Ordinary public chat is not automatically sent by the community drafting helpers. A locally successful message send is not proof of delivery.

42.4 includes prior fixes for event dispatch, sender authority, message length handling and guild-change queue isolation. Retain those fixes when adding new sharing types. Never serialize entire storage tables: explicitly allow public fields and exclude private/officer notes.

Sources: `Core/Storage.lua`, `Core/Migrations.lua`, `Core/Identity.lua`, `Core/Permissions.lua`, `Core/Sync.lua`.

## Defaults and limits

Guild Gate's standalone Settings and WoW Options > AddOns > Guild Gate show the same personal preferences. Both write to the same saved values.

Defaults from `Core/Storage.lua`: text scale 1, reduced motion off, sound on, reminders on; advance reminder on at 15 minutes; start reminder, on-screen alert and reminder sound on; spoiler-free story mode on; greeter on; centered window; initial tab Home. Reset personal settings preserves private notes and last tab. The old replace-guild-key preference is ignored because replacement is always enabled.

Default guild rules (`Data/OfficerDesk.lua`): activity posting follows game permissions, personal templates allowed for everyone, new requests capped at two weeks, finished-item cleanup after 30 days. Alternatives appear in the Officer rules screen. Cleanup is addon code running in an active game session, not an external timer.

Story mode hides explicitly marked `[spoiler]...[/spoiler]` text in supported addon displays. It does not understand arbitrary spoilers or promise to censor all game/chat content.

## Other addons and outside services

- No mandatory third-party library is declared in the TOC.
- Questing Gate runs separately with separate saved data/messages; Guild Gate does not require QuestieDB or TomTom.
- LibDataBroker is optional and not bundled. Launcher left-click toggles; right-click opens Chronicle.
- Chat draft helpers use the game's chat opening so chat addons can participate naturally.
- Guild Roster Manager or another guild-window replacement may conflict over opening the window. The report explains this; it does not automatically disable other addons.
- The compatibility report recognizes Questing Gate, guild roster managers, common chat addons, broker displays and TomTom. Recognition is not an exhaustive compatibility certification.
- No web server, external account, AI service or payment flow is required by this addon code.

Source: `Core/Integrations.lua`.

## Status and evidence

| Area | Honest status |
|---|---|
| Ten main screens and six released Guild Hall subpages above | Implemented and connected in release code; not newly playtested by this document review |
| 42.4 release | Version matches source; CurseForge approved file 9651987 reported by release coordinator |
| Focused 42.3/42.4 fixes | Existing saved evidence under `addon-recovery/deep-review/guild-fix-42.3-evidence.md` and `guild-fix-42.4-evidence.md`; do not rerun passed checks without a relevant change |
| Two-player sharing/native client rendering | Remains a real-client verification limit; no broad success claim |
| Guild Diplomacy | Next-release work, separate below |

Legacy README/marketing timelines include future dates (for example April 16, 2027 for alpha.42) and describe existing code as coming soon. Those dates are plans or stale copy, not evidence of when code was completed or released. Use current source and the confirmed November 16 release receipt. A next-release Diplomacy teaser remains saved on CurseForge while the file processes. The public description now lists existing features accurately instead of presenting them as future releases.

This inventory is a source review. It does not newly execute all screens, all commands or all game permissions. Test filenames alone are not pass evidence. Release/readiness documents may be older than this inventory; reconcile them with saved results rather than rebuilding existing features.

## Guild Diplomacy — implemented in alpha.43; publication tracked separately

Scope: officer-maintained guild contacts, mutually agreed proposals, explicit accept/reject/revoke, joint activity records and private local relationship notes. A confirmed contact is a character manually trusted by local officers; the game does not prove a remote whisper sender's guild rank.

`Core/DiplomacySync.lua` is implemented with a new `GWDP` prefix, exact contact/realm checks, bounded multipart transport, private-field exclusion, public GUILD vs hidden OFFICER records and stopping queues when authority/contact/guild changes. Its **78 focused new transport checks passed** against stub model/game boundaries. This is not proof of the entire feature. The real model and transport now passed 41 new combined checks covering proposal, acceptance, revocation, member visibility and explicit refresh (fake game transport only). Model/UI has separately reported 53 focused checks through its implementing worker. These additions are not part of approved 42.4; real-client two-guild delivery remains unverified. Alpha.43 is the new feature package.

Requirements that must remain explicit: both clients need support and an available whisper route; no unsolicited broad broadcasts; an explicit “Refresh guild records” requests an authorized officer response only inside the current guild; no automatic retry spam; no promise of cross-faction/realm delivery; no native calendar creation claim; hidden status cannot erase a record already received publicly. Keep private notes out of every export. Full model correlation and real two-client behavior must not be inferred from transport-only checks.

### How to use Diplomacy

Open **Guild Hall > Diplomacy**. Contacts are on the left; Contacts, Agreements and Joint plans are the three views on the right. Lists have previous/next controls. The screen is created only when opened.

- Officers add a guild name, full Name-Realm contact, faction, interests and their own neutral/friendly/allied/avoid label. They explicitly confirm the representative before sending proposals. This is manual trust, not proof supplied by the game.
- Officers choose whether a contact and its linked records are visible to ordinary members. Hidden records use only the officer channel. A later visibility change cannot erase a copy already received while public.
- Save a proposal as a draft, then press Send proposal. Incoming proposals offer Accept or Decline. A local choice stays pending until its message is sent. Accepted agreements can be ended; ended agreements cannot be revived by a late acceptance.
- Joint plans record title, time, place and details. “Invite by proposal” makes a draft invitation from the plan; it does not silently send it. Cancelling changes the plan's status.
- Private notes are character-local and guild-specific, officer-only in the UI, never part of an exported record. They are not encrypted against somebody accessing the computer itself.
- Refresh asks an online guild officer for records. Contacts arrive before linked plans/agreements. Removed-contact markers are included, so a member who missed a removal can catch up. Refresh is bounded and limited to once per minute; no automatic login flood.
- Equivalent-revision edits from different officers have a deterministic winner; removal wins over an equal-revision contact edit. This avoids different clients retaining different first-arriving versions, but is not a merge of two edits.
- Limits: local contact creation 100 retained entries; shared contact cache up to 200; 200 agreements, 200 joint plans, 100 private incoming proposals. Removal markers remain retained, so removing a contact does not free a local creation slot. Private note limit 1,000 characters; agreement terms 600; plan details 400. Incoming records and message pieces are bounded separately.

Sources: [Data/Diplomacy.lua](Data/Diplomacy.lua), [UI/Diplomacy.lua](UI/Diplomacy.lua), [Core/DiplomacySync.lua](Core/DiplomacySync.lua), [UI/GuildHall.lua](UI/GuildHall.lua). Both TOCs load these modules; Core/Addon initializes sharing and refreshes the screen on its change event.

New release UI evidence: 33 checks cover the seven-tab row at text sizes 80%, 100% and 130%, updated What's New content and changed-file Lua parsing. Text measurement is approximate; this is not a screenshot or real-game rendering check. 68 additional new checks passed for refresh/removals, lifecycle rules, concurrent edits and actual model-to-model decision exchange through simulated game transport. Evidence is saved separately under `addon-recovery/deep-review`.

## Maintenance contract

1. Read this document and the actual affected code before planning work. Search the TOC, UI action and data implementation before declaring anything missing.
2. Reuse functioning features; do not rebuild because a public description or old roadmap is stale.
3. Separate released, implemented, test-verified and game-verified. Record exact version and evidence; never substitute one for another.
4. Update this bible with every release: added/changed/removed functions, screens, defaults, limits, authority, privacy, integration and known gaps.
5. Update public feature descriptions when an implemented feature was previously advertised as future.
6. Preserve saved data and integrations; deliberate migrations must state scope and recovery. Never treat reset-settings as permission to wipe guild data.
7. Reuse passed evidence. Run checks for changed/unverified behavior; do not repeat already-passed tests without a change or unresolved concern.
8. Keep release packaging and publication evidence separate from implementation. Do not claim installed, approved or live from an upload attempt alone.
9. When code disagrees with this document, inspect the actual path and correct the document or implementation intentionally. Do not blindly treat comments as executable behavior.

## Technical appendix — complete loaded-module map

The table below maps all 58 modules in the **approved 42.4 baseline TOC**, in load order. It is a fixed release inventory, not a claim that the in-progress working TOC contains only these files. Public function names are a navigation index, not a promise that every helper is a user-facing feature. The source paths are relative to this document. Media assets, test files and release documents are not runtime TOC modules.

| Loaded module | Purpose / entry points |
|---|---|
| [Bootstrap.lua](Bootstrap.lua) | Guild Gate — namespace, version and constants. Copyright (c) 2026 Scott Hinojosa. All rights reserved. See LICENSE.txt. Entries: `GW.ClampSublevel`, `GuildWaystation_ToggleBinding`, `GW.Plural`. |
| [Locales/enUS.lua](Locales/enUS.lua) | Guild Gate — English (default) copy. Keep this in-world and practical. Do not name any personal-development framework, and do not diagnose or score members. |
| [Core/Compatibility.lua](Core/Compatibility.lua) | Guild Gate — Compatibility adapter for the Forever client. Every client API call used by this addon goes through here and fails softly. UI modules must not call scattered C_* or legacy globals directly.  Evidence for what exists on Forever (Interface 16001, Wow.exe 1.60.1.70888, flavor wowf) is recorded in Docs/capability-matrix.md. String presence Entries: `Compat.IsSecret`, `Compat.Plain`, `Compat.SafeEqual`, `Compat.SafeLess`, `Compat.SafeLower`, `Compat.SafeFind`, `Compat.SafeLen`, `Compat.SafeBool`, `Compat.NamesEqual`, `Compat.Num`, `Compat.PlainPCall`, `Compat.GuardedOnUpdate`, `Compat.HasNS`, `Compat.Call`, `Compat.PCall`, `Compat.CallNamed`, `Compat.CallNS`, `Compat.PCallNS`, `Compat.InCombat`, `Compat.Probe`, `Compat.After`, `Compat.IsInGuild`, `Compat.IsGuildLeader`, `Compat.CanOfficerChat`, `Compat.RankIsOfficer`, `Compat.GetGuildName`, `Compat.GetPlayerGuildInfo`, `Compat.GetRealmName`, `Compat.GetPlayerName`, `Compat.GetPlayerGUID`, `Compat.GetMOTD`, `Compat.SetMOTD`, `Compat.Can`, `Compat.PermissionSnapshot`, `Compat.RequestRoster`, `Compat.EnsureOfflineVisible`, `Compat.RestoreOfflineFilter`, `Compat.GetNumMembers`, `Compat.SplitQualifiedName`, `Compat.GetMember`, `Compat.SetPublicNote`, `Compat.SetOfficerNote`, `Compat.GuildInvite`, `Compat.Promote`, `Compat.Demote`, `Compat.RemoveFromGuild`, `Compat.LeaveGuild`, `Compat.GetGuildInfoText`, `Compat.RequestGuildInfo`, `Compat.SetGuildInfoText`, `Compat.AddOnState`, `Compat.ProbeGuildBank`, `Compat.ProbeCalendar`, `Compat.OpenGuildBank`, `Compat.OpenGuildCalendar`, `Compat.GetRankName`, `Compat.GetNumRanks`, `Compat.IsNativeBypass`, `Compat.WithNativeBypass`, `Compat.FriendsGuildTabIndex`, `Compat.IsFriendsGuildTab`, `Compat.IsFriendsNonGuildTab`, `Compat.HideNativeGuildFrames`, `Compat.PeekQueue`, `Compat.HasQueuedUI`, `Compat.QueueUI`, `Compat.FlushQueuedUI`, `Compat.OpenOriginalGuildUI`, `Compat.OpenGuildChat`, `Compat.OpenChatWith`, `Compat.OpenWhisper`, `Compat.InviteToGroup`, `Compat.CanInspectUnit`, `Compat.Inspect`, `Compat.TargetName`, `Compat.PlayUISound`, `Compat.RequestGuildEventLog`, `Compat.GetGuildEvents`, `Compat.RegisterPrefix`, `Compat.SendAddonMessage`, `Compat.NoteGuildOpenPath`, `Compat.LastGuildOpenPath`, `Compat.EnsureGuildKeyButton`, `Compat.BindDiagTable`, `Compat.ReportShowError`, `Compat.RecordToggle`, `Compat.NoteBindEvent`, `Compat.RecordBindApply`, `Compat.RefreshGuildKeyOverride`, `Compat.ScheduleGuildKeyRefresh`, `Compat.GuildKeyDiag`, `Compat.ConsumeNativeShowRedirect`, `Compat.OnNativeFrameShown`, `Compat.InstallNativeFrameWatch`, `Compat.InstallGuildKeyHook`, `Compat.SetGuildKeyHookEnabled`, `Compat.IsGuildKeyHookEnabled`, `_G.GuildWaystation_ToggleFromKey`, `Compat.GetGuildTabard`, `Compat.ApplyGuildTabard`, `Compat.HasGuildTabard`, `Compat.FormatLastOnline`, `Compat.ClassColor`, `Compat.SendGuildChat`. |
| [Core/Time.lua](Core/Time.lua) | Guild Gate — shared time (0.1.0-alpha.35). Activities carry `startAt`: whole seconds since the Unix epoch, on the realm's clock (GetServerTime). Epoch seconds mean the same moment everywhere, so a run posted from New York and read in Sydney is shown in each player's own local wall-clock time. Pure civil-date maths below, so the conversions are test Entries: `Time.Now`, `Time.Skew`, `Time.DaysFromCivil`, `Time.CivilFromDays`, `Time.UTCParts`, `Time.FromUTCParts`, `Time.Offset`, `Time.LocalParts`, `Time.FromLocal`, `Time.Valid`, `Time.Sanitize`, `Time.DayShort`, `Time.MonthShort`, `Time.MonthName`, `Time.Use24h`, `Time.Clock`, `Time.Format`, `Time.ZoneLabel`, `Time.DayStart`, `Time.DayKey`, `Time.AddDays`, `Time.WeekStart`, `Time.MonthStart`, `Time.AddMonths`, `Time.Relative`, `Time.ParseDate`, `Time.ParseClock`, `Time.Parse`, `Time.RealmOffset`, `Time.RealmParts`. |
| [Core/Events.lua](Core/Events.lua) | Guild Gate — event bus. RegisterEvent is never called for a denied event, even inside pcall: the Forever client can still show a blocked-action popup. Entries: `Events.IsAllowed`, `Events.Dispatch`, `Events.On`, `Events.Off`, `Events.OnUpdate`. |
| [Core/Storage.lua](Core/Storage.lua) | Guild Gate — versioned SavedVariables. Account preferences, a guild-scoped cache, and character-private notes live in separate tables. A guild change never discloses the previous guild's notes. Entries: `Storage.Init`, `Storage.Get`, `Storage.Set`, `Storage.ResetPersonalSettings`, `Storage.GetLastTab`, `Storage.SetLastTab`, `Storage.GetPrivateNote`, `Storage.SetPrivateNote`, `Storage.Defaults`, `Storage.GuildBucket`. |
| [Core/Migrations.lua](Core/Migrations.lua) | Guild Gate — non-destructive SavedVariables migrations. Entries: `Migrations.Run`, `Migrations.BackupAdvice`. |
| [Core/Identity.lua](Core/Identity.lua) | Guild Gate — current player and guild identity. Display names are never used alone as a universal key. Entries: `Identity.PlayerKey`, `Identity.GuildKey`, `Identity.Context`. |
| [Core/Permissions.lua](Core/Permissions.lua) | Guild Gate — permission helpers on top of Compatibility. Native rank labels are not enough: each action uses the actual Can* flag the client reports. Entries: `Permissions.Snapshot`, `Permissions.CanEditMOTD`, `Permissions.CanViewOfficerNotes`, `Permissions.CanEditPublicNote`, `Permissions.CanEditOfficerNote`, `Permissions.CanEditThisPublicNote`, `Permissions.CanPromote`, `Permissions.CanDemote`, `Permissions.CanRemove`, `Permissions.CanGuildInvite`, `Permissions.CanEditGuildInfo`, `Permissions.CanOrganize`, `Permissions.IsOfficer`, `Permissions.PlayerKey`, `Permissions.SameIdentity`, `Permissions.IsGuildMemberName`, `Permissions.IsOfficerName`, `Permissions.SnapshotAuthority`. |
| [Core/Diagnostics.lua](Core/Diagnostics.lua) | Guild Gate — concise diagnostics. Private notes and officer notes are never included. Entries: `GW.NoteError`, `Diagnostics.Build`, `Diagnostics.PrintToChat`. |
| [Core/Addon.lua](Core/Addon.lua) | Guild Gate — lifecycle, slash commands, chat printing. Entries: `GW.Print`, `GW.Toggle`, `GW.Show`, `GW.Hide`. |
| [Data/GuildProvider.lua](Data/GuildProvider.lua) | Guild Gate — native guild snapshot for the Home screen. Never fabricates a guild or a message of the day. Entries: `Guild.Snapshot`, `Guild.SetMOTD`. |
| [Data/MemberProvider.lua](Data/MemberProvider.lua) | Guild Gate — roster snapshot, search, sort and filters. All data comes from the native guild roster. No invented members. Entries: `Members.Invalidate`, `Members.All`, `Members.Ranks`, `Members.Query`, `Members.Get`, `Members.Count`. |
| [Data/ActivityStore.lua](Data/ActivityStore.lua) | Guild Gate — local, guild-scoped activity store. Create, cancel, sign up and withdraw. Sync (Core/Sync.lua) shares these records with other Guild Gate users in the same guild. Never invents rows; never sends private or officer notes. Entries: `Activities.NormalizeRole`, `Activities.RoleLabel`, `Activities.SignupName`, `Activities.SignupRole`, `Activities.CleanNote`, `Activities.NormalizeStatus`, `Activities.ParseSignup`, `Activities.IsSigned`, `Activities.GetRole`, `Activities.FormatSignupList`, `Activities.FormatSeatList`, `Activities.SignedCount`, `Activities.Seats`, `Activities.SeatOf`, `Activities.GoingCount`, `Activities.CleanSize`, `Activities.CleanLevel`, `Activities.CleanNeeds`, `Activities.CopyRoster`, `Activities.Get`, `Activities.Query`, `Activities.Upcoming`, `Activities.CanCreate`, `Activities.CanCancel`, `Activities.Create`, `Activities.Cancel`, `Activities._SignupOf`, `Activities.SignUp`, `Activities.Withdraw`, `Activities.ApplyRemote`, `Activities.InRange`, `Activities.Unscheduled`, `Activities.CanEdit`, `Activities.Update`, `Activities.DuplicateFields`, `Activities.WeekLater`, `Activities.RollRecurring`, `Activities._Raw`, `Activities.SamePlayer`, `Activities.MergeSignups`. |
| [Data/Templates.lua](Data/Templates.lua) | Guild Gate — ready-made activity templates (0.1.0-alpha.36). A template prefills the New Activity editor: title, type, size, level range, roles needed, where and a short note. Players can save their own (kept on this account, up to Templates.MAX_OWN). Entries: `Templates.Builtin`, `Templates.Own`, `Templates.All`, `Templates.Get`, `Templates.Save`, `Templates.Delete`, `Templates.Summary`. |
| [Data/RequestStore.lua](Data/RequestStore.lua) | Guild Gate — guild-scoped help requests. A member posts a request; others offer help; the author approves or denies each offer, and can close the request. Officers may close stale requests. Sync shares these with other Guild Gate users. Entries: `Requests.ExpirySeconds`, `Requests.DefaultExpiry`, `Requests.IsExpired`, `Requests.RemindLead`, `Requests.EndsText`, `Requests.Get`, `Requests.Query`, `Requests.Open`, `Requests.CanCreate`, `Requests.IsAuthor`, `Requests.CanModerate`, `Requests.HasOffer`, `Requests.GetOffer`, `Requests.FirstPending`, `Requests.Create`, `Requests.Offer`, `Requests.WithdrawOffer`, `Requests.Decide`, `Requests.Approve`, `Requests.Deny`, `Requests.Close`, `Requests.ApplyRemote`, `Requests.Sweep`, `Requests.Extend`, `Requests.TimedItems`, `Requests.OnDue`. |
| [Data/ChronicleStore.lua](Data/ChronicleStore.lua) | Guild Gate — a local log of activity and request events this client has seen. It is not a complete guild history: entries only exist for what this addon observed (created here or received over sync). Never includes private notes, officer notes, or whispers. Entries: `Chronicle.Append`, `Chronicle.Query`, `Chronicle.ClearLocal`, `Chronicle.IngestNative`. |
| [Data/LootTable.lua](Data/LootTable.lua) | Guild Gate — raid and dungeon bosses with notable drops (0.1.0-alpha.37). Used by the loot wishlist and the boss loot view. Not a full loot table: each boss lists a few well-known drops, and members can wish for any other item by typing its name. Instance ids match the ready-made activity templates (Data/Templates.lua), so an activity made from the Entries: `Loot.Get`, `Loot.Boss`, `Loot.BossName`, `Loot.ForActivity`, `Loot.BossOf`. |
| [Data/Wishlist.lua](Data/Wishlist.lua) | Guild Gate — loot wishlist (0.1.0-alpha.37). Each member lists the drops they want, per raid or dungeon (and boss when known), with how much they want it. Lists are shared with other Guild Gate users in the guild (op "L", in parts), shown on the roster of an activity for that instance and in the boss loot view. A member's list can only be changed b Entries: `Wish.CleanItem`, `Wish.PrioLabel`, `Wish.Mine`, `Wish.Of`, `Wish.Add`, `Wish.Remove`, `Wish.Messages`, `Wish.ApplyRemote`, `Wish.ForInstance`, `Wish.PersonWants`, `Wish.ForActivity`, `Wish._ResetPending`. |
| [Data/Crafting.lua](Data/Crafting.lua) | Guild Gate — crafting directory (0.1.0-alpha.37). Who in the guild can craft what. Each Guild Gate user shares their own professions (skill and a recipe count, op "F") and, in parts, their recipe names (op "Y"). Recipes are read only when the player opens their own profession window: Guild Gate never opens one, and never touches the game's professi Entries: `Craft.Prof`, `Craft.ProfKey`, `Craft.ProfLabel`, `Craft.CleanRecipe`, `Craft.Hash`, `Craft.ScanSkills`, `Craft.MergeOwn`, `Craft.Init`, `Craft.SummaryFields`, `Craft.ChunkFields`, `Craft.ApplySummary`, `Craft.ApplyChunk`, `Craft.ShouldAnswer`, `Craft.Missing`, `Craft.Crafters`, `Craft.Overview`, `Craft.Search`, `Craft.MyProfessions`, `Craft.RequestCraft`, `Craft._Reset`. |
| [Data/Welcome.lua](Data/Welcome.lua) | Guild Gate — welcome greeter card and starter tips (0.1.0-alpha.38). Officers write a short welcome note and up to five tips. It is shared with every Guild Gate user in the guild (op "H", in parts) and only accepted from an officer. A new member sees the card once, when Guild Gate notices they have just joined (the game's "has joined the guild" lin Entries: `W.Clean`, `W.DefaultTips`, `W.Card`, `W.Raw`, `W.Save`, `W.Messages`, `W.ApplyRemote`, `W.NoteJoin`, `W.JoinedAt`, `W.ParseJoin`, `W._ResetPattern`, `W.Seen`, `W.MarkSeen`, `W.Pending`, `W.SetPending`, `W.GreetText`, `W.SayWelcome`, `W._Reset`. |
| [Data/GuildHall.lua](Data/GuildHall.lua) | Guild Gate — Guild Hall data (0.1.0-alpha.39).  Trophies: guild achievements Guild Gate notices from what the guild shares (the first gathering, the first raid night, every trade covered, …) plus trophies officers award by hand (op "V"). They are about the guild as a whole: nobody is scored or ranked, and nothing is granted in game.  Spotlight: an  Entries: `T.Facts`, `T.Label`, `T.Evaluate`, `T.EarnedCount`, `T.Wall`, `T.Award`, `T.Remove`, `T.Get`, `T.Message`, `T.Messages`, `T.ApplyRemote`, `S.Current`, `S.History`, `S.Set`, `S.Suggest`, `S.Message`, `S.ApplyRemote`, `S.Anniversaries`, `S.MyAnniversary`, `S.NoteJoinAt`, `S.JoinMessages`, `S.ApplyJoins`, `O.Items`, `O.Raw`, `O.Has`, `O.IsDone`, `O.SetDone`, `O.Toggle`, `O.Progress`, `O.Hidden`, `O.SetHidden`, `O.IsNewMember`, `O.ShouldNudge`, `O.Save`, `O.Messages`, `O.ApplyRemote`, `T._Reset`. |
| [Data/OfficerDesk.lua](Data/OfficerDesk.lua) | Guild Gate — officer desk data (0.1.0-alpha.40).  To-do board: a shared list of officer tasks (op "E"). Attendance: who showed up to a run or event, marked by an officer (op "I", in parts). A plain who-was-there list, never a score, a total or a ranking. Both travel on the game's OFFICER addon channel, so only people the game lets into officer chat Entries: `Td.Add`, `Td.SetDone`, `Td.Take`, `Td.Remove`, `Td.Get`, `Td.List`, `Td.OpenCount`, `Td.Message`, `Td.Messages`, `Td.ApplyRemote`, `At.GroupNames`, `At.Get`, `At.IsPresent`, `At.Recent`, `At.Candidates`, `At.Save`, `At.Of`, `At.Messages`, `At.AllMessages`, `At.ApplyRemote`, `Ru.Get`, `Ru.Save`, `Ru.Message`, `Ru.ApplyRemote`, `Ru.CanPostActivities`, `Ru.CanSaveTemplates`, `Ru.MaxRequestSecs`, `Ru.IsStale`, `Ru.Tidy`, `Td._Reset`. |
| [Data/Community.lua](Data/Community.lua) | Guild Gate — community data (0.1.0-alpha.41, Week 19).  Guild polls (op "o", votes op "v"): anyone in the guild can start a short poll; every Guild Gate member sees it and can vote once (a new vote replaces the old one). Results are vote counts per option; who voted for what is never shown. Mentor matching (op "m" own entry, op "k" officer pairings Entries: `P.EndsAt`, `P.IsOpen`, `P.Create`, `P.Close`, `P.Remove`, `P.CanManage`, `P.Get`, `P.List`, `P.Vote`, `P.MyVote`, `P.Results`, `P.Message`, `P.VoteMessages`, `P.AllMessages`, `P.ApplyRemote`, `P.ApplyVotes`, `Mn.TopicWords`, `Mn.Mine`, `Mn.SetMine`, `Mn.List`, `Mn.Matches`, `Mn.Message`, `Mn.ApplyRemote`, `Mn.Pair`, `Mn.CanEnd`, `Mn.EndPair`, `Mn.Pairs`, `Mn.PairMessage`, `Mn.ApplyPair`, `Mn.AllMessages`, `Rc.Get`, `Rc.Save`, `Rc.Message`, `Rc.ApplyRemote`, `Rc.BuildMessage`, `Rc.PutInChatBox`. |
| [Data/Recaps.lua](Data/Recaps.lua) | Guild Gate — a richer Chronicle (0.1.0-alpha.42, Week 22). Organizer recaps (op "s"): the organizer of an activity can write a short note about how it went, once it has started. One per activity; a new save replaces the old one. Officers can take one down. Thanks (op "h"): anyone can thank a guildmate in a short line, optionally for an activity. Th Entries: `Rp.Writable`, `Rp.CanWrite`, `Rp.Get`, `Rp.Save`, `Rp.CanRemove`, `Rp.Remove`, `Rp.List`, `Rp.Message`, `Rp.AllMessages`, `Rp.ApplyRemote`, `Th.SentToday`, `Th.Send`, `Th.CanWithdraw`, `Th.Withdraw`, `Th.List`, `Th.Message`, `Th.AllMessages`, `Th.ApplyRemote`, `Rp.History`, `Rp.SeenSince`. |
| [Core/Sync.lua](Core/Sync.lua) | Guild Gate — guild addon-message sync for activities and requests. Prefix GWYS, conservative 255-byte messages, GUILD channel only. Private notes, officer notes and whispers are never sent. Organizer/author authority for field edits; players may only join/withdraw themselves. Deletes on the wire are accepted from the author or from a guild officer  Entries: `Sync.PeerCount`, `Sync.Status`, `Sync.StatusText`, `Sync.EncodeActivity`, `Sync.SignupMessages`, `Sync.ActivityMessages`, `Sync.EncodeJoin`, `Sync.EncodeRequest`, `Sync.RequestMessages`, `Sync.EncodeOffer`, `Sync.EncodeHello`, `Sync.CompareVersions`, `Sync.NotePeerVersion`, `Sync.PeerVersion`, `Sync.NewerVersionSeen`, `Sync.RegisterOp`, `Sync.SendRaw`, `Sync.SendReply`, `Sync.BroadcastActivity`, `Sync.BroadcastJoin`, `Sync.BroadcastRequest`, `Sync.BroadcastOffer`, `Sync.BroadcastCrafting`, `Sync.AskRecipes`, `Sync.BroadcastWelcome`, `Sync.BroadcastTodo`, `Sync.BroadcastAttendance`, `Sync.BroadcastRules`, `Sync.BroadcastPoll`, `Sync.BroadcastVotes`, `Sync.BroadcastMentor`, `Sync.BroadcastPair`, `Sync.BroadcastRecruit`, `Sync.BroadcastRecap`, `Sync.BroadcastThanks`, `Sync.BroadcastTrophy`, `Sync.BroadcastSpotlight`, `Sync.BroadcastOnboarding`, `Sync.BroadcastWishlist`, `Sync.RequestSnapshot`, `Sync._RequestParts`, `Sync.ApplyMessage`, `Sync.OnAddonMessage`, `Sync.Init`, `Sync._QueueLength`, `Sync._SentMessages`, `Sync.SeenCount`, `Sync._DumpNow`, `Sync.Resume`, `Sync.Pause`, `Sync._Parked`, `Sync._Bucket`, `Sync._ResetForTest`. |
| [Data/Roster.lua](Data/Roster.lua) | Guild Gate — raid and dungeon roster builder (0.1.0-alpha.36). For one activity: who signed up (class, level, role), which group slot each is in, who is on the bench, and whether the group is balanced. Only the organizer or an officer may change it; everyone else sees the same roster. Changes are shared with the guild over the existing GWYS sync (o Entries: `Roster.DefaultRole`, `Roster.Member`, `Roster.Groups`, `Roster.Slots`, `Roster.CanEdit`, `Roster.Pool`, `Roster.Unplaced`, `Roster.Bench`, `Roster.At`, `Roster.Balance`, `Roster.Assign`, `Roster.ToBench`, `Roster.Unassign`, `Roster.Clear`, `Roster.AutoFill`, `Roster.Messages`, `Roster.Broadcast`, `Roster.ApplyRemote`, `Roster._Flush`, `Roster._Pending`. |
| [Core/Invite.lua](Core/Invite.lua) | Guild Gate — "Invite all" for an activity's roster (0.1.0-alpha.36). Only on a button press, only for the organizer or an officer. Invites go out one at a time with a short gap. A party holds five; when more are coming, Guild Gate waits for the first guildmate to join, turns the party into a raid, then carries on. No timers once it's done. Entries: `Invite.InRaid`, `Invite.InGroup`, `Invite.GroupSize`, `Invite.IsLeader`, `Invite.ConvertToRaid`, `Invite.Targets`, `Invite.Running`, `Invite.State`, `Invite.OnGroupChanged`, `Invite.Start`, `Invite.Stop`, `Invite.Init`. |
| [Core/SyncCheck.lua](Core/SyncCheck.lua) | Guild Gate — built-in sharing check (0.1.0-alpha.34). Run from Settings ("Check sharing") or with /gg check. It does three things, in plain words for the player: 1. Ping: asks every online guildmate who runs Guild Gate to answer with their version  (1 / P / nonce / version  ->  1 / p / nonce / version). 2. Test post: sends a realistic test message with a check Entries: `Check.Sum`, `Check.Init`, `Check.Start`, `Check.IsRunning`, `Check.Last`, `Check.Result`, `Check.Finish`, `Check.Cancel`, `Check._Reset`. |
| [Core/Reminders.lua](Core/Reminders.lua) | Guild Gate — quiet, optional reminders for activities the player has signed up for. Once per activity per calendar day, disabled from Settings, never a guilt message. 0.1.0-alpha.35: activities with a real start time (startAt) also get nudges at the real time (default 15 minutes before and at the start). Only one timer ever exists: for the next nud Entries: `Reminders.Enabled`, `Reminders.Pending`, `Reminders.WasShownToday`, `Reminders.MarkShown`, `Reminders.ResetForTest`, `Reminders.Announce`, `Reminders.Schedule`, `Reminders.NextLead`, `Reminders.Lead`, `Reminders.AtStart`, `Reminders.AlertOn`, `Reminders.SoundOn`, `Reminders.Nudges`, `Reminders.Due`, `Reminders.FireDue`, `Reminders.Reschedule`, `Reminders.TimerDue`, `Reminders.HasTimer`, `Reminders.Start`, `Reminders._ResetNudges`. |
| [Core/GameCalendar.lua](Core/GameCalendar.lua) | Guild Gate — put an activity on the game's guild calendar (0.1.0-alpha.35). Only when the player presses the button, only when the client exposes C_Calendar's event-creation calls, and only when the game says this rank may add guild events. Never automatic. It never opens or reskins the native calendar window. Entries: `GC.Available`, `GC.Permitted`, `GC.Offer`, `GC.WasAdded`, `GC.RealmWhen`, `GC.Add`. |
| [Core/Integrations.lua](Core/Integrations.lua) | Guild Gate — works with your other addons (0.1.0-alpha.42, Week 22). * A launcher for any LibDataBroker display (Titan Panel, ChocolateBar, Bazooka, minimap-button collectors). Guild Gate bundles no library: the launcher only appears when another addon already provides LibDataBroker-1.1. It creates no frames and no timers. * "Put in chat box" goes  Entries: `I.Report`, `I.InitBroker`, `I.Init`, `I.PrintReport`. |
| [Core/Story.lua](Core/Story.lua) | Guild Gate — spoiler-free story mode (0.1.0-alpha.33). Guild posts (the message of the day, activity titles and notes, help requests, Chronicle lines) can carry story spoilers: a quest twist, a dungeon's ending, a boss reveal. Anyone writing a post can wrap that part in [spoiler] ... [/spoiler]. With story mode on (the default) Guild Gate shows "[s Entries: `Story.IsOn`, `Story.SetOn`, `Story.Mask`, `Story.Show`, `Story.HasSpoiler`. |
| [UI/Theme.lua](UI/Theme.lua) | Guild Gate — visual tokens and Forever-safe font helpers. Classic-era Blizzard panel chrome (DialogBox, UIPanel buttons, GameFont) with subtle LITA accents: black #000000, metallic gold and silver, deep midnight blue, crimson and purple tints. Never grey, ivory or cream. Disabled controls use dim metallic silver or dim gold, never grey. Fonts are t Entries: `Theme.TitlingCanDraw`, `Theme.Unpack`, `Theme.AsText`, `Theme.FontHasFace`, `Theme.SafeSetFont`, `Theme.EnsureFont`, `Theme.ClampTextScale`, `Theme.GetTextScale`, `Theme.SetTextScale`, `Theme.ApplyStyle`, `Theme.WholePixel`, `Theme.RestyleFrame`, `Theme.CreateFontString`, `Theme.SetText`, `Theme.SetTextColor`, `Theme.SetHighlightTexture`, `Theme.SetColorTexture`, `Theme.Media`, `Theme.NativeHighlight`, `Theme.GiltRule`, `Theme.Icon`, `Theme.HeaderArt`, `Theme.ActivityKind`, `Theme.ActivityThumb`, `Theme.CreateGuildEmblem`, `Theme.NewName`, `Theme.CreateTemplate`, `Theme.EnsureSize`, `Theme.FittedSize`, `Theme.PaintFallbackBorder`, `Theme.EnsureVisibleChrome`, `Theme.RecordChrome`, `Theme.ChromeSummary`, `Theme.CreateMainFrame`, `Theme.FindCloseButton`, `Theme.FindTitleRegion`, `Theme.SetFrameTitle`, `Theme.TryBackdrop`, `Theme.ApplyDialogBackdrop`, `Theme.ApplyInset`, `Theme.ApplyIconSlot`, `Theme.ApplyPanelButtonTextures`, `Theme.Decorate`, `Theme.RefreshEmblems`, `Theme.ApplyMetallicChrome`, `Theme.GoldLine`, `Theme.GoldBevel`, `Theme.PanelFill`, `Theme.JewelHeader`. |
| [UI/Lita.lua](UI/Lita.lua) | Guild Gate — LITA frame kit, ported from Questing Gate's Art.lua (same owner, All Rights Reserved to Scott Hinojosa). Questing Gate was only read, never edited. Every texture lives in this addon's Media/ folder so we never depend on QG being installed. Entries: `Lita.Gloss`, `Lita.NineSlice`, `Lita.Decorate`, `Lita.ApplyMedallion`, `Lita.PaintInset`, `Lita.PaintWell`, `Lita.Well`, `Lita.HeaderStrip`, `Lita.GoldDivider`, `Lita.Inset`, `Lita.Button`, `Lita.Close`, `Lita.Help`, `Lita.PaintInput`, `Lita.Check`, `Lita.SectionBar`, `Lita.ScrollBar`, `Lita.InputSkin`, `Lita.ClassIcon`, `Lita.RoleIcon`. |
| [UI/Layout.lua](UI/Layout.lua) | Guild Gate — pure layout math for the fixed 1100x640 window. Origin: TOPLEFT, x right, y down. Shared by the UI and the harness. Entries: `Layout.GetTextScale`, `Layout.TextWidth`, `Layout.LineHeight`, `Layout.FirstNonEmptyLine`, `Layout.Rect`, `Layout.Overlaps`, `Layout.TextFits`, `Layout.ApplyPoint`, `Layout.ApplyTextBox`, `Layout.FitMemberColumns`, `Layout.FitOnlineColumns`, `Layout.Compute`, `Layout.Validate`, `Layout.Report`. |
| [UI/Components.lua](UI/Components.lua) | Guild Gate — reusable widgets. All text goes through Theme.SetText. Entries: `C.Label`, `C.Button`, `C.CloseButton`, `C.Check`, `C.Slider`, `C.EditBox`, `C.NavButton`, `C.VirtualList`, `C.EmptyState`, `C.ComingSoon`, `C.SetTooltip`, `C.Dropdown`, `C.Confirm`, `C.ActivityCard`, `C.SignUpButton`, `C.IconButton`, `C.IconNavButton`, `C.JewelCard`, `C.FilterPill`, `C.Pager`, `C.ClassIcon`, `C.RoleIcon`, `C.Portrait`, `C.AcceptButton`, `C.DenyButton`, `C.Inset`, `C.IconSlot`, `C.PanelTab`. |
| [UI/Home.lua](UI/Home.lua) | Guild Gate — Home: full-width sanctum art, live guild tabard, shortcuts, and a two-column grid of rounded cards. Short windows link to the full Activities page when preview rows do not fit. Entries: `Home.Create`, `Home.Refresh`, `Home.ApplyLayout`. |
| [UI/Activities.lua](UI/Activities.lua) | Guild Gate — Activities: filter pills, horizontal picture cards, New Activity (officers), Sign Up / Withdraw, and a sync status line. Data comes from GW.Data.Activities (local + guild sync). Entries: `Activities.EditorFields`, `Activities.FillEditor`, `Activities.ApplyTemplate`, `Activities.ParseEditorTime`, `Activities.UpdateWhenHint`, `Activities.OpenNew`, `Activities.OpenEdit`, `Activities.OpenDuplicate`, `Activities.CloseEditor`, `Activities.EditorUI`, `Activities.Create`, `Activities.Refresh`. |
| [UI/Calendar.lua](UI/Calendar.lua) | Guild Gate — Calendar board (0.1.0-alpha.35). This week's (or month's) guild activities, each in the reader's own local time, today lit with the native glow. Click an activity for details and sign-up; officers (whoever may post) get New Activity. Only activities with a real start time (startAt) are placed; the footer counts the free-text ones. Buil Entries: `Cal.Create`, `Cal.Step`, `Cal.Days`, `Cal.Bucket`, `Cal.Refresh`, `Cal.ShowDetail`, `Cal.HideDetail`, `Cal.DetailShown`, `Cal._Detail`, `Cal.ToggleSignup`, `Cal.OpenSignup`, `Cal.Withdraw`, `Cal.EditActivity`, `Cal.DuplicateActivity`, `Cal.CancelActivity`, `Cal.Repaint`, `Cal.AddToGame`. |
| [UI/SignupDialog.lua](UI/SignupDialog.lua) |  Entries: `Dialog.SetRole`, `Dialog.SetStatus`, `Dialog.Open`, `Dialog.Submit`, `Dialog.UI`. |
| [UI/TemplatePicker.lua](UI/TemplatePicker.lua) |  Entries: `Picker.Refresh`, `Picker.Show`, `Picker.UI`. |
| [UI/Roster.lua](UI/Roster.lua) | Guild Gate — roster builder panel (0.1.0-alpha.36). One activity's sign-ups on the left, its groups on the right (one party of five, or a raid of up to eight groups), balance and warnings underneath. The organizer and officers click (or drag) a name into a slot; everyone else sees the same roster, read-only. "Invite all" invites the placed players  Entries: `Panel.Repaint`, `Panel.Open`, `Panel.Close`, `Panel.Shown`, `Panel.UI`, `Panel.Select`, `Panel.Drop`, `Panel.ClickRow`, `Panel.Edit`, `Panel.InviteAll`. |
| [UI/Requests.lua](UI/Requests.lua) | Guild Gate — Requests: post a help request, offer help, approve or deny offers, close. Shared with other Guild Gate users in the guild through Core/Sync.lua. Entries: `Requests.SetExpiry`, `Requests.Create`, `Requests.Refresh`. |
| [UI/Crafts.lua](UI/Crafts.lua) | Guild Gate — Crafts & Loot page (0.1.0-alpha.37). Three views: the guild's crafting directory (search who can craft what, and request a craft), my loot wishlist (wanted drops per raid or dungeon), and boss loot (each boss's notable drops and who in the guild wants them). Built the first time the page is shown; nothing runs while the window is close Entries: `Crafts.Create`, `Crafts.SetView`, `Crafts.RequestRow`, `Crafts.AskLoot`, `Crafts.Refresh`, `Crafts.UI`. |
| [UI/Welcome.lua](UI/Welcome.lua) | Guild Gate — welcome greeter card, greeter prompt and the officers' card editor (0.1.0-alpha.38). Our own frames (never a native window), each built the first time it is needed. Nothing here ticks while hidden; the only delays are one-shot (a join, a prompt's auto-hide). Entries: `Welcome.ShowCard`, `Welcome.HideCard`, `Welcome.CardShown`, `Welcome._Card`, `Welcome.Greet`, `Welcome.NextPrompt`, `Welcome.PromptShown`, `Welcome._Prompt`, `Welcome._Queue`, `Welcome.OpenEditor`, `Welcome.SaveEditor`, `Welcome._Editor`, `Welcome.TryShowMine`, `Welcome.OnSelfJoined`, `Welcome.OnSystemMessage`, `Welcome.Init`, `Welcome.AfterLogin`, `Welcome._Reset`. |
| [UI/Community.lua](UI/Community.lua) | Guild Gate — Week 19 community views inside the Guild Hall: Polls, Mentors and Recruiting. Built the first time one is opened; no timers, no native windows, nothing sent to chat. Entries: `Cm.Ensure`, `Cm.Refresh`. |
| [UI/GuildHall.lua](UI/GuildHall.lua) | Lazy Guild Hall. No timers, native windows or work while closed. Entries: `H.LayoutPills`, `H.Create`, `H.SetView`, `H.Refresh`. |
| [UI/Chronicle.lua](UI/Chronicle.lua) | Guild Gate — Chronicle: what this client has seen (created here or received over sync), guild news from the game when the client gives it, and (0.1.0-alpha.42) organizer recaps and optional thanks. Grouped by day, each line says where it came from. It is not a complete guild history and never guesses at what it did not see. Entries: `Chronicle.WithDays`, `Chronicle.OpenComposer`, `Chronicle.CloseComposer`, `Chronicle.Create`, `Chronicle.LayoutPills`, `Chronicle.Refresh`. |
| [UI/Officer.lua](UI/Officer.lua) | Guild Gate — Officer tools. Access follows native guild permissions. Rank changes stay on the Members panel. This page gathers guild-info and MOTD editing, a guild invite, native bank and calendar, and moderation of addon activities and requests. Entries: `Officer.Create`, `Officer.Refresh`. |
| [UI/OfficerDesk.lua](UI/OfficerDesk.lua) | Guild Gate — Week 16 officer workspace, lazy and event-driven. Entries: `Desk.SelectActivity`, `Desk.Refresh`, `Desk.SetView`. |
| [UI/Members.lua](UI/Members.lua) | Guild Gate — Members screen: virtualized roster, search, filters, a detail panel, and private local notes. Entries: `Members.PaintHeaders`, `Members.Create`, `Members.ShowDetail`, `Members.RefreshList`, `Members.ApplyLayout`, `Members.Refresh`. |
| [UI/Settings.lua](UI/Settings.lua) | Guild Gate — personal settings only. The page is a scroll frame so Print diagnostics, Leave guild and their help text stay inside the window instead of overflowing onto the tabs. Entries: `Settings.Create`, `Settings.Refresh`. |
| [UI/Walkthrough.lua](UI/Walkthrough.lua) | Guild Gate — first-time welcome tour (0.1.0-alpha.33). A short, skippable, step-by-step walkthrough shown the first time someone opens Guild Gate, and reopenable from Settings. It lives inside the Guild Gate window (never a native WoW window), is built only when it is first shown, and does no work while hidden. Entries: `W.State`, `W.IsLoaded`, `W.HelperStatus`, `W.Seen`, `W.MarkSeen`, `W.Go`, `W.Show`, `W.Hide`, `W.Finish`, `W.IsShown`, `W.Step`, `W.MaybeShowFirstRun`, `W._Built`. |
| [UI/Alert.lua](UI/Alert.lua) | Guild Gate — small on-screen alert (0.1.0-alpha.35). A raid-warning-style line near the top of the screen for activity nudges: gold headline, white detail, a soft frameless glow behind. Our own frame (never RaidWarningFrame or any native window), built on first use, hidden after a few seconds. No OnUpdate while hidden. Entries: `Alert.Show`, `Alert.Hide`, `Alert.IsShown`, `Alert._Frame`. |
| [UI/SelfCheck.lua](UI/SelfCheck.lua) | Guild Gate — guild tools self-check (0.1.0-alpha.34). A short checklist the player can run from Settings or with /gg tools: does every page build and refresh, is the guild readable, and does Guild Gate read your rank's permissions the same way the game does (officer vs member). Results are plain words: OK, Note, or Problem. It only runs when asked, Entries: `SelfCheck.Run`, `SelfCheck.PrintResult`. |
| [UI/Checks.lua](UI/Checks.lua) | Guild Gate — check panel (0.1.0-alpha.34). One small overlay inside the Guild Gate window with three views: "sharing"  the two-player sharing check (GW.SyncCheck) "tools"    the guild tools self-check (GW.SelfCheck) "whatsnew" this week's changes, shown once after an update Built lazily on first use, does no work while hidden, never opens a native  Entries: `P.SharingRows`, `P.ToolsRows`, `P.WhatsNewRows`, `P.Run`, `P.Show`, `P.Hide`, `P.IsShown`, `P.Mode`, `P._Built`, `P._Panel`, `P.WhatsNewSeen`, `P.MarkWhatsNewSeen`, `P.MaybeShowWhatsNew`. |
| [UI/Shell.lua](UI/Shell.lua) | Guild Gate — main window shell: chrome, navigation, and tab host. Entries: `Shell.OpenInvite`, `Shell.AfterNativeToggle`, `Shell.OpenOriginal`, `Shell.ResetPosition`, `Shell.ApplySettings`, `setStatus`, `Shell.LayoutNav`, `Shell.ApplyTextScale`, `Shell.ShowTab`, `Shell.RefreshCurrentPage`, `Shell.Refresh`, `Shell.OnCombat`, `Shell.GetPage`, `Shell.CurrentTab`, `Shell.GetNavButton`, `Shell._CreateInner`, `Shell.Create`, `Shell.ShowNow`, `Shell.HideNow`, `Shell.Show`, `Shell.Hide`, `Shell.ToggleNow`, `Shell.Toggle`, `Shell.IsShown`, `Shell.GetFrame`. |

### Files outside the main load list

`Bindings.xml` declares the keybinding; its global function and labels are in Bootstrap. The Forever TOC is an alternate package manifest and must stay aligned with the main TOC. Next-release working additions are `Data/Diplomacy.lua` (contacts, agreements, joint activities and private-note model), `UI/Diplomacy.lua` (Guild Hall diplomacy screens/actions), and `Core/DiplomacySync.lua` (authorized sharing). These three additions are excluded from the 58-module approved 42.4 baseline above. Their presence or working-TOC registration is not proof of a published release or completed integration checks. `Docs/tests` holds focused local harnesses; media holds the art. README/changelog/readiness/verification documents describe evidence and release history, not execution.

## Staged follow-up to 0.1.18

Opening a tab through ShowNow paints its page once. Shell chrome and open overlays still refresh. Chronicle remembers fingerprints from its most recent native log read in memory for the current history table. Clearing local history permits importing the available native log again. The timeline marks the first entry of each local day in the selected filter and retains a date label on every card. Saved-variable defaults, history limit and transport are unchanged. Offline Lua 5.1 checks cover these paths. Client timing and visual layout await owner testing.
