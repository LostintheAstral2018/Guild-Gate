# Current hotfix status — 0.1.0-alpha.42.4

Prepared November 16, 2026. **Beta**. The remaining oversized help-request limitation from 42.3 is fixed for supported records: full stored text and up to 200 offers are shared in checked pieces and saved atomically on completion. Small records still use the old R format. Older receivers ignore the new u format safely; both sides need 42.4 for large records.

Seven new changed-path check groups passed. Tests covered actual send/dump/reassembly/store paths, mixed and missing packets, stale revisions, authority, offline relays, parked withdrawals, expiry and retry, guild changes, legacy receiver behavior, and bounded memory. A200-offer test with a conservative180-byte message cap exercised more than 64 queued pieces. These cloud checks do not establish real WoW two-player or visual validation. No older passed suites were repeated.

Bounds are explicit:16 KB serialized request,200 offers,256 parts,16 active assemblies,64 KB staged bytes; assemblies expire five minutes after their first part. Invalid or incomplete assemblies never replace saved records. Old-guild partial data is cleared; existing saved guild data is retained. No extra timers are created. Over-limit local requests are kept intact with a not-shared notice.

Publication and installed game verification belong to the parent release task; this coding worker did not upload or install anything.

---

# Current hotfix status — 0.1.0-alpha.42.3

Prepared November 16, 2026. **Beta**, not certified in live WoW. Five documented review findings have code fixes and focused changed-path checks. Six new groups passed: internal callback refresh/reminders, transport and authority, withdrawal protection, guild changes, long activity round trips, and explicit oversized-request handling. Existing passing checks were not repeated.

Saved guild data and integrations remain intact. Ordinary offline relays can seed a missing record only when sender and original author are known guild members; they cannot overwrite an existing record. Organizer or trusted officer updates take precedence, including correction of a provisional cache. No short-name-only cross-realm authority.

Known limit: a help request whose protected offer list cannot fit 255 bytes remains local, returns a size failure and displays a not-shared notice. It is not marked as sent. Multipart requests are outside this hotfix. All participants should update; old installed versions do not gain the new incoming protections automatically. Old offline cache cannot prove withdrawals that this client never received; known local withdrawal markers are retained until the member explicitly rejoins.

No live game, two-player session, installed-addon validation, or true in-game after screenshot was performed. Native officer-rank flag behavior, calendar server confirmation and late-loading optional integration questions from the review remain unverified; these were not established defects in this patch. Publication belongs to the parent release task and has not been performed by this worker.

---

# Verification update — Guild Gate 0.1.0-alpha.42.2

November 15, 2026 (Pacific). Reviewed the exact uploaded installed copy. Working-copy changes only; publication and installation status must be confirmed separately.

- New focused regression: 6 failures on the supplied code; 215 passing assertions after fixes. Reproduces loss beyond the 64-message send queue and verifies complete 100-record delivery with pause/resume, an ordinary message alongside the snapshot, duplicate requests, unchanged 255-byte/GUILD limits, and hotfix version comparisons.
- Shared value guards: 12 focused checks pass, including secret sentinel, nil, true/false, zero, numeric text and NaN. Guard ordering also inspected because regular Lua cannot simulate WoW's secret-to-nil comparisons.
- Tests are in Docs/tests; run_lua.py uses the installed Lua 5.4 shared library without downloads. These mocks do not establish live WoW compatibility or replace the open two-player check.
- Previously passed checks below are retained as historical evidence and were not rerun.

---

# Verification ledger — Guild Gate 0.1.0-alpha.42.1

Build: 0.1.0-alpha.42.1. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.42.1 — November 14, 2026 (Pacific, hotfix)

- luacheck 58/58; harness 687 PASS; perf unchanged from 0.1.0-alpha.42; secret_stub_test PASS (fails 3 on 0.1.0-alpha.42); unzipped re-test PASS.
- Scope: secret-value guards and self-disabling OnUpdate handlers only. No feature, art or saved-data change.
- Not installed from the build machine. Not uploaded.

## 0.1.0-alpha.42 — November 14, 2026 (Pacific)

The text size 1.3 check came first. With real font widths, the six Guild Hall pills ended on the panel edge (Recruiting). Fixed: they are re-measured when the text size changes, then the gaps close, and short labels are used only as a last resort. They now end at 837 of 850 at 1.3, with no overlap. The check also found the ten tabs plus the status line overflowing the window at 1.3 (since alpha.39), Crafts & Loot truncated, help lines wrapping into panels, the Mentors pills and buttons and the Trade chat button past the edge, "Your vote (undo)" overflowing, and Attendance rows wrapping. All are fixed, and every 1.3 view was checked in the previews.

Scope was checked against the cached plan table (lines 242–264). Weeks 20 (April 2) and 21 (April 9) are Questing Gate items. Week 22 (April 16) is the next Guild Gate week: First public Guild Gate release, A richer Chronicle, and Works with your other addons. The last two were Needs your OK and are covered by the go-ahead. Week 22 is the out-of-alpha week, but this build stays labelled alpha.42 as asked; see Docs/release-readiness.md. The "Left off on purpose" list is respected: thanks are never counted, totalled or ranked; nothing is granted; no native window is rebuilt; no private or officer notes are read or sent; nothing is posted to chat.

Static checks cannot replace in-game checks. Not uploaded and not installed.

- luacheck 58/58. New TOC files: Data\Recaps.lua (after Data\Community.lua) and Core\Integrations.lua (after Core\GameCalendar.lua).
- qa/harness.py PASS (687 checks, 26 new):
  - Recaps: only the organizer can write one, and only once the run has started (too early, someone else's, or empty is refused). Cleaned to 120 bytes with a 32-byte title, on GUILD, with a worst-case wire of 251 bytes. A new save replaces the old one. Remote recaps are accepted only from the organizer; forged, secret, future and older ones are refused. Officers can take one down and relay a take-down; members can't take down others'.
  - Thanks: refused with no name, to yourself, to a non-member, or with no note. The name is matched to the roster, the note is cleaned to 80 bytes and the message goes on GUILD. Three a day at most; worst-case wire 248 bytes. Remote thanks are accepted only from the thanker; forged, self, secret and others' take-backs are refused. You can take back your own. There are no count, total or top functions.
  - History: one list, newest first; the notes filter shows only recaps and thanks; Today/Yesterday headings; hiding thanks works; seen-since date.
  - Snapshots: officers pass on everyone's recaps and thanks; members pass on only their own.
  - Chronicle UI: four filters; the composer is lazy; typing survives a refresh; Cancel keeps the saved recap; the thanks cap is explained; Hide thanks toggles; the seen-since footer shows.
  - Other addons: no LibDataBroker means no launcher. With it, there is one "Guild Gate" launcher (click toggles, right-click opens the Chronicle, three tooltip lines). The /gg addons report works.
  - Fit: the six Guild Hall pills fit before the panel edge with no overlap at 0.8, 1.0 and 1.3, using size-aware string widths (0.55 em per character). The Chronicle pills clear its buttons at 1.3. Ten tabs plus the status line fit 640 px at all three sizes.
  - Source checks: no OnUpdate, C_Timer, native windows, SendChatMessage or seterrorhandler; no bundled library; no LoadAddOn, DisableAddOn or EnableAddOn; ops s and h don't clash with SyncCheck; TOC order; 1.3 text fixes present.
- Version pins moved to alpha.42; the sharing check's newer peer is alpha.43. The a26/a30/a32 guards are still tested.
- qa/perf_audit.py unchanged: login 1 frame and 4 one-shot delays; closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose leaves no refresh.
- Previews are rendered from the real frame tree with real font widths: mockups/gg-0.1.0-alpha.42-*.png (24 files). Sample data uses made-up names only. The renderer doesn't draw typed edit-box text.

## In-game (not yet run, alpha.42)

- Two clients: the organizer writes a recap after a run starts and the other client sees it; a member can't take it down, but an officer can. A thanks note shows on both clients; the thanker takes it back. A fourth thanks in a day is refused.
- Hide thanks on one client leaves the other unchanged.
- With Titan Panel (or another Broker display), the Guild Gate launcher appears; click and right-click work. Without one, nothing extra appears. /gg addons lists what's installed.
- Text size 1.3: the six Guild Hall pills, all ten tabs and the status line fit; check Crafts & Loot isn't cut off.
- Release gate: the two-player sharing check (posts, sign-ups and help offers on both screens) still has to be signed off before dropping "-alpha".

## 0.1.0-alpha.41 — November 14, 2026 (Pacific)

Scope checked against the cached plan table (lines 242–264). Weeks 17 (March 12) and 18 (March 19) are Questing Gate only. Week 19 (March 26) has three Guild Gate items, all Approved: the recruitment page, guild polls and mentor matching. All three are built. The "Left off on purpose" list is respected: no member scores or rankings (matches are alphabetical, poll results are counts only), no native window rebuilt, nothing granted, no private or officer notes read or sent, and nothing posted to chat by the addon.

Static checks cannot replace in-game checks. Not uploaded and not installed.

- luacheck 56/56. New TOC files: Data\Community.lua (after Data\OfficerDesk.lua) and UI\Community.lua (before UI\GuildHall.lua).
- qa/harness.py PASS (661 checks, 32 new):
  - Views lazy until opened.
  - Polls: caps (60/20 bytes, 2–4 distinct answers), wire ≤255 (worst case 240), two open per author, vote/change/clear, bad choices refused. Remote votes only for yourself (officer relays allowed), newest wins, late and secret refused, 60 long names in 20 parts (longest 203 bytes). Remote polls only from their author or an officer; junk, secret, future refused; close/remove by author or officer; ends at read time.
  - Mentors: own entry needs a topic; matches share a topic, alphabetical, no score fields; forged/older/junk/secret/future refused; officer pairs (no duplicates or self, members can't); remote pairs only from officers; mentor, learner or officer can end; wire ≤255; Not now removes you.
  - Recruiting: off until saved; members can't save; officer save on GUILD; message ≤255 (worst case exactly 255) with UTF-8-safe trimming; Put in chat box fills the box and sends nothing; remote officer-only, GUILD only, older ignored, bad values cleaned.
  - Snapshots: officers pass on everything; members only their own poll, vote and mentor entry.
  - UI: six Guild Hall pills; polls list/results/vote/undo/editor; mentors pills save, officer pick, members can't pair; recruiting editor vs member summary, copy box stays open across refreshes, Trade chat box.
  - Source checks: no OnUpdate, C_Timer, native windows or SendChatMessage; no scores or roster-note reads; ops o/v/m/k/r don't clash with SyncCheck.
- Version pins moved to alpha.41; the sharing check's newer peer is alpha.42. The a26/a30/a32 guards are still tested.
- qa/perf_audit.py unchanged: login 1 frame and 4 one-shot delays; closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose leaves no refresh.
- Previews come from the actual frame tree: mockups/gg-0.1.0-alpha.41-{polls,polls-new,mentors,mentors-member,recruit,recruit-member,hall-wall,whatsnew,home}.png. Sample data uses made-up names only. The renderer doesn't draw typed edit-box text.

## In-game (not yet run, alpha.41)

- Two clients: a member starts a poll, both vote and change votes, and counts match; the author closes it. A forged vote for someone else is ignored.
- Mentors: one signs up to help and one to learn with a shared topic; each sees the other under Matches; an officer pairs them; the learner ends the pair.
- Recruiting: an officer saves; a member sees the summary and the message. Select to copy plus Ctrl+C works, and Put in Trade chat box shows "/2 …" in the chat box without sending, in a city with Trade.
- Six Guild Hall pills at text scale 1.3 (pills keep their build-time positions; check they don't overlap).

## 0.1.0-alpha.40 — November 14, 2026 (Pacific)

Scope checked against the cached plan table (lines 242–264). Week 15 (February 26) is Questing Gate only (target helper, who sells this, raid marks). Week 16 (March 5) has three Guild Gate items: the officer to-do board and the attendance tracker (both Approved) and guild-wide officer settings (formerly Needs your OK, now covered by the go-ahead to build all 23 weeks in plan order). All three are built. The "Left off on purpose" list is respected: attendance is a list, not a score or ranking; no native window rebuilt; nothing granted; no private or officer notes read or sent.

"Visible only to people the game already allows": to-dos and attendance use the game's OFFICER addon channel and are accepted only on that channel, from an officer, by an officer. Guild rules use the GUILD channel so members' clients follow them, but are shown and changed only on the officer-only page. Their values are not sensitive.

Static checks cannot replace in-game checks. Not uploaded and not installed.

- luacheck 54/54. New TOC files: Data\OfficerDesk.lua (after Data\GuildHall.lua) and UI\OfficerDesk.lua (after UI\Officer.lua).
- qa/harness.py PASS (629 checks, 33 new):
  - Desk lazy; officer ops E/I map to OFFICER, everything else to GUILD.
  - To-do: caps (50/50 bytes), wire ≤255 (worst case 238 with 48-byte names), title required, member denied for all four actions, take/return, done/reopen, order, tombstone. Remote: GUILD channel refused, OFFICER accepted from an officer, member sender, non-officer receiver, older, bad id, bad state and secret refused; newer wins.
  - Attendance: recent window, alphabetical candidates from sign-ups, raid and party names from the game (secret skipped), cleaned/deduped save on OFFICER, member denied, unknown run refused, 40-name cap in 11 parts (longest 246 bytes) with a round trip from an officer, GUILD/member/broken parts refused, per-member list with no totals.
  - Rules: defaults and no tidy without rules; officer-only save on GUILD ≤255; posting and template limits for members; request cap on create, default, extend and the editor pills; tidy keeps weekly/upcoming/open; remote officer-only, OFFICER channel refused, older ignored, bad values to defaults.
  - Snapshots: officers send E/I on OFFICER and g on GUILD, stale items skipped; members send none of it and nothing on OFFICER.
  - UI: four pills with Tools unchanged; to-do rows and editor; attendance toggle and save; rules pills and save; members see nothing. Moderation rows single-anchored; member reason text present.
  - Source checks: no OnUpdate, C_Timer, native windows or chat in the desk; no roster-note reads; ops E/I/g don't clash with SyncCheck.
- Version pins moved to alpha.40; the sharing check's newer peer is alpha.41. The a26/a30/a32 guards are still tested.
- qa/perf_audit.py unchanged: login 1 frame and 4 one-shot delays; closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose leaves no refresh.
- Previews come from the actual frame tree: mockups/gg-0.1.0-alpha.40-{officer-tools,officer-todo,officer-todo-new,officer-attendance,officer-attendance-saved,officer-rules,officer-member,requests-capped,whatsnew,home}.png. Task, run and rules contents are preview data. The renderer doesn't draw typed edit-box text.

## In-game (not yet run, alpha.40)

- Two officers: a task added, taken, done and removed on one shows on the other; an attendance list saved on one loads on the other.
- A member in the same guild receives no E/I messages (the game's OFFICER channel) and sees no desk; a forged E/I on the guild channel is ignored.
- Mark my group in a party and in a raid with names that carry realm suffixes.
- Rules: set Post activities to Officers only and check that a member's New Activity shows the reason; set Requests end within 1 day and check a member's editor; set Tidy to 3 days and check old items disappear after the next login on both clients.

## 0.1.0-alpha.39 — November 14, 2026 (Pacific)

Scope checked against the cached plan table (lines 242–264). Week 14 (February 19) has three Guild Gate items: guild achievements and a trophy wall, member spotlight and join anniversaries (both Approved), and the onboarding checklist (formerly Needs your OK, now covered by the go-ahead to build all 23 weeks in plan order). All three are built. The "Left off on purpose" list is respected: no scoring or ranking of members, nothing granted in game, no private or officer notes sent.

Static checks cannot replace in-game checks. Not uploaded and not installed.

- luacheck 52/52. New TOC files: Data\GuildHall.lua (after Data\Welcome.lua) and UI\GuildHall.lua (after UI\Welcome.lua).
- qa/harness.py PASS (596 checks, 34 new):
  - Nav: the tenth tab (Guild Hall) fits, with the status line below it, at 0.8, 1.0 and 1.3. The page is lazy and does nothing while closed.
  - Trophies: none earned from empty data; earned from shared data (cancelled runs excluded), once only, logged in the Chronicle; trades, workshop and help. Officer award caps and wire ≤255 bytes (worst case 222), including a 48-byte name. Wall order. Members can't award or remove. Remote: officer-only, older, junk, future and secret values ignored, works through `Sync.ApplyMessage`. Tombstones, local and remote.
  - Spotlight: officer-only, roster-checked, wire ≤255 bytes, history, clear, random Suggest that skips recent picks, remote officer-only with the newest winning.
  - Anniversaries: today, next 14 days and the last 30 days; no zero-year entries; leavers skipped; 29 Feb; my own; nothing without a recorded day.
  - Join days: op N ≤255 bytes, earliest wins, members refused, pre-November 2026 and future days and bad names ignored.
  - Checklist: 8 × 60-byte cap, op B parts ≤255 bytes, member denied, round trip from an officer, forged or junk refused. Ticks private and never sent. Nudge only for recent joiners until hidden; welcome-card tip.
  - Snapshot includes V/M/B/N from officers only. UI views, chat line for new trophies, officer tools hidden from members, pills marked.
  - Glyphs are frameless 128px with no grey. No OnUpdate, C_Timer, native windows or chat in the new code. Ops V/M/N/B don't clash with SyncCheck.
- Version pins moved to alpha.39; the sharing check's newer peer is alpha.40. The a26/a30/a32 guards are still tested.
- qa/perf_audit.py unchanged: login 1 frame and 4 one-shot delays; closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose leaves no refresh.
- Previews come from the actual frame tree: mockups/gg-0.1.0-alpha.39-{hall-wall,hall-award,hall-spotlight,hall-spotlight-edit,hall-checklist,hall-checklist-edit,hall-member,welcome-hall,chronicle-trophies,whatsnew,home,art}.png. Trophy, spotlight, join and checklist contents are preview data. The renderer doesn't draw typed edit-box text.

## In-game (not yet run, alpha.39)

- Ten nav tabs at 1x UI scale and the text-scale limits: Guild Hall's label and cup fit, and Settings plus the combat status line stay inside the frame.
- Two clients: an officer awards and removes a trophy, sets and clears the spotlight, and saves the checklist; the member's view updates. A member's forged V/M/B is ignored.
- Real roster: Suggest picks a current member, and a spotlight on a name with a realm suffix shows its class glyph and colour.
- Achievements earn once per client as the shared data arrives. One chat line each; the Chronicle shows "Trophy earned".
- Join a guild with a checklist: Guild Hall opens on Getting started, the welcome card shows the tip, and Open Guild Gate goes to the list. Ticks survive /reload and are never sent.
- Anniversaries can only be checked a year after real join days were recorded. The harness covers the date maths.

## 0.1.0-alpha.38 — November 14, 2026 (Pacific)

Scope checked against cached plan table lines 242–264 and its addon sections: Week 13 (February 12) includes Guild Gate's approved **Welcome greeter card and starter tips**; profession reminder and talent advisor are Questing Gate. Week 14 was not built early.

Static checks cannot replace in-game checks. Not uploaded and not installed.

- luacheck 50/50. New TOC files: Data\Welcome.lua, UI\Welcome.lua.
- qa/harness.py PASS (562 checks, 43 new):
  - New frames lazy at login; default card title/note/five tips; custom note clean and UTF-8 byte cap; up to five officer tips followed by own starter tips, six max.
  - Strict officer save; op H ≤255-byte parts round trip; member-forged, older, junk, secret card data refused; empty card -> default; remote cleaning; officer snapshot includes card.
  - Game-format join parsing, wrong lines/secret ignored. Join day recorded only when a join is observed.
  - Greeter prompt, no chat without a press, one per-name prompt, queue cap 3, Say welcome one guild line, cooldown, Not now silent, switch off, combat wait, auto-hide one-shot, refused send not retried.
  - Self joins -> card after a short delay, no greeter prompt for self; title/note/tips/gems; Got it closes; once per character per guild; guildless -> guild mid-session; pre-existing members not treated as new; combat defer; `/gg welcome`.
  - Officer editor prefill, unsaved Preview, return, Save and share, member denied; Officer and Settings buttons; leaving clears card/prompt/queue/pending.
  - Pills show distinct art states; selected label #000000 with no outline, unselected gold outlined; no old underline; TGA unselected body #000000, selected metallic gold, no grey pixels; frameless 128px tip gem; no native windows or tick handlers in new code.
- Version pins alpha.38; sharing check's newer peer alpha.39. Existing a26/a30/a32 guards still tested.
- qa/perf_audit.py unchanged from alpha.37: login 1 frame / 0 tex / 0 fonts; closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose no leftover refresh.
- Main-shell idle behaviour unchanged. Join event handlers can show the independent card or greeter prompt while it is closed (without constructing/refreshing the shell); only bounded one-shot delays, no polling.
- Previews from actual frame tree: mockups/gg-0.1.0-alpha.38-{welcome-card,welcome-default,greeter-prompt,welcome-editor,officer,settings-greeter,requests-pills,requests-editor,crafts-wishlist,crafts-overview,calendar-week,activities,whatsnew,home,pills-before-after,art}.png. The custom note/tips are preview data. The renderer doesn't draw typed edit-box text.

## In-game (not yet run, alpha.38)

- Two clients: officer Save and share, new member joins -> welcome card once (after a few seconds), correct guild/custom note/tips; arriving data repaints a visible card. If no officer's card has arrived yet, Guild Gate's default note/tips appear.
- Forever's `CHAT_MSG_SYSTEM` and `ERR_GUILD_JOIN_S`: self and other guild-join lines parse. Guildless-to-guild fallback works. Reload during the join delay still shows the card, existing members aren't greeted as new.
- Prompt with main shell closed; Say welcome sends exactly one guild-chat line; Not now/off no line. Combat deferral, multiple joins, 45-second hide, leave/change guild clearing.
- Gold pressed Category/Ends after/priority pills at 1x UI scale and text scale limits: clear selection, crisp centered labels, no grey.
- Note/tips at their maximum byte length and on a narrow screen.

## 0.1.0-alpha.37 — November 14, 2026 (Pacific)

Static checks cannot replace in-game checks. This build was not installed and not uploaded from the build machine.

- luacheck 48/48. New TOC files: Data\LootTable.lua, Data\Wishlist.lua, Data\Crafting.lua, UI\Crafts.lua.
- qa/harness.py PASS (519 checks), with about 60 new a37 checks:
  - Plural wording (one / many) for need warnings, the summary, sync, check, invite and cancel lines.
  - Crafting: recipe cleaning, hash, skill scan, own-window scan only, linked/guild books skipped, secret values refused, summary/parts round trip ≤255 bytes, a list only accepted from its owner with a matching hash, forged and older lists, Z cursor paging and the 120 s answer limit, search, overview, Request craft (target, 3 days).
  - Wishlist: cleaning, 30-item cap, priorities, parts round trip, owner-only, older ignored, per-instance and per-activity grouping, roster tooltip.
  - Expiry: options and defaults, 15-day cap, ends text, expired hidden and not offerable, reminder lead, one reminder, author sweep (revision, broadcast, Chronicle), Extend author only, old requests without an end, R fields 13/14 round trip and older peers, same-second ids.
  - Reminders still use exactly one timer; none when nothing is due.
  - UI: the Crafts page is lazy; views, search, request confirm, wishlist add/remove/ask, boss loot; roster Loot wishes; the request editor's Ends after pills and Extend.
  - Frameless 128px glyph TGAs (transparent corners and edges); class icons no longer use the ringed client sheet; no native windows opened by a37 code; editors paint their own panel; request titles clear the corner knots; bosses without drops skipped.
- Version pins moved to 0.1.0-alpha.37. The sharing check's "newer peer" now reports alpha.38.
- qa/perf_audit.py is the same as alpha.36: closed/min Refresh 0, CreateFrame 0, After 0, OnUpdate 0; open Refresh 61/min (capped); reclose no leftover refresh.
- Previews come from the real frame tree: mockups/gg-0.1.0-alpha.37-{roster-raid,roster-plural,roster-loot,roster-party,crafts-overview,crafts-search,crafts-profession,crafts-request,crafts-wishlist,crafts-bossloot,requests-expiry,requests-editor,whatsnew,home,glyphs}.png. Crafters, recipes and wishes are preview-only data. The renderer does not draw typed edit-box text.

## In-game (not yet run, alpha.37)

- Open your own profession window (trade skill and enchanting's craft window). Check that Crafts & Loot shows your skill and recipe count, and that a second Guild Gate user sees your recipes a few seconds later.
- Link someone else's profession: it must not replace your own list.
- `GetSkillLineInfo`, `GetTradeSkillInfo` and `GetCraftInfo` on Forever 1.16.
- Request craft, Ask the guild, Extend; a 1-day request reminds once and then closes for everyone.
- Roster icons: no rings at 1x and at UI scale 0.64.

## 0.1.0-alpha.36 — November 14, 2026 (Pacific)

Static checks cannot replace in-game checks. This build was not installed and not uploaded from the build machine.

- luacheck 44/44. These TOC files are new:
  - Data\Templates.lua
  - Data\Roster.lua
  - Core\Invite.lua
  - UI\SignupDialog.lua
  - UI\TemplatePicker.lua
  - UI\Roster.lua
- qa/harness.py PASS (454 checks), with 64 new a36 checks:
  - Class default roles; templates (built-ins, own save/replace/remove, shapes).
  - Capacity, waitlist and tentative seats; note cleaning; secret notes; promotion notices.
  - Organizer change and cancel notices; stale snapshots never rewrite your own sign-up.
  - Author-only edits; duplicate; weekly roll (once, organizer only).
  - Roster permissions (organizer/officer edit, members view); slots, swap, bench, clear; slot validation; withdraw prune.
  - 40-player auto-fill with one healer per group; balance and "No healer yet".
  - Sync: 40 sign-ups in parts (each ≤255 bytes) reaching another client with roles and notes; roster parts; a roster before its activity parked then applied; forged, older and junk rosters; a secret sender; wire joins (tentative/note/clear); an alpha.35 peer's update keeps the a36 fields.
  - Invite all: nothing without a press; targets; one at a time; party waits for a join, converts once, finishes at 39; no loop when conversion is unavailable; a 5-player plan never converts; stop; leader only; organizer/officer only; a refused invite is counted, not retried.
  - UI: the roster panel is lazy (40 slots / 8 groups, click-to-place, auto-fill, read-only for members); the sign-up dialog (class role preselected, tentative + note, back to going); the template picker fills the editor; the editor reads size, weekly and day/time; edit prefill/save/refusal; detail tools by role.
  - The game's dropdown menu is no longer used. The a36 code never opens native windows. Invites start only from the button.
- Version pins moved to 0.1.0-alpha.36. The a35 detail check now expects the organizer to see Change, never Withdraw. The sharing check's "newer peer" now reports alpha.37.
- qa/perf_audit.py is the same as alpha.35:
  - login: After 3.
  - closed/min: Refresh 0, CreateFrame 0, After 0, OnUpdate 0.
  - open: Refresh 61/min, capped.
  - reclose: no leftover refresh.
- Previews come from the real frame tree. They are saved at mockups/gg-0.1.0-alpha.36-{roster-raid,roster-party,roster-view,signup,templates,editor-template,detail-tools,activities-a36,whatsnew,home,calendar-detail}.png. The raiders' classes in the roster previews are preview-only data; in game they come from the guild roster. The renderer does not draw typed edit-box text or the real class crests.

## In-game (not yet run)

- Roster: open Roster on a 5-player and a 40-player activity. Click and drag into slots, swap, bench, Auto-fill, Clear. A second Guild Gate user sees the same groups a few seconds later, read-only unless they're the organizer or an officer.
- Drag and drop: `GetMouseFoci` (or `GetMouseFocus`) on Forever finds the slot under the cursor.
- Invite all, solo with guildmates online: the first invite goes out at once, the rest a moment apart. After the first person joins, the party becomes a raid and invites continue. Check that `C_PartyInfo.ConvertToRaid` or `ConvertToRaid` exists on Forever. Stop invites works. Offline players are skipped.
- Sign-up dialog: role preselected for your class; tentative and note show for others; full activity → waitlist; when a seat frees up, you get "You're in".
- Templates: pick Molten Core → 40, Lv 60, 4/10/26; Save as template; Remove.
- Edit the time as organizer: signed-up guildmates get the chat notice. Cancel: they get the cancel notice.
- Weekly: tick Repeat every week; 3 h after the start, log in → next week's copy appears once, same time of day.
- 40 sign-ups: on a second client, all 40 names show with roles and notes.

## 0.1.0-alpha.35 — November 14, 2026 (Pacific)

Static checks cannot replace in-game checks. This build was not installed and not uploaded from the build machine.

- luacheck 38/38. These TOC files are new:
  - Core\Time.lua
  - Core\GameCalendar.lua
  - UI\Calendar.lua
  - UI\Alert.lua
- qa/harness.py PASS (384 checks), with 49 new a35 checks: civil dates, parsing, local-time display across zones and clock skew, startAt on the wire (long note, older peer, clear, junk, secret), the editor read-back and post, the Calendar week/month/detail/sign-up, the game calendar (hidden when missing, press + confirm only, realm date/time, refusals), and nudges (no timer when nothing is scheduled, one timer for the next nudge, chat + alert + sound once, stale skipped, settings, DST-safe days, a cancellable fallback timer on clients without C_Timer.NewTimer). Version pins moved to 0.1.0-alpha.35; the tools check now expects 8 pages (7 for a member).
- qa/perf_audit.py:
  - closed/min: Refresh 0, CreateFrame 0, After 0, OnUpdate 0.
  - login: one more deferred After (the reminders start, 6 s in).
  - reclose: no leftover refresh.
- Renderer fix: qa/render_frames.py now resolves anchors to UIParent itself (it used to treat a UIParent anchor as a zero-size centre point), so the top-of-screen alert previews in the right place.
- Previews come from the real frame tree. They are saved at mockups/gg-0.1.0-alpha.35-{calendar-week,calendar-month,calendar-detail,calendar-detail-game,calendar-editor,nudge-alert,settings-nudges,whatsnew,home,activities,tools}.png. The renderer does not draw typed edit-box text, so the editor preview shows the empty boxes with the live time line.

## In-game (not yet run)

- Calendar tab: this week, today lit, activities in your local time; Month toggle; click an activity for details and Sign Up / Withdraw.
- Two players in different time zones (or one with the computer clock zone changed): the same activity shows on each player's own local day and time.
- 24h clock: with the game's 24-hour clock option on, times read 20:00.
- `GetServerTime` exists on Forever and matches the realm; if the computer clock is a few minutes off, the times still read right.
- Game calendar: does Forever expose `C_Calendar.CreateGuildSignUpEvent` / `CreateGuildAnnouncementEvent`, `EventSetDate`, `EventSetTime`, `AddEvent`, and `C_DateAndTime.GetCurrentCalendarTime`? If yes, "Add to game calendar" shows for a guild master / officer, the confirm shows realm and local time, and the event lands at the right realm time. If not, the button is not there.
- Nudges: sign up for an activity 20 minutes out. At 15 minutes: one chat line, the "Starting soon" alert near the top of the screen (gone after ~7 s) and the raid-warning sound. At the start: "Starting now". Each once. Turning the options off in Settings stops each part.
- `/reload` after a nudge time has passed (more than 5 minutes): no stale nudge.

---

# Verification ledger — Guild Gate 0.1.0-alpha.34

Build: 0.1.0-alpha.34. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.34 — November 14, 2026 (Pacific)

Static checks cannot replace in-game checks. This build was not installed and not uploaded from the build machine.

- luacheck 34/34. These TOC files are new:
  - Core\SyncCheck.lua
  - UI\SelfCheck.lua
  - UI\Checks.lua
- qa/harness.py PASS, with 39 new a34 checks (listed in the CHANGELOG). All earlier version pins were moved to 0.1.0-alpha.34.
- qa/perf_audit.py:
  - closed/min: Refresh 0, CreateFrame 0, After 0, OnUpdate 0.
  - reclose: no leftover refresh.
- The open-window refresh cap is unchanged.
- Previews come from the real frame tree (qa/render_frames.py). They are saved at mockups/gg-0.1.0-alpha.34-{check-pass,check-alone,check-running,tools,tools-member,whatsnew,settings-lower}.png.

## In-game (not yet run)

- Two-player test (needs two characters in one guild, both on alpha.34). `/gg check` on one should:
  - show the other as Confirmed with version 0.1.0-alpha.34;
  - end with PASS.
- Then repeat the test from the other side.
- Whether Forever echoes your own GUILD addon message back to you. This drives the "Delivered" line, and "Not yet" is a valid result.
- What SendAddonMessage returns on Forever (nil/true/0, or an enum), and whether a busy result (3/8) is ever seen.
- Whether the 1 msg/s, 800 B/s pace is comfortable on Forever. Watch for "addon message throttled" chat spam.
- Run `/gg tools` at a real guild master, officer and member rank. It should pass at each, with:
  - the Officer tab hidden for members;
  - Allowed / Not allowed matching the guild's rank settings.
- What's new should appear once after updating from alpha.33, and not again on the next open.

---

# Verification ledger — Guild Gate 0.1.0-alpha.33

Build: 0.1.0-alpha.33. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.33 — November 14, 2026 (Pacific)

Week 2 update: native look, welcome tour, spoiler-free story mode.

- luacheck 31/31 files (new: Core/Story.lua, UI/Walkthrough.lua).
- harness: 290 checks, 0 failures. New a33 checks: tour not built at login; tour opens on first Show at step 1; steps clamp; helper-addon check returns booleans with no API present and tells loaded / installed-but-off / missing without loading anything; Skip/Done marks seen and the tour does not reopen; Restore personal settings keeps "seen"; reopen on demand; Story.Mask hides / shows / handles unclosed + uppercase / strips stray close tags / returns "" for nil, number and secret; story mode defaults on and toggling dispatches GW_STORY; a selected VirtualList row shows the native glow plus both gilt rules and an unselected row does not; UI-QuestTitleHighlight is requested; font sizes are whole pixels.
- perf_audit (same protocol as alpha.32): login 1 frame / 0 textures / 0 font strings; closed minute Refresh 0, CreateFrame 0, SetText 0, OnUpdate 0, After 0, Ingest 0; open minute Refresh 61 (1/s cap), ShowTab 1, CreateFrame 0; reclosed minute 0 work. Identical to alpha.32.
- Previews from the real frame tree (qa/render_frames.py: real anchors, Media TGAs, LITA fonts; client-only art such as the guild emblem and class-crest sheet is a stand-in): mockups/gg-0.1.0-alpha.33-{home,walkthrough,walkthrough-addons,walkthrough-story,settings,settings-lower,members,activities}.png.
- Not verified in the live client: hover states (the renderer draws no HIGHLIGHT layer), the exact look of UI-QuestTitleHighlight on Forever, and the button/pill art bleed at every text scale.

## 0.1.0-alpha.32 — November 13, 2026 (Pacific)

Performance pass on top of alpha.31, after Scott reported the game still lagging badly with GG a31 + QG beta.30 + RareScanner + QuestieDB + TomTom + Bagnon (WoW at 3.7 GB RAM, heavy CPU minutes after launch). Every a31 visual is intact (frameless glyphs, 12pt / 10pt outlined gold labels, FitLabel, FACE_Y, (1, −1) press). Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log). Every a30 secret-value guard is intact. The outer Questing Gate frame (and every Media TGA) is unchanged from alpha.31. This build was not installed from the build machine. QG was not edited.

A `qa/perf_audit.py` simulated minute against the a31 code, with a real clock (not the harness's immediate After), measured:

- Login: 307 frames, 1370 textures, 229 font strings, 2942 SetPoint — the full shell including Home, Members, Settings, Activities, Requests, Chronicle and Officer, built at PLAYER_LOGIN and then hidden.
- Window closed: Refresh 0, CreateFrame 0, SetText 0, OnUpdate 0, SetOverride 0. After 240 (0.15s debounce on 240 GUILD_ROSTER_UPDATE, only to see IsShown is false). Invalidate 479, IngestNative 12, RequestRoster 6 (PLAYER_GUILD_UPDATE, 1.5s throttle), RequestSnapshot 6, bind already-set 120, ApplyMessage 120, CHAT_MSG_ADDON handlers 1320 (foreign prefixes return at the compare). FRIENDLIST not registered.
- Window open: Refresh 248, ShowTab 249, RefreshEmblems 496, SetText 11,958, SetPoint 17,174, Members.All 498, CreateFrame 3. That is a full UI rebuild at about 4 Hz, driven by other addons' GuildRoster calls passing a 0.15s debounce that did not cap the rate. This is the meaningful Guild Gate hotspot.

Fixes applied, then the same minute re-run with a fair protocol (login; one-time Show+Hide to allocate; then closed / open / reclose minutes):

- Login: 1 frame (the event frame), 0 textures, 0 font strings — the shell is not built. First Show costs 309 frames, 1376 textures, 238 font strings, once.
- Window closed: Refresh 0, CreateFrame 0, SetText 0, OnUpdate 0, After 0, IngestNative 0. Invalidate 240 (once per roster event, no second pass). RequestRoster 6, RequestSnapshot 6, bind already-set 120, ApplyMessage 120. Same cheap CHAT_MSG_ADDON filter.
- Window open: Refresh 61 (was 248), ShowTab 1 (was 249 — only the Show itself), RefreshEmblems 61 (was 496), SetText 125 (was 11,958), SetPoint 3,783 (was 17,174), Members.All 124 (was 498), CreateFrame 0 (was 3). After 60 (the 1.0s trailing coalescer).
- Closed again after being open: Refresh 0, CreateFrame 0, SetText 0, OnUpdate 0 — no leftover work.
- SavedVariables: 1,176 characters at login, 1,588 after a minute of 17 unique peers. Chronicle is still capped at 200. `pruneSeen` now runs (SeenCount 120 in a 60s window, all still inside the 120s TTL). Peers older than 24 hours are dropped. sentLog is a 32-entry ring. The user's ~100 KB GuildWaystation.lua is a modest saved-store, not an unbounded per-frame write; WoW only flushes it at logout.

- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests, the alpha.30 secret-value tests, the alpha.31 visual/token tests, and new alpha.32 per-minute counters. Not installed from the build machine. Not uploaded. Sealed Friday, November 13, 2026 (America/Los_Angeles).

---

# Verification ledger — Guild Gate 0.1.0-alpha.31

Build: 0.1.0-alpha.31. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.31 — November 13, 2026 (Pacific)

Frameless-icon and QG-beta.30 label-fix pass on top of alpha.30. Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log) — `Core/Addon.lua` and `Core/Compatibility.lua` retain the a30 secret-value guards and a26 perf regions. The outer Questing Gate frame (and every non-icon Media TGA, including `glow_pill` and `glow_soft`) is unchanged from alpha.30. This build was not installed from the build machine. QG was not edited.

A box restart around 2:33 PM PT (America/Los_Angeles) dropped `/workspace/wow-addon-gw/dist/` (every zip, including the first a31 pack) and reverted version strings, README, CHANGELOG, the verification ledger, harness pins and a31 tests, `qa/render_alpha31.py`, and the 1× Home / nav previews. The a31 Lua (Theme styles and ApplyStyle OUTLINE, Lita.Button FitLabel / gold / FACE_Y, FilterPill 10pt, IconNav, frameless C.IconButton, JewelCard title layering) and the frameless Media/Icons TGAs, plus `qa/process_icons_31.py` and `mockups/gg31-wip/` icon contact sheets, survived. The 5-arg SetPoint FACE_Y form (needed so the mock GetPoint returns y = 1) was re-applied. The missing pieces were redone; luacheck and the harness were re-run; the 1× Home preview was regenerated.

- Scott's rule: icons must never sit in boxes or frames. Every GG icon (nav, card headers, buttons, activity rows, pager) is a frameless painted glyph: punched and sharpened subject, crisp 2px #000000 outline, soft #000000 drop shadow, subtle gold glow, fully transparent corners. Encoding is uncompressed 32-bit BGRA, bottom-left, TRUEVISION footer, 65580 bytes. `C.IconButton` (accept/deny) is the glyph alone, with a (1, −1) pressed offset.
- Button, pill, tab and header-plaque labels follow QG 2.0.0-beta.30: native-sized 12pt gold (pills 10pt) with a thin #000000 OUTLINE, a single (1, −1) #000000 shadow (no blurry double-emboss from a copied GameFontNormal shadow), each control grown to fit its label inside the 3D cap and never shrunk below the caller's width, optically centred on the face (FACE_Y = 1) with a (1, −1) pressed offset.
- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests, the alpha.30 secret-value tests, and five new alpha.31 tests (version pin; button/nav/section 12pt OUTLINE and pill 10pt OUTLINE; Lita.Button FitLabel grows, gold, FACE_Y = 1; FilterPill FittedWidth; no seterrorhandler hook). Sealed Friday, November 13, 2026, after the 2:33 PM PT restart (America/Los_Angeles). Not installed from the build machine. Not uploaded. Home preview at true 1×: `/workspace/wow-addon-gw/mockups/gg-0.1.0-alpha.31-home.png`.

---

# Verification ledger — Guild Gate 0.1.0-alpha.30

Build: 0.1.0-alpha.30. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.30 — November 13, 2026 (Pacific)

Forever secret-value fix on top of alpha.29. Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log) — those regions of `Core/Compatibility.lua` and all of `Core/Addon.lua` remain byte-identical to the sealed alpha.29 zip. The outer Questing Gate frame is bit-identical to alpha.29/28/27/26. This build was not installed from the build machine. QG was not edited.

- Root cause: `Compat.Plain` only checked `issecret`, which Forever 1.60.1 does not have. The live API is `issecretvalue`. The guard was a no-op; compares, `#`, table keys and matches on roster names, notes, MOTD, zone, chat sender and tooltip text would throw.
- There was no global `seterrorhandler` hook, and none was added.
- `Compat.IsSecret` uses `issecretvalue`, then `canaccessvalue`, then a pcall on `==`. Secrets are skipped (or passed to a widget via pcall).
- `GetMember` Plains the name *before* `== ""`. `GetGuildInfoText` no longer returns `Plain(a) or a` (which leaked the secret). Roster sort/search, `NamesEqual`, whispers, ClassColor, Storage keys, Sync sender/payload, `Theme.AsText` and `Layout.FirstNonEmptyLine` are guarded.
- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests and eleven new secret-value tests (issecretvalue present, issecret absent; Plain/Safe* skip secrets; GetMember skips a secret roster name; Query/Ranks do not throw; secret MOTD, guild name, zone, guild-info, AsText, FirstNonEmptyLine, OpenWhisper, ClassColor, Sync sender/payload; canaccessvalue fallback; no seterrorhandler hook). Sealed Friday, November 13, 2026, 1:54 PM PT (America/Los_Angeles). Not installed from the build machine. Not uploaded.

---

# Verification ledger — Guild Gate 0.1.0-alpha.29

Build: 0.1.0-alpha.29. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.29 — November 13, 2026 (Pacific)

Client-fidelity fix on top of alpha.28, after a fresh-start in-game screenshot. Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log) — `Core/Compatibility.lua` and `Core/Addon.lua` remain byte-identical to the sealed alpha.26 (and alpha.28) zip. The outer Questing Gate frame is bit-identical to alpha.28/27/26. This build was not installed from the build machine. QG was not edited.

- Root cause (titles): `JewelCard` FontString and header icon were on the parent card; `HeaderStrip` is a child Frame and painted over them. Titles and icons are now parented to the strip, OVERLAY, above the plaque.
- Root cause (blank nav icons): not TGA encoding or a path/SetTexture miss. The 128px 3D icons used an opaque black well (mean luma ~27). Rebuilt with a transparent well, thin bright gold rim, lifted gold highlights; nav display size 24px. Written uncompressed 32-bit BGRA, bottom-left, 8-bit alpha, TRUEVISION footer — same format as the working outer frame.
- TGA audit: all 73 shipped TGAs were already that format, including the sheets that "failed to show." Encoding was not the defect. Glow sheets left as-is. Outer frame bytes unchanged.
- Close and help: 32×32 (were 22), Layout `fw-108`/`fw-68` at y=14, 36px right margin clear of the TR gem, no plaque overlap.
- Banner "plain square": live guild tabard in `CreateGuildEmblem`, not a missing TGA. Preview no longer treats a decorative lion flag as the in-game widget.
- QG.INSET contract unchanged. QG does not need to re-encode ported sheets for the client to read them.
- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests and "layout no overlap or text overflow" (32px close/help clear of the plaque and of each other). Sealed Friday, November 13, 2026, 1:35 PM PT (America/Los_Angeles). Not installed from the build machine. Not uploaded.

---

# Verification ledger — Guild Gate 0.1.0-alpha.28

Build: 0.1.0-alpha.28. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.28 — November 13, 2026 (Pacific)

Colour pass on top of alpha.27. Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log) — `Core/Compatibility.lua` and `Core/Addon.lua` remain byte-identical to the sealed alpha.26 zip. The outer Questing Gate frame is bit-identical to alpha.27 (and to alpha.26). This build was not installed from the build machine. QG was not edited.

- `close.tga` / `help.tga`: rebuilt from the high-res sculpted discs, gold-graded to warm burnished gold-bronze with a top-left specular and a bright gold glyph; pressed is darker gold.
- `inset.tga`: warmer metallic bronze-gold on corners and rails; weathered, recessed, moderate shine; ruby kept; inward shadow still #000000.
- `inset_silver.tga`: bright metallic silver (cool highlights), not brown pewter; sapphire kept.
- `btn_black.tga`: glossy #000000 lacquer face, gold bevel trim, tight gold studio highlight; pressed is a darker well.
- Other UI chrome (scroll arrows, scrollbar, tab plate, pills, header, divider, well, input, glyphs, gloss): remaining low-chroma mid-tones gold-graded. Photographic thumbs and the outer frame were left alone. Black is exactly #000000.
- QG.INSET contract unchanged from alpha.27 (same file names, same dimensions and caps).
- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests. Sealed Friday, November 13, 2026, 1:02 PM PT (America/Los_Angeles). Not installed from the build machine.

---

# Verification ledger — Guild Gate 0.1.0-alpha.27

Build: 0.1.0-alpha.27. Harness: `/workspace/wow-addon-gw/qa/`.

## 0.1.0-alpha.27 — November 13, 2026 (Pacific)

Held art pass on top of the alpha.26 performance fix. Every a26 guard is intact (`applyingOverride`, `heldJ`, `already-set` early exit, 1.5s GuildRoster throttle, hidden-window refresh skip, latest-only apply log). The outer Questing Gate frame is bit-identical to alpha.26. This build was not installed from the build machine.

- Inner frames: original 256×256 weathered dark-bronze nine-slice (`inset.tga`, cap 96, displayed at 32px, or 20px on short frames) with a two-step bevel, a stronger #000000 inward cast shadow, and chunky sculpted Celtic-knot corners with a recessed ruby. `inset_silver.tga` is the same structure in warm pewter with a sapphire. `panel_fill.tga` is the existing dark leather. `panel_header.tga`, `gold_divider.tga` and `panel_well.tga` are in the same metal.
- HD 3D icons: 128×128 TGAs in `Media/Icons/`, beveled dark-bronze frame (the MOTD quill is unframed). Sharpened for 16–24px.
- 3D widgets: `btn_*` / `btn_glow_*` (raised leather, pressed well, jewel-tinted faces), `close.tga` and `help.tga` (sculpted discs), `input.tga` (carved well), `pill.tga`, `tab_plate.tga`, `sb_track.tga`, `sb_thumb.tga`, `scroll.tga`. C.Button prefers Lita.Button; C.CloseButton and the shell help prefer the new discs; C.EditBox three-slices the input well; FilterPill uses the raised capsule; the MOTD card carries the quill.
- Lua: `Lita.NineSlice` uses sheet 256 and cap 96 for `inset` / `inset_silver`; `panel_well` stays 128. Sublevels still go through `GW.ClampSublevel` (−8..7). Black is exactly #000000. No grey, ivory or parchment.
- QG.INSET drop-in (this build does not edit QG): same file names, but inset/silver are 256×256 with a 96-texel cap — QG must use those constants. Widget sheets as listed in the CHANGELOG, including new `help.tga`, `pill.tga` and `tab_plate.tga`.
- Tests: luacheck 29/29. qa/harness.py PASS, including the alpha.26 J-override loop tests (SetOverrideBinding fires UPDATE_BINDINGS, 50 further events do not re-apply or grow the log, a real wipe still re-applies, JUMP is not stolen, PLAYER_REGEN_ENABLED applies a deferred override). This build was sealed Friday, November 13, 2026, 12:53 PM PT (America/Los_Angeles) and was not installed from the build machine.

---

# Verification ledger — Guild Gate 0.1.0-alpha.26

Date: Friday, November 13, 2026, 12:17 PM PT (America/Los_Angeles), for this seal.
Build: 0.1.0-alpha.26. Harness: `/workspace/wow-addon-gw/qa/`.

Static checks cannot replace in-game checks. Everything below that is not a syntax or harness result is **not yet verified on Forever**. The zip was not installed from this machine.

## What this build changes

A performance fix on top of sealed alpha.25 (already on CurseForge). The J-key SetOverrideBinding path was in a feedback loop with UPDATE_BINDINGS: each apply retriggered the event, and ScheduleGuildKeyRefresh ran the apply immediately plus two more delayed passes. The GuildWaystationDB.diag apply block grew with copies. The override now applies once at login and on PLAYER_REGEN_ENABLED if it was deferred; UPDATE_BINDINGS re-applies only when J is not already GUILDGATE_TOGGLE, with a re-entrancy guard; applyLog keeps only the latest entry (a bloated older log is trimmed on load). Roster requests are throttled (1.5s). GUILD_ROSTER_UPDATE already skipped a hidden window; PLAYER_GUILD_UPDATE, GUILD_MOTD and PLAYER_ENTERING_WORLD now do the same. Sync hello cooldown, Chronicle cap of 200, and pooled list rows were already in place and were left alone. ReportShowError no longer reprints the same red chat line on every pass.

The HD 3D icons, darker inner frames and 3D widgets started for this number are held for 0.1.0-alpha.27. This zip ships alpha.25's art unchanged. The outer QG frame is unchanged. Questing Gate was not edited.

## Checks

- luacheck 29/29. qa/harness.py PASS: version 0.1.0-alpha.26; the new loop tests (SetOverrideBinding fires UPDATE_BINDINGS, 50 further events do not re-apply or grow the log, a real wipe still re-applies, JUMP is not stolen, PLAYER_REGEN_ENABLED applies a deferred override); layout 1100×640; QG-rails chrome; Friends not stolen; J unbound SetOverrideBinding to GUILDGATE_TOGGLE; micro-button and /gg; ClampSublevel; diagnostics; Bindings.xml not in TOC; native guild window never opens; Activities/Requests/Chronicle/Officer tabs open; schema 2.
- Prior sealed zips 0.1.0-alpha.16 through 0.1.0-alpha.25 were not written or chmod'd. Hashes re-verified at this seal.
- Not installed.

## In-game (not yet run)

After install: J, Guild/Social and `/gg` should still open Guild Gate; the "AddOns experiencing a large number of errors" popup and the lag from the J-override loop should be gone; GuildWaystationDB.diag should show a single latest apply, not a long repeated block; the look should match alpha.25. The outer frame is unchanged.

---

# Verification ledger — Guild Gate 0.1.0-alpha.25

Date: Friday, November 13, 2026, late morning PT (America/Los_Angeles), for this seal.
Build: 0.1.0-alpha.25. Harness: `/workspace/wow-addon-gw/qa/`.

Static checks cannot replace in-game checks. Everything below that is not a syntax or harness result is **not yet verified on Forever**. The zip was not installed from this machine.

## What this build changes (visual)

- Inner-frame art is original Guild Gate work, not stock Blizzard: a 128×128 gold nine-slice (`inset.tga`, cap 24, displayed at 16px) with a raised 3-tone metal lip, cast-metal corner pieces (bezel and a tiny gem), inner #000000 falloff on the top and left, and a faint metallic highlight on the bottom and right. `inset_silver.tga` is the same structure in steel with a domed rivet.
- New sheets: `panel_fill.tga` (dark leather/stone grain), `panel_header.tga` (engraved dark-metal header plaque, gold-to-dark fading ends), `gold_divider.tga` (fading gold rule), `panel_well.tga` (recessed well without the chunky gold lip).
- `Lita.PaintInset` uses the new sheet, leather fill, and 16px corners (12px on short frames such as tooltips). `Lita.PaintWell` / `Lita.Well` for picture slots and list trays. `Lita.HeaderStrip` on titled JewelCards (the Home banner, which has no title, hides the plaque). `Lita.GoldDivider` on SectionBar, EmptyState, editors, and the invite pop-up, and between rows inside Home cards.
- ActivityCard thumbs and VirtualList trays are wells, not a second gold inset, so gold frames are not stacked inside gold frames. Members detail padding and Settings scrollbars sit inside the 16px lip. Outer `Lita.Decorate` geometry and art are unchanged.
- New Activity editor: Date, Time, and Capacity (0 = no limit), each labeled above its own box, evenly spaced. Date and Time join into the existing `when` string on Post. Title sits below the gold divider, not on it. The same title-versus-rule overlap is fixed in the Requests editor.
- Questing Gate still has the older 64×64 `QuestingGate/media/inset.tga` and `inset_silver.tga` (used by `QG:LitaInset`). Those were the shared files through GG alpha.24. This build does not edit QG.

## Static verification (this seal)

- luacheck 29/29. qa/harness.py PASS: version 0.1.0-alpha.25; layout 1100×640; QG-rails chrome; Friends not stolen; J unbound SetOverrideBinding to GUILDGATE_TOGGLE; micro-button and /gg; ClampSublevel; diagnostics; Bindings.xml not in TOC; native guild window never opens; Activities/Requests/Chronicle/Officer tabs open; schema 2.
- Prior sealed zips 0.1.0-alpha.16 through 0.1.0-alpha.24 were not modified and were not chmod'd. Outer-frame media hashes match alpha.24.

## Preview paths

Under `/workspace/wow-addon-gw/mockups/`: `gg-0.1.0-alpha.25-home.png` (full Home), `gg-alpha.25-home-vs-alpha.23.png` (side-by-side against alpha.23), `gg-alpha.25-crop-home-card.png` (Guild Message card), `gg-alpha.25-crop-home-card-corner.png` (close-up of the lip, corner piece, and header), `gg-alpha.25-crop-card-vs-alpha.23.png`, `gg-alpha.25-crop-activities-editor.png` (New Activity editor after the Date / Time / Capacity fix), `gg-alpha.25-crop-editor-datetime.png` (that row close-up).

## In-game (not yet run)

After install: J, Guild/Social and `/gg` should still open Guild Gate; inner panels should read as recessed metal wells with corner pieces and engraved headers; the New Activity editor should show three clear labeled columns; the outer frame is unchanged.

---

# Verification ledger — Guild Gate 0.1.0-alpha.24

Date: Friday, November 13, 2026, late morning PT (America/Los_Angeles), for this seal.
Build: 0.1.0-alpha.24. Harness: `/workspace/wow-addon-gw/qa/`.

Static checks cannot replace in-game checks. Everything below that is not a syntax or harness result is **not yet verified on Forever**. The zip was not installed from this machine.

## What this build changes (visual)

- Designed empty states (gold title, gold rule, wrapped white body) on Activities, Requests, Chronicle (centred in the list inset) and Officer-without-permissions.
- Tooltips: `Lita.PaintInset` gold nine-slice over #000000 dark stone; height measured from the wrapped string. No plum PanelFill, no MetallicChrome, no parchment GameTooltip.
- VirtualList and Settings scrollbars (and the Lita.ScrollBar fallback) sit at -8/-6 horizontally and 14px vertically, inside the 12px gold trim.
- IconNav hover (quiet dark plate + goldBright label) and selected plate. FilterPill selected gold underline, hover, and natural label width (pills wrap in the Requests editor instead of truncating).
- Activities and Requests editors: 360px tall, heading at 20px, gold rule, buttons at 20px. Role menu 130×148 so the inset does not cover the buttons.
- Request card titles stretch to the Offer button (no fixed 420px). Chronicle bodies wrap to two lines (row height 48); timestamp column 260px.
- Invite pop-up title is `L.GUILD_INVITE` ("Invite to Guild"), not `L.TIP_INVITE`. Help text, 340×180, 20px pad.
- Outer frame, J / micro-button / `/gg`, ClampSublevel, diagnostics, schema 2: unchanged.

## Static verification (this seal)

- luacheck 29/29. qa/harness.py PASS: version 0.1.0-alpha.24; layout 1100×640; QG-rails chrome; Friends not stolen; J unbound SetOverrideBinding to GUILDGATE_TOGGLE; micro-button and /gg; ClampSublevel; diagnostics; Bindings.xml not in TOC; native guild window never opens; Activities/Requests/Chronicle/Officer tabs open; schema 2.
- Prior sealed zips 0.1.0-alpha.16 through 0.1.0-alpha.23 were not modified and were not chmod'd.

## Preview paths

Under `/workspace/wow-addon-gw/mockups/`: `gg-alpha.24-*-before-after.png` for activities-empty, activities-editor, requests-empty, requests-editor, chronicle, officer-denied, officer, settings, invite, tooltip. Crops: `gg-alpha.24-crop-invite.png`, `gg-alpha.24-crop-tooltip.png`, `gg-alpha.24-crop-chronicle-empty.png`, `gg-alpha.24-crop-scrollbar.png`, `gg-alpha.24-crop-activities-empty.png`, `gg-alpha.24-crop-activities-editor.png`, `gg-alpha.24-crop-settings-scrollbar.png`, `gg-alpha.24-crop-officer-denied.png`.

## In-game (not yet run)

After install at 12:00 PM PT: J, Guild/Social and `/gg` should still open Guild Gate; the quieter tabs should show the empty states, tooltips, scrollbars and invite title described above; outer frame unchanged.

---

# Verification ledger — Guild Gate 0.1.0-alpha.23

Date: Friday, November 13, 2026, late morning PT (America/Los_Angeles), for this seal.
Build: 0.1.0-alpha.23. Harness: `/workspace/wow-addon-gw/qa/`.

Static checks cannot replace in-game checks. Everything below that is not a syntax or harness result is **not yet verified on Forever**. The zip was sealed so Scott can install it when the game comes up at 12:00 PM PT; it was not installed from this machine.

## What this build changes (visual)

- Inner borders: one gold 12px nine-slice (`Media/inset.tga`), the same sheet Questing Gate's L-window insets use, on every inset panel, card, list frame, tab panel and editor. `#000000` underlay + DialogBox-Background stone, inset 3px. No gloss. No GoldBevel stacked on a panel that already has an inset.
- Theme.ApplyInset, Lita.Inset, JewelCard, VirtualList, ActivityCard, Members detail, Requests rows, Settings viewport, and the activity/request/invite editors all go through `Lita.PaintInset`. Safe to call twice (no double paint).
- Content padded 14px so it sits inside the 12px corners. Section dividers are a gold hairline, never grey.
- Outer frame (Lita.Decorate) is unchanged from 0.1.0-alpha.19 / QG 2.0.0-beta.19. Native guild window is still never opened. Native windows are not reskinned. Art and layout stay original (not stock Blizzard tooltip/dialog frames dropped onto cards).
- Alpha.22 behaviour kept: ClampSublevel -8..7, SetOverrideBinding J, xpcall show-path diagnostics, GuildWaystationDB.diag.

## Static verification (this seal)

- luacheck 29/29 (all TOC Lua files). qa/harness.py PASS: namespace and version 0.1.0-alpha.23; layout 1100×640 with no overlap; chrome is QG-rails (edge_top/bottom/left/right, jewel corners, bottom gem, QG plaque, top-center crest, deco scale 0.5); hanging tabard crest kept; Friends/Who/Raid not stolen; J unbound uses SetOverrideBinding to GUILDGATE_TOGGLE (no SetBinding); micro-button and /gg open Guild Gate; ClampSublevel and ShowNow; GuildWaystationDB.diag; Bindings.xml not listed in TOC; native guild window never opens. Schema still 2.
- Prior sealed zips 0.1.0-alpha.16 through 0.1.0-alpha.22 were not modified and were not chmod'd.

## Preview paths (before / after)

- Full Home: `/workspace/wow-addon-gw/mockups/gg-alpha.23-home-before-after.png`
- Full Members: `/workspace/wow-addon-gw/mockups/gg-alpha.23-members-before-after.png`
- Full Activities: `/workspace/wow-addon-gw/mockups/gg-alpha.23-activities-before-after.png`
- Inner-border crops: `gg-alpha.23-crop-home-card-corner.png`, `gg-alpha.23-crop-home-card-gap.png`, `gg-alpha.23-crop-home-banner-join.png`, `gg-alpha.23-crop-members-list-corner.png`, `gg-alpha.23-crop-members-detail-corner.png`, `gg-alpha.23-crop-activities-card.png`, `gg-alpha.23-crop-activities-corner.png` in the same folder.

## In-game (not yet run)

Scott's game is down until 12:00 PM PT. After install: J, Guild/Social micro-button and `/gg` should still open Guild Gate; inner borders should be one clean gold inset, aligned, no doubled lines; outer frame unchanged.

---

# Verification ledger — Guild Gate 0.1.0-alpha.22

Date: Friday, November 13, 2026, morning PT (America/Los_Angeles), for this seal.
Build: 0.1.0-alpha.22. Harness: `/workspace/wow-addon-gw/qa/`.

Static checks cannot replace in-game checks. Everything below that is not a syntax or harness result is **not yet verified on Forever**.

**SavedVariables keys to read after Scott `/reload`s and presses J or `/gg`:** in `WTF/Account/<account>/SavedVariables/GuildWaystation.lua`, the account table `GuildWaystationDB.diag`:

- `GuildWaystationDB.diag.lastError` — `{ time, unix, where, error, stack }` if a show/apply path threw. This is the first thing to look at if the window still does not open.
- `GuildWaystationDB.diag.lastErrorText` — the error string alone.
- `GuildWaystationDB.diag.lastApply` — last override apply: `time`, `build` (GetBuildInfo), `inCombat`, `inCombatLockdown`, `actionJBefore`, `actionJBeforeOverride`, `actionJAfter`, `actionJAfterOverride`, `bindingKeyGuildgate` (GetBindingKey("GUILDGATE_TOGGLE")), `overrideSet`, `method` (`SetOverrideBinding` or the click fallback), `error`, `stack`, `reason`, `events`.
- `GuildWaystationDB.diag.applyLog` — ring of the last 20 applies.
- `GuildWaystationDB.diag.lastToggle` — last time the toggle ran: `time`, `path` (`binding` / `click` / `slash` / `hook:*` / `micro:*`), `inCombat`, `shown`, `n`.
- `GuildWaystationDB.diag.toggleLog` — ring of the last 30 toggles.
- `GuildWaystationDB.diag.toggleCount` — how many times toggle ran.
- `GuildWaystationDB.diag.toggleByPath` — counts by path (`binding`, `slash`, `click`, …).
- `GuildWaystationDB.diag.eventsFired` — counts of `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD`, `UPDATE_BINDINGS`.
- `GuildWaystationDB.diag.lastEvent`, `lastEventTime`, `version`, `applyCount`.

| Build | Feature / scenario | Result | Limitation |
|---|---|---|---|
| 0.1.0-alpha.22 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.22 | Mock `CreateTexture(..., -9)` errors with "Sublevel must be between -8 and 7", matching the live client; `GW.ClampSublevel(-9) == -8`; `Shell.ShowNow` opens the window (the alpha.19 QG fill no longer uses a raw -9) | **Pass** | Mock. The live error message is the same wording QG beta.19 produced in-game. |
| 0.1.0-alpha.22 | J unbound uses `SetOverrideBinding(owner, true, "J", "GUILDGATE_TOGGLE")`; `SetBinding` is not called; a simulated J press opens Guild Gate (`path=binding`); `/gg` (GW.Toggle) opens and logs `slash` | **Pass** | Mock. |
| 0.1.0-alpha.22 | `GuildWaystationDB.diag.lastApply` records build, combat lockdown, GetBindingAction(J) before and after, GetBindingKey(GUILDGATE_TOGGLE), overrideSet, method; each toggle is logged; `ReportShowError` writes `lastError` + stack and a red chat line | **Pass** | Mock. Live values will come from Scott's SavedVariables file. |
| 0.1.0-alpha.22 | J bound to JUMP is not stolen; Friends / Who / Raid not stolen; SocialsMicroButton and GuildMicroButton still open Guild Gate; alpha.19 QG chrome checks still pass | **Pass** | Mock. |
| 0.1.0-alpha.21 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. Bindings.xml is not a Lua file and is not listed in the TOC. |
| 0.1.0-alpha.21 | Harness, previous scenarios, version `0.1.0-alpha.21`; frame 1100×640; alpha.19 QG chrome kept | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.21 | J unbound by default (`BINDINGS = {}`, matching Scott's 35-byte `bindings-cache.wtf`) is overridden, `SimulateOverrideKey("J")` opens Guild Gate (`path=override`), `SetBinding` is not called; `/gg diag` reports `GetBindingAction(J)` and `override J: active` | **Pass** | Mock. This is the live Forever default: J is not bound to a guild action (social is O). |
| 0.1.0-alpha.21 | `PLAYER_ENTERING_WORLD` and `UPDATE_BINDINGS` re-apply the unbound-J override after a clear | **Pass** | Mock. `C_Timer.After` runs immediately in the harness. |
| 0.1.0-alpha.21 | J bound only to `TOGGLESOCIAL` still opens Guild Gate; J bound to `JUMP` is not stolen; Friends / Who / Raid still not stolen; SocialsMicroButton and GuildMicroButton paths from alpha.20 still pass | **Pass** | Mock. |
| 0.1.0-alpha.21 | `Bindings.xml` ships with header `GUILDGATE` (not `QUESTINGGATE`) and binding "Toggle Guild Gate"; neither TOC lists the file (client auto-loads it once); Bootstrap defines `BINDING_HEADER_GUILDGATE` and `GuildWaystation_ToggleBinding` | **Pass** | File-level check. The Key Bindings UI itself is not in the mock. The FrameXML.log `QUESTINGGATE` "loaded more than once" line is Questing Gate's, not this addon's. |
| 0.1.0-alpha.20 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.20 | Harness, previous scenarios, version `0.1.0-alpha.20`; frame 1100×640; alpha.19 QG chrome kept (filigree rails, jewel corners, bottom gem, gold plaque "Guild Gate", top-center crest, hanging tabard, deco scale 0.5, chrome QG-rails) | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.20 | J bound to `TOGGLEGUILDTAB` is overridden and opens Guild Gate (`path=override`); override not applied in combat | **Pass** | Mock. Live Forever binding name for J is still the thing to confirm in-game with `/gg diag`. |
| 0.1.0-alpha.20 | J bound only to `TOGGLESOCIAL` is overridden and opens Guild Gate | **Pass** | Mock. |
| 0.1.0-alpha.20 | Bindings empty at first refresh; `PLAYER_ENTERING_WORLD` and `UPDATE_BINDINGS` re-apply the J override and a press opens Guild Gate | **Pass** | Mock. `C_Timer.After` runs immediately in the harness, so the delayed re-apply is not a real wait. |
| 0.1.0-alpha.20 | `GetBindingAction("J")` discovers `OPENSOCIAL` and overrides J; J bound to `JUMP` is not stolen | **Pass** | Mock. |
| 0.1.0-alpha.20 | `ToggleFriendsFrame()` with no tab opens Guild Gate; `ToggleFriendsFrame(1)` is not stolen; `ToggleFriendsFrame(3)` opens Guild Gate | **Pass** | Mock. This is the Forever J / `TOGGLESOCIAL` hook path. |
| 0.1.0-alpha.20 | `SocialsMicroButton` (Guild/Social bottom-bar button) opens Guild Gate even when Friends is the selected tab, path `micro:SocialsMicroButton`; `GuildMicroButton` same, path `micro:GuildMicroButton`; a late-created `GuildAndCommunitiesMicroButton` is hooked on `PLAYER_ENTERING_WORLD` | **Pass** | Mock. On the live client the native OnClick may also fire a Toggle*, which is debounce-guarded (After(0) holds until the next frame). |
| 0.1.0-alpha.20 | `FriendsMicroButton` does not steal the Friends tab; in combat J queues and Guild Gate opens when combat ends | **Pass** | Mock. |
| 0.1.0-alpha.20 | Fifteen old `GuildWaystation-backup-*` / `QuestingGate-backup-*` folders were in the live AddOns directory until 9:29 AM PT on November 13, 2026, and may have caused duplicate-addon load conflicts (open-then-close on one press). They were deleted. This build still makes the J and button paths robust on their own. | Noted | Observational; not a harness result. |
| 0.1.0-alpha.19 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.19 | Harness, previous scenarios, version `0.1.0-alpha.19`; frame 1100×640; title "Guild Gate"; QG filigree rails (edge_top/bottom/left/right); jewel corners and bottom gem; QG gold plaque (not a DialogBox header); top-center QG crest; hanging guild-tabard crest; deco scale 0.5; chrome is QG-rails, not DialogBox-Border; panel buttons still have a dim-gold disabled look; full native-guild replacement still always on | **Pass** | Mock, not the live client. The rail textures are the same files QG ships; live judgment is whether they sit on Forever the same way they do in QG. |
| 0.1.0-alpha.19 | Side-by-side preview of QG beta.19 L window vs GG alpha.19 Home (`mockups/qg-beta.19-vs-gg-alpha.19-home.png`) uses one shared painter with exact Art.lua geometry, so rails, gems, plaque and crest are the same size and pieces on both | **Pass** (visual check of the PNG) | A Python preview. In-game the interior fill is the client's DialogBox background (QG beta.19), which we cannot ship; the preview paints a warm dark-stone grain on #000000 instead. The QG map in the preview is a crop of the official beta.19 After window. |
| 0.1.0-alpha.19 | Frame art in Media/ (edge_*, corner_*, gem_bottom, plaque, crest, gloss) re-copied from Questing Gate 2.0.0-beta.19 media; byte-identical before and after | **Pass** | QG was only read, never edited. |
| 0.1.0-alpha.18 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.18 | Harness, previous scenarios, version `0.1.0-alpha.18`; frame 1100×640; title still "Guild Gate"; jewel corners and bottom gem still present; hanging crest still present; chrome is DialogBox (or gold-rim), not marble rails; panel buttons have a dim-gold disabled look | **Pass** | Mock, not the live client. DialogBox art was visible on Forever in alpha.4; this build's restyle must still be judged in-game. |
| 0.1.0-alpha.18 | Previews of Home, Members and Activities (`mockups/*-0.1.0-alpha.18.png`) show DialogBox chrome, gems, hanging crest, red/gold panel buttons, gold-edged nav (no purple), dark-stone insets, no ivory and no grey | **Pass** (visual critique of the preview PNGs) | A Python preview of the layout and a painted DialogBox-style border. In-game the border is the client's `UI-DialogBox-Border` texture, not the painted preview. Class icons in the preview are letter-discs; live uses the CharacterCreate sheet. The member portrait in the preview is a monogram; live uses SetPortraitTexture when a unit is available. |
| 0.1.0-alpha.18 | Prior alpha.17 scenarios (full native-guild replacement, no Original UI button, combat queue, Friends tab not stolen) and earlier harness scenarios | **Pass** | Same live-client caveats as alpha.17. |
| 0.1.0-alpha.17 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.17 | Harness, previous scenarios, version `0.1.0-alpha.17`; frame 1100×640; plaque still "Guild Gate"; LITA corner gems and bottom gem still present; no Original UI button in Settings or the layout | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.17 | Replacement is always on: `SetGuildKeyHookEnabled(false)` does not disable it; `OpenOriginal` and `/gg orig` open Guild Gate and leave the native GuildFrame hidden; a leftover bypass cannot show the native window | **Pass** | Mock. Live FrameXML paths and combat Hide restrictions must be judged in-game. |
| 0.1.0-alpha.17 | Direct `GuildFrame:Show()`, `CommunitiesFrame:Show()` and `ShowUIPanel(GuildFrame)` hide the native frame and open Guild Gate; a second `ToggleGuildFrame` still closes Guild Gate; the Friends non-guild tab is not stolen | **Pass** | Mock OnShow / Show hooks. A late-loaded CommunitiesFrame is retried on ADDON_LOADED, unverified on Forever. |
| 0.1.0-alpha.17 | Direct `GuildFrame:Show()` in combat does not Hide (protected); after `PLAYER_REGEN_ENABLED` the native frame is hidden and Guild Gate opens | **Pass** | Mock combat flag, not a live lockdown. |
| 0.1.0-alpha.17 | Prior alpha.16 scenarios (Guild Gate name, `/gg` slash, `/gw` alias, unchanged folder / SV / GWYS) and earlier harness scenarios | **Pass** | Same live-client caveats as alpha.16. |
| 0.1.0-alpha.16 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.16 | Harness, previous scenarios, version `0.1.0-alpha.16`; frame 1100×640; `GW.NAME` and the title plaque are "Guild Gate"; `/gg` is registered and `/gw` remains an alias | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.16 | A rendered preview of the LITA title plaque reads "Guild Gate" | **Pass** (visual check of the preview PNG) | A Python preview of the shipped plaque art and titling font, not a screenshot from Forever. |
| 0.1.0-alpha.16 | Folder, TOC filenames, SavedVariables names and the `GWYS` prefix are unchanged | **Pass** (source inspection) | By design, so existing saves and older-client sync keep working. |
| 0.1.0-alpha.16 | Prior alpha.15 scenarios (sign-up list, roles, offer withdraw, reminders, chronicle news) and earlier harness scenarios | **Pass** | Same live-client caveats as alpha.15. |
| 0.1.0-alpha.15 | Lua 5.1 syntax, all 29 TOC files | **Pass** (`luacheck 29/29`) | Not a runtime proof. |
| 0.1.0-alpha.15 | Harness, previous scenarios, version `0.1.0-alpha.15`; frame 1100×640; leftover window scale reset to 1 | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.15 | Layout.Validate OK at text scales 0.80, 1.00 and 1.30 (same early-harness check as alpha.14) | **Pass** | Estimates, not live Friz. Must be judged in-game at every text-size step. New Home and Chronicle controls are inside existing cards and were not added as Layout boxes. |
| 0.1.0-alpha.15 | Activity sign-up list names who joined; optional Tank/Healer/Damage role is stored and shown; roles travel in a trailing sync field so a bare name list still works for older peers; a signed-up player can change their role; capacity 0 shows the list; the activity card paints the list and N/capacity | **Pass** | Mock store and a harness-built card, not the live Activities page in Forever. Role menu click-feel is unverified. |
| 0.1.0-alpha.15 | A helper can withdraw their own offer; a different sender cannot; a U message on the guild channel removes the offer; the request author can approve a pending offer (the Home check/X path) | **Pass** | Simulated ApplyMessage, not the live guild channel. |
| 0.1.0-alpha.15 | Quiet reminders fire once per activity per calendar day and stay silent when the setting is off; interface sounds play only when the sound setting is on; the reminders setting is saved | **Pass** | Mock chat and PlaySound. Live login timing and the once-a-day stamp across a real /reload are unverified. |
| 0.1.0-alpha.15 | Chronicle imports labeled guild news, does not duplicate a second ingest, keeps addon entries in the guild SavedVariables bucket, and after Clear local can read game news again | **Pass** | Mock `GetGuildEventInfo`. Live Forever log shape, dates and event-type numbers are unverified; unknown shapes are skipped. |
| 0.1.0-alpha.15 | Prior alpha.14 scenarios (sync hardening, officer-only deletes, Members sort/filters/detail, roster refresh) and prior alpha.13 scenarios | **Pass** | Same live-client caveats as alpha.14. |
| 0.1.0-alpha.14 | Lua 5.1 syntax, all 28 TOC files | **Pass** (`luacheck 28/28`) | Not a runtime proof. |
| 0.1.0-alpha.14 | Harness, previous scenarios, version `0.1.0-alpha.14`; frame 1100×640; leftover window scale reset to 1 | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.14 | Layout.Validate OK at text scales 0.80, 1.00 and 1.30; Members Status and Home online columns stay inside their tables; new Online and rank filter boxes do not overlap or overflow | **Pass** | Estimates, not live Friz. Must be judged in-game at every text-size step. |
| 0.1.0-alpha.14 | Sync: duplicate messages are dups (no second Chronicle line); an older revision does not overwrite; a long description encodes to ≤255 bytes and still applies; a second snapshot request in the same moment is throttled; a late member's hello resends current activities | **Pass** | Simulated ApplyMessage and a mock send queue, not the live guild channel. Forever's actual addon-message cap is unverified. |
| 0.1.0-alpha.14 | Officer-only deletes: a regular member's remote cancel is refused; an officer's cancel and close are accepted; a forged close that puts the author's name in the body is refused | **Pass** | Officer detection for a remote sender uses roster rank 0 and `C_GuildInfo.GuildControlGetRankFlags` when that API exists. Live Forever rank-flag shape is unverified; if those flags cannot be read, only the guild master and the author are trusted from the wire. |
| 0.1.0-alpha.14 | Members: Online-only and rank filters are real controls; clicking a column header sorts; Members.Get finds by name and guid; the detail panel stays on the selected member and GUILD_ROSTER_UPDATE refreshes Online/Offline | **Pass** | Mock roster, not the live client. |
| 0.1.0-alpha.14 | Prior alpha.13 scenarios (text scale, J override, IsOfficer tab hide, tagline, Status inside the table, activities, requests, chronicle, sync, original UI bypass, combat queue) | **Pass** | Same live-client caveats as alpha.13. |
| 0.1.0-alpha.13 | Lua 5.1 syntax, all 28 TOC files | **Pass** (`luacheck 28/28`) | Not a runtime proof. |
| 0.1.0-alpha.13 | Harness, previous scenarios, version `0.1.0-alpha.13`; frame 1100×640; leftover window scale reset to 1 | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.13 | Layout.Validate OK at text scales 0.80, 1.00 and 1.30; Members Status and Home online columns stay inside their tables; "Offline", "Guild Master", "Traveler", "Hillsbrad Foothills" still fit at the default size | **Pass** | Estimates, not live Friz. Must be judged in-game at every text-size step. |
| 0.1.0-alpha.13 | Text size 1.30 enlarges fonts and is saved per account; repeated ApplyStyle does not compound; 1.00 restores the default; the window stays 1100×640 | **Pass** | Mock fonts, not live Friz. The homemade slider's drag feel is unverified on Forever. |
| 0.1.0-alpha.13 | Home tagline skips leading blank lines of guild-info text and shows the first non-empty line | **Pass** | Live GetGuildInfoText shape on Forever is unverified; request-and-refresh if the client fills the text late. |
| 0.1.0-alpha.13 | IsOfficer: MOTD and invite alone are not enough; CanViewOfficerNote and guild master are; the Officer tab and page are hidden for a non-officer and available again for a real officer | **Pass** | Live rank flags and officer-chat APIs on Forever are unverified. |
| 0.1.0-alpha.13 | J (TOGGLEGUILDTAB) is bound through SetOverrideBindingClick; pressing it opens GW and `/gw diag` records the override path; the override is not applied in combat | **Pass** | Live Forever binding name for J is unverified. The hooksecurefunc path is still installed as a fallback. |
| 0.1.0-alpha.13 | Prior alpha.12 scenarios (activities, requests, chronicle, sync, original UI bypass, combat queue) | **Pass** | Same live-client caveats as alpha.12. |

| 0.1.0-alpha.12 | Lua 5.1 syntax, all 28 TOC files | **Pass** (`luacheck 28/28`) | Not a runtime proof. |
| 0.1.0-alpha.12 | Harness, previous scenarios, version `0.1.0-alpha.12`; frame 1100×640; scale leftover reset to 1; Members columns fit Guild Master / Traveler / Hillsbrad Foothills / Offline; Activities, Requests, Chronicle and Officer are real pages | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.12 | Officer can create an activity; a peer Sign Up arrives over a simulated GUILD addon message; this player can Sign Up to a peer-created activity; Upcoming() lists both | **Pass** | Two real Forever clients have not yet exchanged messages. Addon-message APIs and the 255-byte cap are unverified on Forever. |
| 0.1.0-alpha.12 | Member can post a request; a peer offer is approved and denied; Chronicle records the events; a non-officer cannot post an activity | **Pass** | Same live-client caveat. |
| 0.1.0-alpha.12 | Layout.Report OK at 1100×640 with generous spacing, hanging crest still above the frame, in-window member detail, Original UI in Settings | **Pass** | Estimates, not live Friz. Must be judged in-game, including on a 1024×576-scaled UIParent (runtime clamp). |

| 0.1.0-alpha.11 | Lua 5.1 syntax, all 21 TOC files | **Pass** (`luacheck 21/21`) | Not a runtime proof. |
| 0.1.0-alpha.11 | Harness, previous scenarios, version `0.1.0-alpha.11`; frame 860×436; vertical nav; 2×2 Home cards and no Bank row; member detail inside the window; Original UI in Settings; hanging crest and Home header emblem still show live tabard or rosette fallback | **Pass** | Mock, not the live client. Forever tabard APIs and placeholder files are unverified in-game. |
| 0.1.0-alpha.11 | Layout: 860×436; hanging crest (10, −30, 88×114) breaks above the frame; vertical nav at x=20 starting y=92; host at (178, 66); Home banner + 2×2 cards; Members table + in-window detail; Activities pills + three cards; `Layout.Report` OK | **Pass** | Estimates, not live Friz. |
| 0.1.0-alpha.11 | Home, Members and Activities mockups (`mockups/*-0.1.0-alpha.11.png`) and side-by-side comparisons (`mockups/compare-*-alpha.11.png`) against Scott's approved collage. Example tabard is a gold lion rampant on crimson (public-domain heraldic lion, mockup only — not shipped in the addon). | Rendered, then self-critiqued | Honest leftovers: monogram portrait vs Scott's photoreal face (live uses SetPortraitTexture when a unit is available); QG LITA chrome vs Scott's slightly heavier gold ornament; live Activities/Requests cards stay empty until real data exists; in-game hanging crest may be a gold-rimmed rectangle (Forever has no reliable shield mask); mockup class icons are letter-discs, in-game uses the CharacterCreate sheet. |

| 0.1.0-alpha.10 | Lua 5.1 syntax, all 21 TOC files | **Pass** (`luacheck 21/21`) | Not a runtime proof. |
| 0.1.0-alpha.10 | Harness, previous scenarios, version `0.1.0-alpha.10`; hanging crest and Home header emblem exist, show live tabard when the fixture is available, and fall back to the rosette when it is not | **Pass** | Mock, not the live client. Forever tabard APIs and placeholder files are unverified in-game. |
| 0.1.0-alpha.10 | Layout: hanging crest (42, 16, 68×88) clear of plaque and gem; online count starts at x=120, right of the shield; Home banner 80 px with emblem, name, motto; MOTD still 56 px with 8-px gap; no overlap | **Pass** (`Layout.Report` OK) | Estimates, not live Friz. |
| 0.1.0-alpha.10 | Home and members mockups (`mockups/*-0.1.0-alpha.10.png`) show a gold lion on crimson (not the design-mockup tree) on the hanging shield, the medallion, and the Home banner; captions describe the live read | Rendered, then self-critiqued | Mockup hanging crest is a pointed gold shield; in-game `CreateGuildEmblem` hanging is a gold-rimmed rectangle (Forever has no reliable mask). Mockup class icons are hand-drawn; in-game uses the CharacterCreate sheet. Activities and settings were not re-rendered (unchanged from alpha.8 besides the new hanging crest, which those pages would show in-game). |


| 0.1.0-alpha.9 | Lua 5.1 syntax, all 21 TOC files | **Pass** (`luacheck 21/21`) | Not a runtime proof. |
| 0.1.0-alpha.9 | Harness, previous scenarios, version `0.1.0-alpha.9` | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.9 | Layout: 900×700; MOTD inset 56 px with 8-px gap to Online Members (list 220 px); close rect (fw-51, 25, 28×28); pop-out 320×650 at (fw+16, 40), fully outside; no overlap | **Pass** (`Layout.Report` OK) | Estimates, not live Friz. Must be judged in-game at default scale. |
| 0.1.0-alpha.9 | Close button SetPoint CENTER TOPRIGHT −37, −39, size 28 (Questing Gate placement) | **Pass** (code + harness layout) | Live gem clearance must be judged in-game. |
| 0.1.0-alpha.9 | Member pop-out `Lita.Decorate` at scale 0.36, no crest, plaque "Member"; spaced Rank/Zone/Status label/value rows; close 22 at CENTER TOPRIGHT −28, −30 | **Pass** (code + harness open/close, fully outside) | Live chrome at 0.36 and row rhythm must be judged in-game. The mockup evenly stretches rows to fill the 650-px panel; in-game leftover height sits in the notes host so long notes can wrap. |
| 0.1.0-alpha.9 | Home and members mockups (`mockups/*-0.1.0-alpha.9.png`) composite real QG media; MOTD gap gone; pop-out LITA chrome; close clear of gems | Rendered, then self-critiqued | Mockup class icons are hand-drawn stand-ins; in-game uses the client's CharacterCreate class sheet. Activities and settings were not re-rendered (unchanged from alpha.8). |



| 0.1.0-alpha.8 | Lua 5.1 syntax, all 21 TOC files (Lita.lua added) | **Pass** (`luacheck 21/21`) | Not a runtime proof. |
| 0.1.0-alpha.8 | Harness, previous scenarios, version `0.1.0-alpha.8` | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.8 | Layout: 900×700, no overlap, tabs inside as a purple bar row with full labels and no overlap, pop-out fully outside, settings viewport in host, Original UI in the header and clear of the plaque / close / pop-out | **Pass** | Estimates, not live Friz. Must be judged in-game at default scale. |
| 0.1.0-alpha.8 | Chrome is LITA (`Lita.Decorate`), `/gw diag` reports template LITA / painted lita-qg | **Pass** (harness) | Live Forever texture load of Media/*.tga must be judged in-game. |
| 0.1.0-alpha.8 | Member detail hidden until selected; opens on select; closes on leaving Members | **Pass** (harness) | Live Forever Show/Hide unverified. |
| 0.1.0-alpha.8 | Tabard apply when available; rosette fallback when missing or a question-mark placeholder | **Pass** (harness for apply/fallback) | Live GetGuildTabardFiles contents on Forever unverified; placeholder detection is in Lita.ApplyMedallion. |
| 0.1.0-alpha.8 | Mockups composite real QG media (corners, rails, plaque, crest, marble, band_purple, btn_black, inset, scroll, close, input, check) for home, members, activities, settings | Rendered at `mockups/*-0.1.0-alpha.8.png`, then self-critiqued | Mockup class icons are hand-drawn stand-ins; in-game uses the client's CharacterCreate class sheet. Mockup tabard is labeled example data; in-game uses the real tabard APIs. |


| 0.1.0-alpha.7 | Lua 5.1 syntax, all 20 TOC files | **Pass** (`luacheck 20/20`) | Not a runtime proof. |
| 0.1.0-alpha.7 | Harness, previous scenarios, version `0.1.0-alpha.7` | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.7 | Layout: no overlap, pop-out fully outside, settings viewport in host, Original UI clear of title/close/portrait/pop-out, no footer on the tabs | **Pass** | Estimates, not live Friz. Must be judged in-game. |
| 0.1.0-alpha.7 | Member detail hidden until selected; opens on select; closes on Home / Activities / Settings | **Pass** (harness) | Live Forever Show/Hide unverified. |
| 0.1.0-alpha.7 | `/gw diag` prints a Chrome: template/paint/tries line | **Pass** (harness, mock reports ButtonFrameTemplate because the mock accepts any template) | The live Forever branch is only known from Scott running `/gw diag` in game. Screenshots look like DialogBoxFallback. |

| 0.1.0-alpha.6 | Lua 5.1 syntax, all 20 TOC files | **Pass** (`luacheck 20/20`) | Not a runtime proof. |
| 0.1.0-alpha.6 | Harness load, previous scenarios, version `0.1.0-alpha.6` | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.6 | Layout test: no overlap, no text wider than its box, 640×512, tabs below the frame, Original UI not in the button row | **Pass** | Uses 6/8 px-per-character estimates, not live Friz metrics. Must be judged in-game at 1x. |
| 0.1.0-alpha.6 | Guild bank / calendar probe: missing, vault, and happy-path open | **Pass** (harness) | Live Forever APIs still unverified; the missing path matches Scott's in-game bank click. |
| 0.1.0-alpha.6 | Visible chrome fallback (DialogBox or gold rim) when templates are missing | Implemented; DialogBox art was visible on Forever in alpha.4 | Which of ButtonFrameTemplate / PortraitFrameTemplate Forever actually ships is only known in-game. |

| 0.1.0-alpha.5 | Lua 5.1 syntax, all 19 TOC files | **Pass** (`luacheck 19/19`) | Not a runtime proof. |
| 0.1.0-alpha.5 | Harness load and all previous scenarios, version `0.1.0-alpha.5` | **Pass** | Mock, not the live client. Visual chrome is not asserted. |
| 0.1.0-alpha.5 | ActivityThumb, HeaderArt, ActivityCard contracts | **Pass** (harness) | HeaderArt is still in Theme for the contract; Home no longer displays the castle. |
| 0.1.0-alpha.5 | Chrome matches FriendsFrame.xml / GuildFrame FrameXML (384×512, 4-piece native sizes, portrait 60×60 at 7,-6, title TOP 0,-18, close TOPRIGHT -30,-8, tabs BOTTOMLEFT 11,47) | Implemented against the 1.12 FrameXML extract; Forever's CASC was listed read-only (Interface is packed, not loose) | Must be judged in-game with the client's real BLPs. PortraitFrameTemplate / ButtonFrameTemplate were not found as loose FrameXML; the addon uses the 4-piece assembly FriendsFrame itself uses. |
| 0.1.0-alpha.5 | Mockups are a structural render, not extracted BLPs | Studio review, caption discloses this | Real textures were not extractable from CASC without writing to Scott's PC; no clearly-licensed public texture dump was used. |

| 0.1.0-alpha.4 | Lua 5.1 syntax, all 19 TOC files | **Pass** (`luacheck 19/19`) | Not a runtime proof. |
| 0.1.0-alpha.4 | Harness load and all previous alpha.2 / alpha.3 scenarios, version `0.1.0-alpha.4` | **Pass** | Mock, not the live client. Visual chrome is not asserted by the harness. |
| 0.1.0-alpha.4 | ActivityThumb mappings, HeaderArt, ActivityCard social thumb | **Pass** (harness) | ActivityCard is now a framed inset + UIPanelButton; the SetActivity contract is unchanged. |
| 0.1.0-alpha.4 | Visual mockups (Home DialogBox, Members list\|detail, Activities QuestLog-style) critiqued against FriendsFrame / GuildFrame / QuestLog and iterated | Studio review of Pillow mockups at `mockups/*-0.1.0-alpha.4.png` | Must be judged in-game at 1x UI scale, with the client's real DialogBox textures. |
| 0.1.0-alpha.4 | One close button, no "soon" badges, unclipped full-label UIPanelButtons, disabled tabs in dim metallic silver, no grey / ivory / cream fills in the mockups | Studio review (pass 2 removed a leftover blue header wash, unclipped the guild name, uncramped Members buttons) | In-game templates may differ slightly from the drawn stand-ins. |

| 0.1.0-alpha.3 | Lua 5.1 syntax, all 19 TOC files | **Pass** (`luacheck 19/19`) | Not a runtime proof. |
| 0.1.0-alpha.3 | Harness load and all previous alpha.2 scenarios, version `0.1.0-alpha.3` | **Pass** | Mock, not the live client. Visual chrome is not asserted by the harness. |
| 0.1.0-alpha.3 | ActivityThumb mappings, HeaderArt, ActivityCard social thumb | **Pass** (harness) | — |
| 0.1.0-alpha.3 | Visual mockups (Home 2×2, Members table+portrait+pager, Activities pills+big cards) critiqued twice and iterated | Studio review of Pillow mockups | Must be judged in-game at 1x UI scale. |
| 0.1.0-alpha.2 | Lua 5.1 syntax, all 18 TOC files | **Pass** (`luacheck 18/18`) | Not a runtime proof. |
| 0.1.0-alpha.2 | Harness load (Forever-strict mock: SetText needs a font and a string; SetHighlightTexture(nil) errors; COMBAT_LOG RegisterEvent is forbidden; hooksecurefunc is real) | **Pass** | Mock, not the live client. |
| 0.1.0-alpha.2 | Namespace, version `0.1.0-alpha.2`, slash `/gw` and `/guildwaystation` | Pass (harness) | — |
| 0.1.0-alpha.2 | Replacement defaults on | Pass (harness) | Hook paths unverified on Forever. |
| 0.1.0-alpha.2 | `ToggleGuildFrame` opens Guild Gate and hides the native frame; a second press hides Guild Gate | Pass (harness) | Live FrameXML path uncertain; a one-frame native flash is possible. |
| 0.1.0-alpha.2 | Friends non-guild tab is not stolen; Friends guild tab opens Guild Gate | Pass (harness) | — |
| 0.1.0-alpha.2 | Original guild UI bypasses replacement (native shown, not stolen) | Pass (harness) | Live FrameXML path uncertain. |
| 0.1.0-alpha.2 | Open in combat is queued, not shown; queue flushes on `PLAYER_REGEN_ENABLED`; Inspect blocked in combat | Pass (harness) | Live combat lockdown unverified. |
| 0.1.0-alpha.2 | Tabard apply when available; apply falls back when missing | Pass (harness) | Live tabard APIs unverified; fallback texture is the copied rosette. |
| 0.1.0-alpha.2 | Promote and remove permitted; denied without permission | Pass (harness) | Live `Can*` and promote/remove APIs unverified. |
| 0.1.0-alpha.2 | Guild invite, guild-info write and deny, open bank, open calendar | Pass (harness) | Live APIs unverified; bank and calendar only open native windows. |
| 0.1.0-alpha.2 | Public note write, deny, and own-note allow; officer note write and deny | Pass (harness) | Live note APIs were not in `Wow.exe` as ASCII; may no-op in game. |
| 0.1.0-alpha.2 | Schema 1 migrates `replaceGuildKey` to on; private notes kept | Pass (harness) | Alpha.1 was not installed. |
| 0.1.0-alpha.2 | ADDON_LOADED, PLAYER_LOGIN, PLAYER_ENTERING_WORLD, GUILD_ROSTER_UPDATE | Pass (harness) | Event availability on Forever still uncertain for guild events. |
| 0.1.0-alpha.2 | Prefix `GWYS` reserved, no data sent | Pass (harness) | Messaging APIs unverified. |
| 0.1.0-alpha.2 | Window opens; Home shows real snapshot name, MOTD, online count | Pass (harness, fixture guild supplied by the mock — the addon does not invent it) | Must be checked in game with Scott's guild. |
| 0.1.0-alpha.2 | Members: 5-person roster, non-ASCII search (Søren), realm-qualified name, online filter, ranks | Pass (harness) | In-game roster shape may differ. |
| 0.1.0-alpha.2 | 200-member virtualized roster | Pass (harness, no error) | Performance on Forever not measured. |
| 0.1.0-alpha.2 | Private note stored; diagnostics exclude private and officer notes | Pass (harness) | — |
| 0.1.0-alpha.2 | Coming-soon tabs open with no invented content | Pass (harness) | — |
| 0.1.0-alpha.2 | MOTD write; denied without permission | Pass (harness) | Live MOTD API name uncertain. |
| 0.1.0-alpha.2 | No-guild empty state, empty roster | Pass (harness) | — |
| 0.1.0-alpha.2 | COMBAT_LOG* never registered; IsAllowed rejects it | Pass (harness) | Matches Questing Gate's in-game finding. |
| 0.1.0-alpha.2 | Guild switch: old private note stays under the old key, new guild cannot see it | Pass (harness) | — |
| 0.1.0-alpha.2 | Visual mockups, 900×580, labeled example data | Inspected | `mockups/home-0.1.0-alpha.2.png` (castle header), `mockups/members-0.1.0-alpha.2.png`, `mockups/activities-0.1.0-alpha.2.png` (example cards, not shown in the live addon). |
| 0.1.0-alpha.2 | Painted TGAs are power-of-two, 32-bit BGRA, bottom-left | Pass (converter + raw readback) | Header 1024×512, thumbs 512×256. Not a live-client texture proof. |
| 0.1.0-alpha.2 | `Theme.ActivityThumb` maps dungeon / Learning Run, welcome outing, shared hosting; unknown falls back to open world; HeaderArt is the castle; ActivityCard uses the social thumb | Pass (harness) | Live texture load unverified. |
| 0.1.0-alpha.2 | Clean install, upgrade from a live alpha.1 store, SavedVariables on the real client | **Not verified on Forever** | Migration 1→2 is harness-tested. Alpha.1 was not installed. |
| 0.1.0-alpha.2 | Officer, leader, and live no-guild on the real client | **Not verified on Forever** | — |
| 0.1.0-alpha.2 | Combat lockdown, reload, logout, original-UI fallback, micro-menu, keybind J on the real client | **Not verified on Forever** | — |
| 0.1.0-alpha.2 | Live tabard, bank, calendar, promote/demote/remove, leave, guild-info, public/officer note writes | **Not verified on Forever** | See the capability matrix. |
| 0.1.0-alpha.2 | Activities, requests, two-client sync, forged roles, oversized messages | **Not in this slice** | Phase 2+. |
| 0.1.0-alpha.2 | Coexistence with Questing Gate and other installed addons, in game | **Not verified on Forever** | Constructed to avoid hook and name clashes. Questing Gate was not edited. |
| 0.1.0-alpha.2 | UI scaling, keyboard, reduced motion, in game | **Not verified on Forever** | Mockups exist at 1× 900×580. |
| 0.1.0-alpha.2 | In-game screenshots | **Not yet** | Pillow mockups, clearly labeled example data, are in the studio records for visual review. |

Alpha.1 harness results from earlier on November 12 are superseded by the alpha.2 rows above (in particular: replacement now defaults on, and opening in combat is now queued rather than allowed).

Scott tests in game. This package was not installed on his PC and was not uploaded.
