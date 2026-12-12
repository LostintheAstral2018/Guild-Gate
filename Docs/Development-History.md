# Changelog

## Guild Gate 0.1.0-alpha.43.3 — agreement safeguards

- Reject invalid agreement and joint-plan states received through guild sharing.
- An accepted agreement's terms, identity and original proposal cannot be silently replaced by a newer sharing update.
- Ended or declined agreements cannot be revived. Changed terms use a new proposal and fresh acceptance.
- Preserve legitimate acceptance, rejection, ending and catching up after being offline.

68 focused checks and a real-code message-receiver check passed using simulated game interfaces. Saved records, sharing format and existing permissions are retained. Real two-guild gameplay remains unverified. This release does not certify every open visual or combat-related issue.

## 0.1.0-alpha.43.2 — November 16, 2026 (Beta bug-fix release)

Includes all 43.1 repairs, plus:
- Incomplete wishlist, welcome and crafting messages cannot carry information between guilds after a guild switch.
- A roster stays intact until every part of its replacement arrives. Interrupted updates no longer leave a partial roster.
- Every pending help offer can be reached; decision controls fit their card.
- All eligible activities are available when choosing a recap or thank-you.
- Chronicle entries can be opened in full in a scrollable reader.
- Recruitment prepares neutral chat text rather than assuming channel 2 is Trade. You choose the destination and send it yourself.

Saved records and message compatibility are preserved. New focused checks passed, including a full 40-person roster and 20 bench places, plus 22 UI action assertions and three changed-file syntax checks. No old passing suites were repeated. Live visual and two-player confirmation remain outstanding. The deeper audit lists remaining risks separately; this release is not a blanket claim of perfect operation.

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

## 0.1.0-alpha.43 — November 16, 2026 (Beta feature release)

- New Guild Hall > Diplomacy screen for guild contacts, joint plans and agreements.
- Officers record a guild's faction, interests, named representative and their own allied/friendly/neutral/avoid label. Labels are not automatic reputation scores.
- Send a proposal to a manually confirmed representative. The other person must explicitly accept before it becomes a mutual agreement. Either side can end it.
- Keep conversation notes privately on your character. These notes are never included in guild or other-guild sharing.
- Members can read contacts and plans their officers make visible. Officer-only records stay on the officer channel. Refresh asks an online officer for the latest records.
- Previous features, integrations and saved records are retained.

Validation: prior new-feature evidence (78 transport, 53 model/UI and 41 combined checks) is retained. Final review added 68 targeted sharing/lifecycle checks and 33 release UI/layout/syntax checks; all passed. No unchanged suites were repeated.

Both representatives need this version and a working in-game whisper connection. The game does not prove another guild's officer rank; your officers confirm their contact. A successful send is not proof that somebody read it. Joint plans are addon records, not automatic game-calendar invitations. Live two-player delivery and in-game appearance still need a real-client check; this release is Beta.

## 0.1.0-alpha.42.4 — November 16, 2026 (Beta hotfix)

- Large help requests now share completely in several checked pieces instead of remaining local when they exceed one message.
- Preserves the full saved title, description, time window, author, accepted offer and all other offers. Small requests keep the existing message format.
- A receiving player saves nothing until every piece arrives and passes integrity and permission checks. Missing, mixed, stale or damaged pieces cannot replace a complete request.
- Pieces are separated by sender, request, revision and content. Pending pieces expire after five minutes and are cleared when changing guilds. A later snapshot can retry the same request.
- Both manual broadcasts and login snapshots use the paced queue without dropping pieces when its active 64-message window fills.
- Existing organizer/officer authority, offline cache imports, member withdrawal protection and saved data remain intact.
- Both players need 42.4 or later to share large requests. Earlier versions safely ignore the new multipart messages; they still receive normal small requests.
- Safety bounds:200 offers,16 KB per request,256 pieces,16 pending assemblies and 64 KB of staged data. Exceeding a bound does not trim the record; the local copy stays intact and an unsent notice remains available.

Validation: seven new focused groups passed with real addon code and simulated game transport, including200-offer queue delivery, old-receiver compatibility, retry after expiry and the 64 KB memory bound. Earlier passed suites were not repeated. Live two-player Forever gameplay remains unverified, so this remains **Beta**.

## 0.1.0-alpha.42.3 — November 16, 2026 (Beta hotfix)

- Activity and help-request changes now notify open windows and reminders correctly, without treating internal updates as game events.
- Guild sharing refuses whispers and other outside channels. Officer-only messages still use the officer channel.
- Only the actual organizer/requester or a trusted current officer can replace an existing activity or request. Matching names on different realms no longer grant that authority.
- Offline sharing is preserved: known guild members can pass along a missing record for another known guild member. This is a provisional cache, not permission to overwrite somebody else's record. A direct organizer/officer correction takes precedence over that cache.
- Withdrawn signups and offers are not revived by older snapshots or later signup pieces. A member can explicitly join or offer again. Direct signup role choices are preserved.
- Changing guilds clears queued messages, delayed callbacks and waiting incoming operations from the former guild. Old saved guild records remain intact.
- Large activity messages retain the organizer, type, capacity and state. Signup lists travel as whole entries in size-checked pieces.
- Oversized help-request records are kept locally with a clear not-shared notice rather than cutting off ownership or offers. Full multipart help-request snapshots are not implemented in this hotfix.
- Preserves existing saved settings, guild records, addon integrations, the GWYS prefix and protocol 1.

Validation: six focused changed-path groups passed using the real addon modules with simulated game APIs. Earlier passing tests were not rerun. No live WoW session, two-player sharing or in-game screenshots were available to this worker; those are not claimed as passed. Release remains **Beta**.

## 0.1.0-alpha.42.2 — November 15, 2026 (hotfix)

- Fixed incomplete guild sharing when a snapshot contains more than 64 messages. The remainder now waits behind the active queue and uses the existing send limits and retry behavior. Closing the window pauses the work; reopening resumes it. Repeated snapshot requests do not discard the pending tail.
- Fixed newer-version notices ignoring hotfix suffixes: alpha.42.2 now correctly compares newer than alpha.42.1 and alpha.42. Invalid version suffixes are ignored.
- Hardened the shared boolean/number helpers to check restricted client values before comparing them to nil.
- No saved-data migration, folder rename, integration change, message-format change, new background timer, or art change. GuildWaystationDB / GuildWaystationCharDB, GWYS, protocol 1 and Interface 16001 are unchanged.

Checks: the original code failed 6 focused regression assertions; the updated code passed 215 assertions covering a 100-activity snapshot, pause/resume, repeated snapshot requests, normal queued messages, message size/channel and version ordering. Another 12 checks cover the changed boolean/number guards (stock Lua cannot fully simulate WoW secret values). These are new focused checks, not a rerun of the previously passed 687-check suite. The previous harness was not supplied in the installed archive.

Still required in WoW: two-player sharing, actual restricted client values, and visual/gameplay smoke checks. Do not describe this build as fully in-game verified or drop the prerelease designation on this evidence alone.

## 0.1.0-alpha.42.1 — November 14, 2026 (hotfix)

**Hotfix for secret values and runaway OnUpdate handlers.** Built on 0.1.0-alpha.42 with no feature, look or saved-data changes. Interface 16001, sync proto 1, the GWYS prefix, GuildWaystationDB / GuildWaystationCharDB and the folder name are unchanged. Not uploaded and not installed.

Why: a crash on the Forever client came from Questing Gate (a per-frame OnUpdate comparing a "secret" number, thousands of times). Guild Gate logged no errors, but an audit with a new secret-value stub test found the same kind of risk here:
- The member list read the roster count and levels/ranks straight from the client. If the client returned those as secret, opening Home or Members, or sorting by level or rank, would error.
- The text-size slider did arithmetic on the cursor position every frame while dragging. A secret or failing cursor read would have errored on every frame of the drag.
- The shared OnUpdate in Core/Events.lua kept calling a callback that had failed, every frame.
- Timer callbacks (Compat.After, the invite pacer and the nudge timer) were not protected.
- Several yes/no reads (in guild, guild leader, officer chat, combat) and rank flags could be secret.

Fixed:
- `Compat.IsSecret` asks `issecretvalue()` first, then `canaccessvalue()`, when the client has them. A secret is treated as unknown.
- New `Compat.Num`: a number we can compare or do arithmetic on, or nil if it is secret.
- Every `pcall` that reads the client now hands back plain values only (secret becomes nil), in Core/Compatibility.lua and in every file loaded after it. Rank flags go through `Compat.SafeBool`.
- Event arguments that arrive secret reach Guild Gate's handlers as nil.
- New `Compat.GuardedOnUpdate`: every OnUpdate handler turns itself off after its first error and reports it once. The slider drag, the Compat.After fallback, the shared Events OnUpdate, the invite pacer and the nudge fallback timer all use it. A failing Events callback is dropped after one error.
- Timer callbacks are wrapped so an error is noted once and never thrown into the client.
- The slider skips a frame when the cursor position is unknown.

The a26 binding and performance guards, the a30 secret-value guards (no global `seterrorhandler`) and the a32 lazy shell, no work while closed and one refresh per second are kept.

QA: luacheck 58/58; qa/harness.py 687 PASS (pins moved to 0.1.0-alpha.42.1); qa/perf_audit.py unchanged from 0.1.0-alpha.42 (same frames, timers and refresh counts; only the saved version string is 2 characters longer); qa/secret_stub_test.py PASS (the same test fails 3 checks on 0.1.0-alpha.42); unzipped re-test PASS. Previews: mockups/gg-0.1.0-alpha.42.1-home/members/settings.png are pixel-identical to 0.1.0-alpha.42's.

Known limits: the stub makes secret compares, arithmetic, concat, length and indexing throw, but Lua cannot make a plain truth test (`if x then`) or a table-key use throw, so those were checked by reading the code.

## 0.1.0-alpha.42 — November 14, 2026 (Week 22 update, release Friday April 16, 2027)

**Text size 1.3 check first.** Measured with the real fonts at their real sizes (the preview renderer now does the same as the client), the six Guild Hall buttons did not fit at 1.3: **Recruiting** ended right on the panel edge. Fixed: the pills are re-measured whenever the text size changes. They close up the gaps if needed, then switch to short labels (Trophies, Spotlight, Start here, Recruit) only if they still don't fit. At 1.3 the full labels now end inside the edge (837 of 850 in the harness measurement), with no overlap, and at 0.8 and 1.0 they fit with room to spare. The same check found more problems, all fixed here:
- The ten tabs plus the status line ran past the bottom of the window at 1.3. This bug dates from alpha.39: the tab spacing ignored the window height. The spacing now shrinks to fit at every text size.
- "Crafts & Loot" was cut off. Tabs are wider at large text.
- At 1.3, help lines wrapped into the panels on the Trophy wall, Mentors, Recruiting and Attendance pages. They are shorter now.
- The Mentors filter pills and pick buttons ran past the panel edge. They have moved in.
- **Your vote (undo)** is now **Undo vote**, and **Put in Trade chat box** is inside the panel.
- Attendance run lines are one line each ("Mar 3 — not yet").

**Plan:** checked the cached plan table (lines 242–264). Weeks 20 (April 2: full 1 to 60 routes, hardcore-safe routes, leveling report) and 21 (April 9: build and share your own guides, party guide sharing, looking-for-help message) are Questing Gate items. So the next Guild Gate week is **Week 22 (April 16)**: **First public Guild Gate release**, **A richer Chronicle** and **Works with your other addons**. "A richer Chronicle" and "Works with your other addons" were marked "Needs your OK" and are covered by the go-ahead to build all 23 weeks in plan order. Week 22 is the plan's out-of-alpha week. As asked, this build is still labelled **0.1.0-alpha.42**, and it is ready to be the release candidate. Leaving alpha (dropping the "-alpha" label and the first public upload) is left for Scott, because the plan's condition "once sharing is proven" still needs the two-player in-game check (see Docs/release-readiness.md). Built on alpha.41 with everything kept: the a26 binding and performance guards, the a30 secret-value guards (no global `seterrorhandler`), and the a32 lazy shell, no work while closed and one refresh per second at most. The ten-tab menu, the outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Interface 16001, sync proto 1, every message ≤255 bytes. Not uploaded and not installed.

**A richer Chronicle (`Data/Recaps.lua`, `UI/Chronicle.lua`):**
- **Organizer recaps.** Once a run has started, its organizer can press **Write a recap**, pick the run and write how it went (120 bytes). Saving again replaces the old recap. The organizer or an officer can **Take down** a recap. Op `s` (activity id, rev, by, at, state, title ≤32, text), worst case 251 bytes. It is accepted only from the organizer (checked against the activity when it is known); officers can pass recaps on or take them down. Forged, older, secret and future recaps are refused.
- **Optional thanks.** **Thank someone** takes a guildmate from the roster, optionally the run it was for (only runs that have started), and a note (80 bytes). You can send up to three a day, and you can **Take back** your own thanks. Thanks are never counted per person, totalled or ranked. **Hide thanks** turns them off in your own Chronicle. Op `h`, worst case 248 bytes, is accepted only from the thanker; officers can pass thanks on. Thanks to yourself and forged or secret thanks are refused.
- **A clearer history.** One list, newest first, with **Today**, **Yesterday** and date headings. Each line shows its time and where it came from: seen here, from a guild member, you wrote this, or from the game. A new **Recaps & thanks** filter joins All, Guild Gate and The game. The footer says honestly how far back the log goes ("Seen since Apr 7, 2027. Only what Guild Gate saw, not a complete history."). Nothing is back-filled or guessed.
- The writing panel is built the first time it is opened, and typing is kept across the once-a-second refresh.
- Snapshots: everyone passes on their own recaps and thanks; officers pass on everyone's.

**Works with your other addons (`Core/Integrations.lua`):**
- **Broker launcher:** when another addon provides LibDataBroker-1.1 (Titan Panel, ChocolateBar, Bazooka, minimap button bags), Guild Gate adds a "Guild Gate" launcher. Click opens or closes the window, right-click opens the Chronicle, and the tooltip explains both. Guild Gate bundles no library and creates no frames or timers for this.
- **`/gg addons`** lists the addons Guild Gate knows about (Questing Gate, Guild Roster Manager, chat addons such as Prat/Chatter/ElvUI/WIM, Broker displays, TomTom) and how they get along. It is read-only and never loads, turns off or changes another addon.
- Put in chat box keeps using the game's own chat-open call, which chat addons follow.
- "Import settings and completed quests" from the same plan item is a Questing Gate feature; Guild Gate has no quest data.

**Release readiness:** `Docs/release-readiness.md` lists the plan's out-of-alpha conditions and where each one stands.

**Previews:** `qa/render_frames.py` now measures text with the real font at its real size, so pill and button widths in previews match the game. Sample data uses made-up names only.

**Art:** no new textures. Everything uses the existing gold-on-#000000 styling, with no grey, ivory or parchment.

**QA:** lint 58/58; harness PASS (687 checks, 26 new, including pill fit and tab fit at 0.8/1.0/1.3 with size-aware widths); perf unchanged (login 1 frame and 4 one-shot delays; closed Refresh 0/min; open 61/min, capped; reclose leaves no refresh).

## 0.1.0-alpha.41 — November 14, 2026 (Week 19 update, release Friday March 26, 2027)

Checked the cached plan table (lines 242–264). Weeks 17 (March 12: junk handling, limited-stock vendor watch, low-health warning) and 18 (March 19: gentle leveling route, route advice, guide-only automation) are Questing Gate only. So the next Guild Gate week is Week 19, and this build has all three of its items, all Approved: the **recruitment page**, **guild polls** and **mentor matching**. Built on alpha.40 with everything kept: the alpha.26 binding and performance guards, the alpha.30 secret-value guards (no global `seterrorhandler`), and the alpha.32 lazy shell, no work while closed and one refresh per second at most. The ten-tab menu is unchanged; the new pages are three more views inside the Guild Hall. The outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Interface 16001, sync proto 1, every message ≤255 bytes. Not uploaded and not installed.

**Guild Hall (`Data/Community.lua`, `UI/Community.lua`):** three new pills after Getting started: **Polls**, **Mentors** and **Recruiting**. Each view is built the first time it is opened and does nothing while the window is closed.

**Guild polls:**
- Anyone in the guild can ask a question (60 bytes) with two to four different answers (20 bytes each), lasting 1 day, 3 days or 1 week. At most two open polls of your own.
- One vote each: click **Vote**, click again to take it back, or vote for another answer until the poll ends. Results show counts and a gold bar per answer; who voted for what is never shown. Polls end on their own when read after the end time; there is no timer.
- The author or an officer can **Close poll** or **Remove** it. Finished polls stay listed for 30 days; 20 are kept.
- Op `o` (id, rev, by, at, hours, state, question, answers), worst case 240 bytes, accepted only from the author or an officer. Op `v` carries name:answer:time entries in parts of ≤255 bytes. Votes are accepted only for the sender's own name, except that officers may pass on others' votes. The newest vote wins; votes after the end, junk and secret values are ignored.

**Mentor matching:**
- **I can help**, **I'd like help** or **Not now**, with topics (Leveling, Dungeons, Raids, Professions, PvP, My class) and a short note. Op `m` is accepted only from the member themselves, or passed on by an officer.
- **Matches for me** lists people on the other side who share a topic, alphabetically, with the shared topics. **Everyone** lists all who signed up. Nothing is scored or ranked, and members who left the guild are skipped.
- Officers press **Pick mentor** / **Pick learner** and **Pair them**. Pairs are shown to the two people involved (officers see all of them), and the mentor, the learner or an officer can **End** one. Op `k` is accepted only from officers to create a pair; it can be ended by either person in it.

**Recruitment page:**
- Officers set Open/Closed, wanted classes, roles and focus (leveling, dungeons, raiding, PvP, social), raid nights (30 bytes), a short "about us" (70 bytes) and a contact. Members see a read-only summary.
- Guild Gate writes a ready-made message of at most 255 bytes, for example "<Guild> (raiding, social) is recruiting Priests and Mages, especially healers! … /w Contact for an invite." If it's too long, the "about us" line is dropped first, then the raid nights, and the text is cut on a UTF-8 boundary.
- **Select to copy** highlights it in a box for Ctrl+C. **Put in Trade chat box** opens your chat box with "/2 " and the message. Guild Gate never sends anything to chat; you press Enter yourself.
- Op `r` is accepted from officers on the guild channel only. The newest wins, and bad values are cleaned.

**Snapshots:** everyone passes on their own polls, votes and mentor entry. Officers also pass on everyone's polls and votes, all mentor entries, the pairs and the recruitment page.

**Previews:** sample data in previews now uses made-up names only (`qa/render_frames.py` swaps them in and refuses to render if a real one slips through). The alpha.40 previews were re-rendered the same way.

**Art:** no new textures. Pills, insets, buttons and the gold result bars use the existing gold-on-#000000 styling, with no grey, ivory or parchment.

**QA:** lint 56/56; harness PASS (661 checks, 32 new); perf unchanged (login 1 frame and 4 one-shot delays; closed Refresh 0/min; open 61/min, capped; reclose leaves no refresh). No new timers, no native windows, no chat sends.

## 0.1.0-alpha.40 — November 14, 2026 (Week 16 update, release Friday March 5, 2027)

Checked the cached plan table (lines 242–264). Week 15 (February 26) is Questing Gate only: the target helper, "who sells this" and raid marks. So the next Guild Gate week is Week 16, and this build has all three of its items: the **officer to-do board** and the **attendance tracker for officers** (both Approved), and **guild-wide officer settings**. The settings were marked "Needs your OK" and are covered by the go-ahead to build all 23 weeks in plan order. Built on alpha.39 with everything kept: the alpha.26 binding and performance guards, the alpha.30 secret-value guards (no global `seterrorhandler`), and the alpha.32 lazy shell, no work while closed and one refresh per second at most. The ten-tab menu is unchanged; the new tools live inside the Officer page. The outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Interface 16001, sync proto 1, every message ≤255 bytes. Not uploaded and not installed.

**Officer desk (`Data/OfficerDesk.lua`, `UI/OfficerDesk.lua`):**
- The Officer page gets four pills along the top: **Tools** (the page as before), **To-do board**, **Attendance** and **Guild rules**. The desk is built the first time one of the new views is opened and does nothing while the window is closed. Members never see the pills or the desk, because the Officer tab is still shown only to people the game makes officers.
- **Officer-only sharing:** to-dos and attendance go out on the game's own OFFICER addon channel, which the game delivers only to officers. They are accepted only from that channel, only from a current officer, and only by an officer. Anything arriving on the guild channel is refused. Members' snapshots never contain officer data.

**Officer to-do board:**
- Officers add a task (50 bytes) with an optional detail (50 bytes). **Take** puts your name on it, **Return** hands it back, **Done** / **Reopen** and **Remove** (a tombstone, pruned after 30 days) work for every officer. Open tasks come first, newest first; up to 40 open and the last 20 done are kept, five to a page.
- Op `E` (id, rev, by, at, state, owner, title, note), worst case 238 bytes. Newer revisions win, ties broken by name. Older, junk, bad-state and secret values are ignored.

**Attendance tracker:**
- Lists runs and events that started in the last 30 days (or start within the hour), plus any already recorded. Pick one to see its sign-ups and anyone marked; **Mark present** / **Present (undo)** per name, **Add name** for someone who came without signing up, **Mark my group** fills it from your current party or raid (names come from the game; hidden values are skipped), **Reload list** drops unsaved changes and **Save and share** sends it.
- A simple who-showed-up list: no totals, percentages, scores or rankings, and nothing is inferred from sign-ups. Up to 40 names per run and 60 runs are kept.
- Op `I` is sent in parts of ≤255 bytes (40 long names = 11 parts, longest 246 bytes). Broken, missing and over-long parts are refused.

**Guild-wide officer settings (Guild rules):**
- **Post activities:** game permissions (as before) or officers only. **Requests end within:** 1 day, 3 days, 1 week or 2 weeks (the default). **Save templates:** everyone or officers only; built-in templates stay available. **Tidy finished items** after 3 days, 1 week, 2 weeks or 30 days.
- Until an officer saves the rules, everything behaves exactly as in alpha.39. Rules can't grant anything the game doesn't already allow.
- Op `g` goes on the guild channel so members' clients can follow the rules; only officers' rules are accepted, the newest wins, and unknown values fall back to the defaults. The rules themselves are only shown and changed on the Officer page.
- The request cap applies to new requests and extensions; the editor hides the longer choices. Existing requests keep their end time.
- Tidy-up removes past activities and closed, cancelled or expired requests once they are older than the chosen time. Weekly series, upcoming activities, open requests and attendance stay. It runs once after login (in the existing deferred block) and when the rule changes, never on a timer. Stale items are no longer passed on in snapshots.
- Members who try to post or save a template while it is limited are told "Your officers have set posting (templates) to officers only."

**Fix:** the Officer page's "Addon activities and requests" rows were anchored to both their heading and the top of the page, which pulled them up over the Guild Message box. They now have one anchor and a fixed width.

**Art:** no new textures. The desk reuses the frameless metallic-gold check and gem glyphs; pills, insets and buttons use the existing gold-on-#000000 styling, no grey, ivory or parchment.

**QA:** lint 54/54; harness PASS (629 checks, 33 new); perf unchanged (login 1 frame and 4 one-shot delays; closed Refresh 0/min; open 61/min, capped; reclose leaves no refresh). No new timers, no native windows, no chat sends.

## 0.1.0-alpha.39 — November 14, 2026 (Week 14 update, release Friday February 19, 2027)

Week 14 of the plan, all three Guild Gate items: **guild achievements and a trophy wall**, **member spotlight and join anniversaries** (Approved), and the **new-member onboarding checklist**. The checklist used to be marked "Needs your OK". It is now approved, because the instruction to build all 23 weeks in plan order covers it. Built on alpha.38 with everything kept: the alpha.26 binding and performance guards, the alpha.30 secret-value guards (no global `seterrorhandler`), and the alpha.32 lazy shell, no work while closed and one refresh per second at most. The outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Interface 16001, sync proto 1, every message ≤255 bytes. Not uploaded and not installed.

**Guild Hall (new tab, `Data/GuildHall.lua`, `UI/GuildHall.lua`):**
- A tenth menu entry, **Guild Hall**, with a frameless gold cup. It sits between Crafts & Loot and Chronicle. Nav spacing went from 50 to 45 so all ten tabs and the combat status line fit at text scale 0.8, 1.0 and 1.3.
- Three views marked with the alpha.38 pills: Trophy wall, Member spotlight and Getting started. The page is built the first time it is shown and does nothing while the window is closed.

**Guild achievements and trophy wall:**
- 17 guild-wide achievements, worked out from what the guild already shares. They cover the first activity and ten activities, the first raid night, Molten Core, Onyxia, the first helped request and ten helped requests, five crafters, every main trade covered, ten wishlists, a welcome card, a first recorded join, 25/50/100 members, a getting-started list and the first spotlight. Cancelled activities don't count.
- They are checked only when the Guild Hall is shown, with no timer. Each one is earned once, logged in the Chronicle ("Trophy earned") and announced with one local chat line.
- Officers can **Award trophy** with a title (40 bytes), a note (80 bytes) and one of five emblems: cup, star, heart, sword or banner. **Remove** leaves a tombstone so the trophy disappears for everyone. Op `V` (id, rev, by, at, emblem, state, title, note) is accepted only from a current officer. Older revisions, bad ids, future dates and secret values are ignored. At most 60 trophies are kept.
- The wall lists officer trophies first, then earned achievements (newest first), then the ones still ahead (dimmed). It shows dates and who awarded each trophy, six to a page.
- Guild Gate never scores or ranks members, and nothing is granted in game.

**Member spotlight and join anniversaries:**
- Officers pick a guild member (checked against the roster) and add a note of up to 110 bytes. **Suggest** picks someone at random who hasn't been featured lately; it never ranks anyone. **Clear spotlight** takes it down. The last eight spotlights are kept. Op `M` is accepted from officers only, and the newest revision wins, with ties broken by name.
- The spotlight panel shows the member's class glyph and class colour, who chose them and when, and earlier spotlights.
- Anniversaries come only from join days Guild Gate actually saw (recorded since alpha.38). The panel shows anniversaries today, those in the next 14 days, and new faces from the last 30 days. Members who have left are skipped. A 29 February join is celebrated on 28 February in other years. Nothing is guessed.
- Officers pass on the join days they saw in snapshots. Op `N` carries name~time pairs, up to 60, from the last 400 days. The earliest day wins. Days before November 2026 or in the future are refused, and so is anything from members.

**New-member onboarding checklist:**
- Officers post up to eight short, optional steps (60 bytes each) from **Edit checklist**. An empty list takes the checklist down. Op `B` is sent in parts, each ≤255 bytes, and is accepted from officers only.
- Members tick steps with **Done** / **Undo**. Ticks are stored per character and guild on their own computer and are never sent.
- Members whose recorded join day is within 30 days open the Guild Hall on Getting started. Their welcome card gets a tip pointing to the list, and **Open Guild Gate** goes straight to it. **Hide reminder** turns the nudges off.

**Officers pass on** the trophies, spotlight, checklist and join days in snapshots; members don't.

**Art:** new frameless metallic-gold glyphs, each 128px with a #000000 outline and no grey: `nav_hall`, `trophy_cup`, `trophy_star`, `trophy_heart`, `trophy_sword`, `trophy_banner` and `anniv_candle` (generated by `qa/gen_alpha39_art.py`).

**QA:** lint 52/52; harness PASS (596 checks, 34 new); perf unchanged (login 1 frame and 4 one-shot delays; closed Refresh 0/min; open 61/min, capped; reclose leaves no refresh). No new timers, no native windows, no chat sends.

## 0.1.0-alpha.38 — November 14, 2026 (Week 13 update, release Friday February 12, 2027)

Checked the cached plan table (lines 242–264) and the two addon lists. Week 13's **Welcome greeter card and starter tips** belongs to Guild Gate (Approved, Community). Profession reminder and talent advisor are Questing Gate items. This build implements Week 13's Guild Gate item; Week 14 is still next, not skipped to.

Built on alpha.37, keeping all earlier features and the alpha.26 binding/performance guards, alpha.30 secret-value guards and alpha.32 lazy shell / closed-window / one-per-second refresh fixes. The outer Questing Gate frame, folder, GuildWaystationDB / GuildWaystationCharDB and GWYS prefix stay unchanged. Interface 16001, sync proto 1, every message ≤255 bytes. No upload or installation.

**Welcome card and starter tips (new, `Data/Welcome.lua`, `UI/Welcome.lua`):**
- A new member sees a card once per character per guild, a few seconds after joining. It names the guild, shows the officers' welcome note (or a default), then up to six tips: officers' own first, Guild Gate's starter tips after.
- Join detection: the game's `ERR_GUILD_JOIN_S` system-chat format, or guildless → in guild during the session. Already-present members are not guessed to be new. Pending card survives reload. No guessed historical join dates.
- **Got it** closes it; **Open Guild Gate** opens the addon. Reopen via Settings or `/gg welcome`. The card never opens in combat; it waits until combat ends.
- A frameless metallic-gold gem marks each tip. The card and editor paint their own inset (no covering child panel). No native window opened or reskinned.
- **Officer > Welcome card**: welcome note (240 bytes max), up to five tips (90 bytes each), Preview (unsaved, local only; returns to the editor), Use default, Save and share. Both UI and data writes require strict officer permissions.
- Op `H`: rev, original editor, part, parts, chunk. A note and tips in up to six parts, each ≤255 bytes; clean text, no wire chars, no partial UTF-8 at the byte limit. Only accepted from a current officer. Older revisions ignored; same-revision ties resolve consistently by editor name. At most eight partial cards held.
- Officers include the card in snapshots. An arriving card repaints a visible welcome card. Each guild has its own note; character seen flags are keyed by guild.

**Greeter prompt:**
- Someone else joins → small own-frame prompt, "Aria joined the guild", with Say welcome / Not now. It can appear with the main window closed; no shell build.
- Say welcome sends one plain guild-chat line, only on the press. No auto-greetings. Refused chat send is not retried. Ten-minute per-name send guard; one prompt per name per session; at most three prompts waiting.
- Prompt hides after 45 seconds (one-shot), waits during combat, can be switched off in Settings. Leaving the guild clears cards, prompts, queues and a pending self-card.
- Join days are recorded locally as join events happen (up to 200), never inferred for current members. Reserved for the coming anniversaries feature.

**Clearly selected options (review fix):**
- `C.FilterPill` now uses a new pressed, bevelled metallic-gold selected face with a bright gold edge; unselected has a #000000 body and dim bronze rim. The picked label is #000000 with no outline, the others gold. No grey.
- Applies consistently to Category, Ends after, wishlist priority, Crafts & Loot's views, Calendar Week/Month and the other filter pills. The former nearly-identical brown faces and underline are gone.
- A `pillOn` font style and explicit empty font flags keep selected text crisp rather than thickly black-outlined.

**QA:** lint 50/50; harness PASS (562 checks, 43 added); perf unchanged (closed refresh 0, open 61/min capped, reclose no leftover refresh). New frames are lazy, no new polling/repeating timers. Actual join events can show the card/prompt while the main shell is closed, without refreshing or constructing the shell. In-game checks remain in the verification ledger.

## 0.1.0-alpha.37 — November 14, 2026 (Week 12 update, release Friday February 5, 2027)

Week 12 of the plan: a guild crafting directory, loot wishlists, and requests that end on their own. Built on alpha.36 with everything kept. That includes the alpha.32 performance fixes (lazy shell, no work while closed, refresh capped at one per second) and the alpha.26 performance guards. It also keeps the alpha.30 secret-value guards, with no global `seterrorhandler`. The outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Wire proto stays 1, and every message stays within 255 bytes. Not installed and not uploaded from the build machine.

**Crafting directory (new, `Data/Crafting.lua`, `UI/Crafts.lua`):**
- New tab **Crafts & Loot** (built on first open). Views: Crafters, My wishlist, Boss loot.
- Crafters: recipe search, profession filter, your own professions line, 8 rows per page, **Request craft** with a confirm.
- Your skills come from `GetSkillLineInfo`. Recipes are read only on `TRADE_SKILL_SHOW/UPDATE` and `CRAFT_SHOW/UPDATE`, when you open your own profession window, with a deferred scan. Linked or guild tradeskill books (`IsTradeSkillLinked` / `IsTradeSkillGuild`) are skipped. Guild Gate never opens or closes a profession window.
- Sync: op `F` (profession summary: skill, max, count, 24-bit hash), op `Y` (recipe parts), op `Z` (ask for a missing list, with a cursor; answered only while the window is open, up to 12 parts, at most one answer per 120 s per list). A list is accepted only from its owner and only if its hash matches the owner's summary. Up to 160 parts per list.
- Request craft posts a Crafting request naming the crafter (field `target`) that ends in 3 days.

**Loot wishlist (new, `Data/LootTable.lua`, `Data/Wishlist.lua`):**
- Curated notable drops per boss for Deadmines, Wailing Caverns, Stockade, Scarlet Monastery, UBRS, Zul'Gurub, AQ20, Molten Core, Onyxia, Blackwing Lair and world bosses.
- Up to 30 wishes per player: instance, boss, item (any name, cleaned, max 60 chars), priority (Nice to have / Wanted / Top pick).
- Sync: op `L` in parts, owner must be the sender, integers checked, older revisions ignored. Included in the snapshot sent to new peers.
- Boss loot view lists who wants each drop. Bosses without notable drops are skipped. The roster builder gets **Loot wishes** (instance from the template, title or "Onyxia") and row tooltips "Wants: item (boss)".
- **Ask the guild** posts a Loot request for that item.

**Request expiry (`Data/RequestStore.lua`, `Core/Reminders.lua`, `UI/Requests.lua`):**
- New category Loot. Editor has **Ends after** pills: 1 day, 3 days, 1 week, 2 weeks (max 15 days). Defaults: dungeon/group 1 day, loot 1 week, others 3 days.
- `R` gains field 13 (expires) and 14 (target). Older peers ignore them. Older requests have no end time and are unchanged.
- One gentle reminder (10% of the life, between 1 and 6 hours before the end). At the end, the author's client closes it, bumps the revision, broadcasts it and writes a Chronicle line. Expired requests are hidden and can't be offered on. **Extend** is author only.
- Uses the single existing Reminders timer; no new timers or OnUpdate.
- Same-second request ids get a letter suffix.

**Roster fixes from the alpha.36 review:**
- Frameless class and role glyphs (own art, `Media/Icons/class_*.tga`, `role_*.tga`) in roster rows, sign-ups and the bench. The ringed client class sheet is no longer used.
- Plural wording via `GW.Plural`: "Need 2 more healers", "Need 1 more tank", "4 tanks, 10 healers, 26 damage", and the sync, check, invite and cancel lines.

**Other fixes:**
- The New Request and New Activity editors and the invite pop-up paint their panel on themselves. A covering inset frame sat above their own labels, hiding "Title", "Category" and the rest.
- Request card titles start clear of the card's corner knots.

## 0.1.0-alpha.36 — November 14, 2026 (Week 9 update, release Friday January 15, 2027)

Week 9 of the plan: a raid and dungeon roster builder, ready-made activity templates, and richer activity tools. Leaders can now build a balanced group from the sign-up list and invite everyone with one press. Built on alpha.35 with everything kept. That includes the alpha.32 performance fixes and the alpha.26 performance guards. It also keeps the alpha.30 secret-value guards, with no global `seterrorhandler`. The hardened sync, the outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix are unchanged. Wire proto stays 1, and every message stays within 255 bytes. Not installed and not uploaded from the build machine.

**Roster builder (new, `Data/Roster.lua`, `UI/Roster.lua`):**
- Per activity: a party of five, or a raid of 1–8 groups of five, based on the group size (or the capacity).
- Slots, swaps and a bench.
- Each sign-up shows class, level, and role. The role is the one they chose, otherwise their class's usual one.
- Click a name, then a slot, or drag it.
- Auto-fill places going players before waitlisted and tentative ones. Tanks and healers go to the groups with the fewest of that role; damage fills in after.
- Balance: role counts against what the run needs, and the class mix.
- Warnings: no tank, no healer, short of a role, a raid group of three or more with no healer, too many for the slots, outside the level range, tentative, waitlisted, offline.
- Only the organizer or a strict officer (`Permissions.IsOfficer`) can edit. Everyone else views. The panel is built the first time it opens and repaints only through the capped shell refresh.
- Leaving the sign-ups also removes that person from the groups.

**Roster sync (op `G`):** `1|G|id|rev|part|parts|by|1:Name,…,b:Name` is sent in parts about 2 s after the last edit. It goes through the normal dedupe, and a roster that arrives before its activity is parked and replayed.
- Only accepted from the activity's author or an officer. The editor recorded is always the real sender.
- Integer checks on rev, part, parts and slot. Secret senders are refused.
- A newer revision replaces the roster. Two editors on the same revision settle the same way on every client.
- Included in snapshots.

**Invite all (new, `Core/Invite.lua`):** only from the Invite all button, after a confirm, and only for the organizer or an officer who is group leader or assistant.
- Invites the placed players, or everyone going if no one is placed. Skips you, people already in the group, and offline players.
- One invite every 0.4 s.
- A party counts recent unanswered invites. Only a plan for more than five converts to a raid, and only once someone has joined.
- Waits for the raid to form (10 s), or up to 60 s for a first join. Stops at 40.
- Stop button. Re-checks the activity, your permission and your leadership on every step.
- A failed conversion or a refused invite is reported and never looped or retried. No timers run once it is finished.
- `Compat.InviteToGroup` now treats an explicit `false` from the game as a refusal.

**Templates (new, `Data/Templates.lua`, `UI/TemplatePicker.lua`):**
- 32 ready-made activities with title, kind, size, level range, role needs, place and note.
- Your own templates are kept on this account (up to 20). The same title, ignoring case and spacing, replaces the old one. You can remove them.
- The picker pages eight at a time.

**Richer activities:**
- Sign-ups carry a role, `tentative`, and a note. Notes are 40 bytes at most, with no commas, codes or wire characters.
- Capacity now means a waitlist. Confirmed sign-ups fill the seats in the organizer's list order. The organizer always has a seat, and tentative sign-ups hold none.
- You get a chat notice when you move up from the waitlist.
- A new sign-up dialog (`UI/SignupDialog.lua`) has role pills with your class's usual role picked, Going or Tentative, and a note. It is used from the cards and the details, and to change a sign-up.
- Activities carry size, level range, role needs and a weekly repeat.
- `Activities.Update` lets the author edit (rev +1, shared). `DuplicateFields` gives next week at the same wall-clock time, with no sign-ups.
- `RollRecurring` posts next week's copy of the organizer's weekly activity once, 3 h after the start. It uses a fixed per-week id, so there are no doubles. It runs at login and on an Activities refresh, at most once a minute, and never on a timer.
- Signed-up guildmates get chat notices when the organizer changes the time, title or place, or cancels. Cancelling through a snapshot counts too.

**Sync:**
- C messages add fields 16–22: size, levels, role needs, weekly and series, tentative flags, notes, and the total sign-up count. Older peers ignore them, and a message without them leaves ours alone.
- A C message carries only as many whole sign-ups as fit with the title intact. The full list follows in `S` parts (`name~role~t~note^…`). Before this, a 40-name list could cut a name in half, or fail to send at all because of the kept role field.
- A full record never rewrites someone's own status or note. Personal joins do that.
- The organizer's record sets the seat order.
- `J` carries status and note, and `c` clears tentative.

**UI:**
- The editor is 760×500. It adds Choose template, Save as template, group size, min/max level, Tank/Healer/Damage, and Repeat every week. Edit and duplicate modes are included.
- The details panel (660×470) adds Group and Waiting rows, plus Roster, Edit, Duplicate, Cancel activity, Change and Withdraw. The organizer sees Change, never Withdraw.
- Activity cards: Sign Up opens the dialog, Full becomes Waitlist, the count shows `going/cap +waiting`, and Details replaces the small Cancel button.
- Dropdowns no longer open the game's dropdown menu. They always use Guild Gate's own list. The confirm dialog sits above Guild Gate's overlays.

## 0.1.0-alpha.35 — November 14, 2026 (Week 5 update, release Friday December 18, 2026)

Week 5 of the plan: a guild Calendar board, activities on the game's calendar, and reminders at the real time. Everyone sees this week's runs in their own local time and gets a nudge before one starts. Built on alpha.34 with everything kept: the alpha.32 performance fixes, the alpha.26 performance guards, the alpha.30 secret-value guards (and no global `seterrorhandler`), the hardened alpha.34 sync, the outer Questing Gate frame, the folder, GuildWaystationDB / GuildWaystationCharDB and the GWYS prefix. Wire proto stays 1. Not installed and not uploaded from the build machine.

**Shared time (new, `Core/Time.lua`):** activities can carry `startAt`, whole epoch seconds on the realm clock (`GetServerTime`). Each player sees it in their own local wall-clock time (DST-aware offset from `date`, corrected for a computer clock that drifts from the realm). Pure civil-date maths, so it is testable off-client. 12h or 24h follows the game's `timeMgrUseMilitaryTime`. Range-checked and secret-safe.

**New Activity reads a real day and time:** Date accepts `today`, `tomorrow`, a weekday (`Fri`, `next fri`), `12/18`, `18/12`, `Dec 18`, `18th dec`, `2026-12-18`. Time accepts `8pm`, `8:30 pm`, `20:30`, `2030`, `noon`, `midnight`. A live line under the fields says exactly what will post ("On the calendar: Sat Dec 19, 7:30 PM (your time).") or why it won't land on the calendar. Text that doesn't parse still posts as before (just off the calendar). Older Guild Gate builds see the time text with the poster's zone ("Fri Dec 18, 8:00 PM UTC-8").

**Calendar board (new tab, `UI/Calendar.lua`):** between Members and Activities. Week view (Sunday to Saturday) with a Month toggle, Earlier / Later, Today. Today's column is lit with the quest-title glow; past entries turn silver; a gold dot marks what you're signed up for. Click an activity for its details (when in your time and how long until, where, note, who's going) with Sign Up / Withdraw. Click a month day to open its week. New Activity opens the editor prefilled with the picked day; it looks unavailable for those who can't post. Footer shows your zone and how many activities have no set time. `/gg cal` opens it.

**Activities on the game calendar (`Core/GameCalendar.lua`):** if the client exposes `C_Calendar` guild-event creation and a realm clock, the detail view shows "Add to game calendar" for those the game allows (`CanEditGuildEvent`, with `C_Calendar.CanAddEvent`; officers only when the client gives no flag). Only on that press, after a confirm that shows realm time and your time. Never automatic. Realm date and time are converted from the shared moment; title clipped to 31 characters and spoiler-masked. Refuses in combat, when already added, or when started. If the API is missing the button is simply not there.

**Reminders at the real time (`Core/Reminders.lua`, `UI/Alert.lua`):** for activities you're signed up for that have a time, a chat line, a small raid-warning-style alert near the top of the screen (our own frame, not RaidWarningFrame) and the raid-warning sound. Before the start (5, 10, 15, 30 or 60 minutes; default 15) and at the start. Per-player settings for each part, under Settings → Reminders; the existing reminders switch turns all of it off. No timer while nothing is scheduled; one timer only, for the next nudge (long waits re-checked hourly). On a client without `C_Timer.NewTimer`, one reusable frame does the wait and drops its OnUpdate as soon as nothing is scheduled. Each nudge shows once; nudges more than 5 minutes stale (a late login) are skipped. This deliberately runs while the window is closed; nothing else does.

**Sync:** activity posts carry field 15 (`startAt`). It is never trimmed when a long note is cut to fit 255 bytes. A post without the field (older Guild Gate) leaves the time alone; an empty or junk field clears it. Only the author's newer revision changes it.

**Fixes:** two activities posted in the same second no longer share an id. The activity editor's inset art no longer sits over its own field labels, and the editor is taller so the spoiler hint and the time line don't overlap the Description box. The editor now lives on the page host so the Calendar can open it.

**What's new** lists this week's six items. Guild tools check now covers 8 pages.

## 0.1.0-alpha.34 — November 14, 2026 (Week 3 update, release Friday December 4, 2026)

Week 3 of the plan: a two-player sharing check, hardened sync, a guild tools self-check, and an in-addon "What's new" note. Scott can't run a live two-player test yet, so this build is meant to make that test a single command. Every alpha.32 performance fix, alpha.26 performance guard and alpha.30 secret-value guard is intact. The outer Questing Gate frame is unchanged. Folder, saved data (GuildWaystationDB / GuildWaystationCharDB) and the GWYS prefix are unchanged; wire proto stays 1, and older builds ignore the new ops. Not installed and not uploaded from the build machine.

**Sharing check (new, `Core/SyncCheck.lua`):** `/gg check` or Settings → Check sharing. Sends a ping (`1|P|nonce|version`) and a test post (`1|T|nonce|text|sum`, text includes pipes, a backslash and accents). Guildmates on alpha.34+ answer with `p` (version) and `t` (the checksum of what arrived). The panel shows Sent (the game accepted both), Delivered (the GUILD echo came back), Confirmed (n of m checksums matched), plus each answering guildmate with version and newer/older flag. The verdict is PASS (every responder confirmed), NOT YET (partial or garbled), NO ONE TO TEST WITH, or FAIL (not in a guild / addon messages unavailable / never sent / window closed mid-check). Waits 8 seconds. Answers are capped at 6 per minute and once per sender per check, with a 0.3 to 1.65 second name-based jitter while the window is open. They bypass the closed-window queue so idle guildmates can answer, and still spend from the same token bucket.

**Sync hardening (`Core/Sync.lua`, `Core/Compatibility.lua`):**
- Token bucket: 8-message burst at 1 per second, 2000-byte burst at 800 bytes per second. The pump waits for tokens instead of firing every 0.2 seconds.
- Send results are read properly: 0/nil/true means sent, 3/8/false means busy, 5 means no guild. Busy or error retries with backoff (0.5, 1, 2, 4 seconds) up to 5 tries; "size" drops one message; "unavailable" still switches sharing off.
- Out of order: J/W/X/K/O/U/A/D for an unknown id are parked (max 32, 120 seconds) and replayed when the C/R arrives.
- Dedupe is keyed per sender.
- Hello (`Q`) carries the version. A newer peer version prints one chat note; a newer wire proto prints one plain note.
- Secret values: message, sender, channel and peer version all go through Compat.Plain / IsSecret.
- No work while closed: queue sends, snapshot dumps and retry/throttle timers wait for an open window (Shell OnHide pauses and invalidates pending timers; Show resumes). Incoming posts are still stored while closed. perf_audit closed/min: Refresh 0, After 0.

**Guild tools self-check (new, `UI/SelfCheck.lua`):** `/gg tools` or Settings → Check guild tools.
- Opens every page through Shell.ShowTab under pcall, watches the stored lastError, then returns to your tab.
- Reads the roster count, your rank (guild master / officer / member), and Allowed / Not allowed from the game's Can* flags.
- Checks that the Officer tab is shown only to officers, that the Officer page stays closed to members, and that the Officer MOTD, info and invite buttons are enabled exactly as the game allows.
- Shows the sharing status. Results are OK / Note / Problem in plain words, and all good pages fold into one line.

**Check panel and What's new (new, `UI/Checks.lua`):** one lazy modal overlay inside the Guild Gate window, in the same style as the tour (#000000 dim, Lita inset, gilt rule, frameless glow), with three views. What's new shows once per version on open after an update (account.whatsNewSeen); new installs see the tour and the note is marked seen. Settings → What's new or `/gg new` reopens it. Settings gains Check sharing / Check guild tools (blue) / What's new buttons with help text. Theme adds `crimsonBright` for readable "Problem" words. Shell adds CurrentTab / GetNavButton.

**Tests:** harness has 39 new a34 checks (send codes, throttle burst, retry/give-up, closed-window queue, dedupe, park/replay/cap, version compare and notices, secret guards, check PASS / partial / alone / not-sent / no-guild / cancelled, answer rate limit and order, closed-window answers, 255-byte fit and checksum round trip, self-check for GM / member / mismatch / no guild, What's new once, slash commands, Settings buttons).

## 0.1.0-alpha.33 — November 14, 2026 (Week 2 update, release Friday November 27, 2026)

Week 2 of the plan: a Blizzard-native look for Guild Gate, a first-time welcome tour, and spoiler-free story mode. Every alpha.32 performance fix is intact (the window is still built on first open, still does no work while closed, and open-window refreshes are still capped at one per second). Every alpha.26 performance guard and alpha.30 secret-value guard is intact. The outer Questing Gate frame is unchanged. Folder, saved data and the GWYS sync prefix are unchanged. This build was not installed and not uploaded from the build machine.

**Native look (the same touches Questing Gate beta.32 got, written for Guild Gate):**
- Selected rows use the game's own quest-title glow (`Interface\QuestFrame\UI-QuestTitleHighlight`, gold, added) between two raised gilt rules; hover uses the same glow, softer. The old flat sapphire row and nav washes are gone.
- The active tab carries a raised gilt rule along its foot plus a soft glow on the lit plate. The active filter pill's 2px flat bar is now the gilt rule art.
- Text is whole-pixel (`Theme.WholePixel`) at every text scale, with a #000000 edge on every style, so it no longer blurs at 90% / 110%.
- Buttons and pills: the 3D face was only the middle half of the art band, so a 26px button showed a 13px sliver with the 12pt label spilling off it. The art now bleeds above and below (the soft shadow falls outside), so the face fills the control and the label sits on it.
- Member detail: Rank / Zone / Status share one line each (gold label, white value), so the public and officer notes are readable instead of squeezed to nothing; the Edit button no longer covers the "Public note" title. The flat four-square "M" medallion is replaced by the game's class crest, frameless, on a soft class-tinted glow.
- Members table: "Class" is centred over the class icon and "Lv" over the numbers (they ran together as "ClassLv"); the column header bar is #000000 over a gilt rule; header hover glows. The online marker is a soft glow, not a flat green square.
- Home: the icon-button hover is a soft glow, not a gold square behind the icon (an icon-in-a-box); activity and request rows glow on hover; the request badge is a round amethyst glow, not a flat square.
- Settings: grouped under gold section titles on gilt rules (Reading and sound / Story and tour / Window and guild / Saved data and help). Check boxes are the Guild Gate 3D check art with the whole row clickable and glowing on hover. The text-size slider is a gilt track with a jewel thumb (it was a flat blue square on a flat bar).
- Activities and Requests empty pages: the message sits centred in a recessed well instead of a line of text on bare black. The Activities sync line has room to read in full.
- Activity cards: the description now shows as a tooltip on the title.

**Welcome tour (new):** six short steps, shown once the first time Guild Gate opens: Welcome; Your guild at a glance; Plan things together; Your helper addons (a read-only check for Questing Gate, TomTom and Guild Roster Manager — found / installed, off / not installed); Spoiler-free story mode (with its switch); If something looks wrong (/gg, Key Bindings, /gg resetpos, "Local so far", /gg caps). Skip on every step, Back / Next / Done, step dots. It lives inside the Guild Gate window (no native window), is built only when first shown, and costs nothing while hidden. "Seen" is stored account-wide outside the settings table, so "Restore personal settings" does not replay it. Settings → "Show the welcome tour" reopens it any time.

**Spoiler-free story mode (new):** anyone writing a guild post can wrap a story spoiler in `[spoiler] ... [/spoiler]` (an unclosed tag hides to the end). With story mode on (the default) Guild Gate shows "[spoiler hidden]" in its place in the message of the day, activity titles and notes, help requests, and the Chronicle. Turn it off in Settings or in the tour to read everything. Nothing is deleted: stored and synced text is unchanged and edit boxes always show the full text. Secret values are never scanned.

Tests: luacheck 31/31; harness 290 checks pass (new: tour lazy at login, first-open once, step clamp, helper check safe, Skip/Done marks seen, reset keeps seen, reopen; Story.Mask on/off/unclosed/uppercase/stray close/nil/number/secret; GW_STORY dispatch; selected-row glow between gilt rules; whole-pixel fonts). perf_audit: closed-window minute unchanged from alpha.32 (Refresh 0, CreateFrame 0, SetText 0, OnUpdate 0, After 0); open-window minute unchanged (Refresh 61, coalesced to 1/s). Previews are rendered from the real frame tree (`qa/render_frames.py`).

## 0.1.0-alpha.32 — November 13, 2026

A performance pass on top of alpha.31, after Scott reported the game still lagging badly with Guild Gate alpha.31, Questing Gate beta.30, RareScanner, QuestieDB, TomTom and Bagnon running (WoW at 3.7 GB RAM and heavy CPU minutes after launch). Every alpha.31 visual is intact. Every alpha.26 performance guard is intact. Every alpha.30 secret-value guard is intact. The outer Questing Gate frame is unchanged. This build was not installed from the build machine.

A harness simulated minute (noisy GUILD_ROSTER_UPDATE at 4/s, foreign CHAT_MSG_ADDON at 20/s, GWYS at 2/s, UPDATE_BINDINGS at 2/s, FRIENDLIST_UPDATE at 1/s, PLAYER_GUILD_UPDATE every 10s, GUILD_EVENT_LOG_UPDATE every 5s) found:

- While the window is closed, alpha.31 was already nearly idle: zero Shell.Refresh, zero CreateFrame, zero OnUpdate, zero SetText. The remaining closed-window work was a 0.15s After timer on every roster event (240/min, only to discover the window was still closed), a second cache invalidate, Chronicle.IngestNative on every GUILD_EVENT_LOG_UPDATE, and building the entire 1100×640 shell (307 frames, 1370 textures, 229 font strings) at login even if the player never opened it.
- While the window is open, alpha.31 rebuilt the full UI about four times a second (248 Shell.Refresh, 249 ShowTab, 496 RefreshEmblems, 11,958 SetText, 17,174 SetPoint, 498 Members.All per simulated minute). The 0.15s "debounce" did not cap the rate — other addons calling GuildRoster drove a full ShowTab (hide every page, re-point nav, rewrite lastTab, refresh the page) at event rate. That is the Guild Gate hotspot that can hitch with a decorated 1100×640 window. It is not the 3.7 GB of RAM: that is consistent with Questie / RareScanner / the client itself. If the window is closed and the game is still chewing CPU after this build, the cost is outside Guild Gate.

Fixes: defer Shell.Create until first Show; no roster After / IngestNative / Refresh while closed (Invalidate only); open-window refreshes coalesce to at most one per second (leading edge, then 1.0s minimum); Shell.Refresh paints the visible page only and calls RefreshEmblems once; Theme.SetText skips identical text; LayoutNav skips a no-op re-point; SetLastTab skips a same-id write; pruneSeen is actually called; sentLog is a 32-entry ring; peers older than 24 hours are dropped from SavedVariables. The a26 UPDATE_BINDINGS already-set path, 1.5s GuildRoster throttle and FRIENDLIST non-registration are unchanged.

## 0.1.0-alpha.31 — November 13, 2026

A frameless-icon and label-fix pass on top of alpha.30, after Scott set a firm rule that icons must never sit in boxes or frames, and after he called the button and tab text wonky in Questing Gate (fixed there in 2.0.0-beta.30). Every alpha.26 performance guard is still intact. The alpha.30 secret-value guards are still intact. The outer Questing Gate frame is still bit-identical. This build was not installed from the build machine.

The alpha.29/30 HD icons sat in a transparent well with a gold rim, so at 18–24px each mark still looked like a tiny picture trapped in a tile. Every Guild Gate icon is rebuilt from the original 1024 JPEGs as a frameless painted glyph: the subject is punched and sharpened, given a crisp 2px #000000 outline, a soft #000000 drop shadow and a subtle gold glow. There is no beveled rim and no opaque well; the corners are fully transparent. Glow sheets are unchanged. TGA encoding is unchanged (uncompressed 32-bit BGRA, bottom-left, TRUEVISION footer). Accept and deny icon-buttons no longer sit in a gold-bevelled box — they are the glyph alone, with a (1, −1) pressed offset.

Button, pill, tab and header-plaque labels use a native-sized 12pt (pills 10pt) gold face with a thin #000000 outline — no blurry double-emboss from a copied GameFontNormal shadow. Each control grows to fit its label inside the 3D cap (inner padding, glyph width included) and never shrinks below the caller's width. Text is optically centred on the face, with the usual (1, −1) pressed offset.


## 0.1.0-alpha.30 — November 13, 2026

A Forever secret-value fix on top of alpha.29, after Questing Gate hit "attempt to compare local '?' (a secret string value, while execution tainted by ...)". Every alpha.26 performance guard is still intact. The outer Questing Gate frame is still bit-identical. This build was not installed from the build machine.

Forever marks some Blizzard strings (unit names, zone, chat, tooltip, guild roster names and notes, MOTD) as secret. Tainted addon code cannot compare them, take their length, use them as table keys, or string-match them. Guild Gate already had a `Compat.Plain` guard, but it only checked `issecret`, which this client does not have — so the guard was a no-op and a later `name == ""` or `table.sort` would throw. The live API is `issecretvalue` (and `canaccessvalue`). `Compat.IsSecret` / `Plain` / `SafeEqual` / `SafeLess` / `SafeLower` / `SafeFind` / `SafeLen` / `SafeBool` / `NamesEqual` now use that, and skip secret values instead of erroring.

Call sites were also doing the compare *before* Plain (notably `GetMember`, `GetPlayerGuildInfo`, `GetGuildName`, `GetRankName`, `GetGuildInfoText`'s `Plain(a) or a` leak, roster sort and search, name-matching, whispers, ClassColor table keys, private-note keys, and Sync's addon-message sender and payload). Those now Plain first. `Theme.AsText` and `Layout.FirstNonEmptyLine` skip a secret rather than measuring or drawing it. There was no global `seterrorhandler` hook; there still is not — our handlers use xpcall/pcall.


## 0.1.0-alpha.29 — November 13, 2026

A client-fidelity fix on top of alpha.28, after Scott installed alpha.28 and compared a fresh World of Warcraft start to the alpha.28 Home preview. Every alpha.26 performance guard is still intact. The outer Questing Gate frame is still bit-identical. This build was not installed from the build machine.

TGA encoding was not the cause. A strict header check of all 73 Media TGAs found the same format as the outer frame that rendered correctly in Scott's screenshot, and as Questing Gate's working textures: uncompressed truecolor (type 2), 32-bit BGRA, bottom-left origin, 8-bit alpha, power-of-two, at most 1024, nearly all with a TRUEVISION-XFILE footer. Inset knots, tab plates, header plaques and the gold close/help discs all appeared in-game, so the client was reading the new Pillow-saved sheets.

The missing card titles were a WoW layering bug. `JewelCard` drew the title FontString and header icon on the card frame, while `Lita.HeaderStrip` is a child Frame. A child Frame always paints over its parent's textures and FontStrings, regardless of DRAWLAYER, so the opaque plaque covered "Guild Message", "Upcoming Activities", "Requests" and "Online Members" (only a faint ghost showed through). The Pillow preview composites in call order and still showed the titles. The title and icon are now parented to the header strip, on OVERLAY, so they sit on the plaque.

The blank nav-tab icons were a contrast problem, not a failed SetTexture. The alpha.27/28 icons sat in an opaque black well inside a heavy bronze frame (about 90% opaque, mean luma about 27). At 20px on a dark tab that collapses to an empty dark square; at 128px and in a 2× preview they still looked fine. They are rebuilt from the original 1024 JPEGs with a transparent well, a thinner bright gold rim, a gold silhouette outline, and lifted gold midtones and highlights, written with an uncompressed 32-bit BGRA encoder matching the working outer-frame TGAs. Glow sheets are unchanged. Nav icons display at 24px.

Close and help were the correct gold discs from alpha.28, just 22px — they looked tiny next to the corner ruby at the client's 1× scale (the preview is 2×). They are 32px, still clear of the gem and of the 'Guild Gate' plaque.

The "plain square" in the Home banner (and the hanging crest) is the live guild tabard inside `Theme.CreateGuildEmblem` — a black plate and a thin metallic chrome rim. The preview had painted a decorative hanging lion flag the client never uses. That is not a missing texture. Inner frames looking thinner than the preview is the same 1× vs 2× scale difference; the Celtic-knot corners and two-step rails are the alpha.28 art, and they did render in-game.

Colour rules are unchanged: no grey, black is exactly #000000, no ivory or parchment. Sheet names, sizes and caps are unchanged, so the QG.INSET contract is the same as alpha.27/28. Questing Gate can keep the sheets it is porting; they do not need a re-encode for the client to read them. The layering bug and the dark icon wells are Guild Gate Lua and icon processing, not a shared TGA-format problem.



## 0.1.0-alpha.28 — November 13, 2026

A colour pass on top of alpha.27, for Scott's firm rule: no grey anywhere — use metallic silver or gold instead. Every alpha.26 performance guard is still intact. The outer Questing Gate frame is still bit-identical. This build was not installed from the build machine.

The close and help discs were dull pewter. They are now warm burnished gold-bronze, with a clear top-left specular and a bright gold X and question mark, in the same family as the outer-frame gold. The pressed state is a darker gold.

The inner-frame Celtic-knot corners and rails were leaning grey-brown in the Home preview. `inset.tga` is warmer, more clearly metallic bronze-gold: weathered and recessed, with gold highlights on the lit ridges, still a moderate shine, ruby kept. `inset_silver.tga` is no longer brown pewter; it is a bright metallic silver with cool highlights and a sapphire.

The "black" button (`btn_black.tga`) was muddy brown leather. It is now a true #000000-based glossy black lacquer face with a gold bevel trim and a tight gold studio highlight. The pressed state is a darker well with the same gold rim. The blue, crimson and purple buttons are unchanged in character (jewel faces, gold rims).

A scan of every shipped TGA (except the outer Questing Gate frame, which we do not touch, and the photographic activity thumbs) gold-graded remaining low-chroma mid-tones on the scrollbar, scroll arrows, tab plate, pills, header plaque, divider, input well, glyphs and gloss overlay. Black is still exactly #000000. Sheet sizes and caps are unchanged, so the QG.INSET contract is the same as alpha.27.


## 0.1.0-alpha.27 — November 13, 2026

The held art pass, on top of the alpha.26 performance fix (every one of those guards is still in). This is the look Scott asked for after alpha.25: HD 3D icons, inner frames that feel closer to how WoW's own guild and character windows are built, and the rest of the chrome made more 3D.

The icons replace the old flat line-art. They are original 3D-rendered, painterly game icons — a chapel for Home, a pair of helms for Members, a sealed petition, a chronicle book, an officer's shield, a settings gear, a calendar, a hunting horn for the MOTD, lanterns for who's online, a treasury chest, and so on — with consistent top-left lighting, weathered bronze and jewel tones, and a small beveled dark-bronze frame (the quill on the MOTD card is standalone, with no frame). They ship as 128×128 TGAs, sharpened so they still read at 16–24px.

The inner frames are no longer a bright gold bar with a tiny gem. They use heavier, darker, aged bronze with a worn patina, a two-step bevel, and a stronger black cast shadow onto the leather well so the panel looks inset. The corners are chunky sculpted Celtic-knot pieces, each with a recessed ruby (sapphire on the silver sheet), not a small gem dot. The art is original. The glow is kept low. Display corners are 32px on a normal panel (20px on a short one), from a 256×256 sheet with a 96-texel cap.

Buttons, the close and help discs, input wells, header plaques, filter pills, the scrollbar thumb and track, scroll arrows, tabs and dividers are the same family: raised bevels and a drop shadow for things you click, a carved-in well for things you type in, a pressed state on buttons and discs, lighting from the top-left. Close and help are sculpted bronze discs with a raised metal X and question mark, not a flat glyph on a GoldBevel. The main buttons use our own sheets instead of the native UIPanelButton template. Filter pills use a raised bronze capsule instead of a GoldBevel. The MOTD card carries the standalone quill.

The outer Questing Gate frame is unchanged. Every alpha.26 performance fix is intact: the J-key override still applies once at login and after combat, UPDATE_BINDINGS only re-applies when J is not already GUILDGATE_TOGGLE, the diagnostic log still keeps only the latest apply, GuildRoster is still throttled, and a hidden window is still not rebuilt. J, the Guild/Social micro-button and `/gg` still work. Black is still exactly #000000. There is no grey, ivory or parchment. Sublevels stay between -8 and 7. The native guild window still never opens. This build was not installed from the build machine.

Questing Gate can drop in the following sheets under its QG.INSET contract (same file names). The inset and silver sheets are now 256×256 with a 96-texel cap (QG will need to use those constants, or the corners will clip): `inset.tga`, `inset_silver.tga`, `panel_fill.tga`, `panel_header.tga`, `gold_divider.tga`, `panel_well.tga`. The widget sheets, same names as before plus two new ones, are: `btn_black.tga`, `btn_blue.tga`, `btn_crimson.tga`, `btn_purple.tga`, `btn_glow_black.tga`, `btn_glow_blue.tga`, `btn_glow_crimson.tga`, `btn_glow_purple.tga`, `close.tga`, `help.tga` (new), `input.tga`, `sb_track.tga`, `sb_thumb.tga`, `scroll.tga`, `pill.tga` (new), `tab_plate.tga` (new). This build does not edit Questing Gate.


## 0.1.0-alpha.26 — November 13, 2026

A performance fix on top of alpha.25. Scott was seeing the "AddOns experiencing a large number of errors" popup and bad lag on the installed alpha.22. The cause was a feedback loop on the J-key override.

Guild Gate binds J with SetOverrideBinding so it opens Guild Gate instead of the native guild window. On this client, SetOverrideBinding itself fires the UPDATE_BINDINGS event. The handler treated every one of those events as "bindings changed, apply again," and each apply also scheduled two more passes a moment later. The routine ran constantly. The diagnostic block in GuildWaystationDB (method, overrideSet, actionJBefore, actionJAfterOverride, overrideList) was appended over and over.

This build applies the override once at login, and once after combat if it had to wait (PLAYER_REGEN_ENABLED). On UPDATE_BINDINGS it re-applies only when GetBindingAction("J") is not already GUILDGATE_TOGGLE, with a re-entrancy guard so an apply cannot retrigger itself. The diagnostic log keeps only the latest apply, not a growing list of copies. An existing SavedVariables file that already has a long apply log is trimmed the next time the addon loads.

A pass over the rest of the addon did not find another loop of this kind. GuildRoster is requested at login, on a guild change, and after a promote, demote or remove — not on a timer. That request is now also throttled to once every second and a half. The roster-update event already refreshed the UI only when the window was open; the same "only if open" rule is now used for a guild change and a new MOTD, so a hidden window is not rebuilt. Guild-channel sync already had a hello cooldown and a staggered dump. The Chronicle is already capped at 200 entries. List rows are already pooled. Repeated Lua errors are counted once and no longer reprint the same red chat line on every pass.

The inner-frame art, HD 3D icons and 3D widgets planned for this number are held for 0.1.0-alpha.27 so this fix can ship on its own. Alpha.25's look is unchanged. The outer Questing Gate frame is unchanged. J, the Guild/Social micro-button and `/gg` still work. Black is still exactly #000000. Sublevels stay between -8 and 7. The native guild window still never opens. This build was not installed from the build machine.

## 0.1.0-alpha.25 — November 13, 2026

Scott's note on alpha.24 was that the inner frames were better, but they still looked like a website frame, not a game one. This build keeps everything from 24 and redesigns the inner-frame art so each panel reads as a recessed game well.

The gold trim is no longer a flat 12-pixel stroke. It is a raised, two- or three-tone metallic gold lip with a few pixels of thickness: a highlight along the outer top and left, and a shadow along the outer bottom and right. Inside the lip, a pure-black (#000000) falloff along the top and left makes the well look sunk, and a faint metallic highlight sits on the bottom and right inner edge. The four corners are small original cast-metal pieces — a beveled plate, a gold bezel, and a tiny faceted gem — so they are not plain right angles. This is our own art, generated for this addon, not a stock Blizzard border.

Card titles sit on an engraved dark-metal header plaque with gold edges and ends that fade gold-to-dark, instead of a hairline under the label. The well is filled with a dark leather and stone grain (never a flat fill, never ivory or parchment), darker toward the edges. Inside a panel, rows are separated by fading gold dividers rather than a box around every subsection. Picture slots and list trays use a quieter recessed well, so a gold frame is not stacked inside another gold frame.

The New Activity editor's date and time row is also fixed. Each of Date, Time, and Capacity (0 = no limit) has its own label above its own box, evenly spaced, with nothing overlapping. Date and Time are joined into the existing "when" text when you Post. The Title field no longer sits on the gold rule; the same title-versus-rule overlap is fixed in the Requests editor. Other forms (Invite, Officer, Settings) did not have colliding side-by-side labels.

The outer Questing Gate frame is unchanged. J, the Guild/Social micro-button and `/gg` are unchanged. Black is still exactly #000000; there is no grey, ivory or parchment. Sublevels stay between -8 and 7. The native guild window still never opens.

Questing Gate still uses its own copies of the older inset sheets (`QuestingGate/media/inset.tga` and `inset_silver.tga`, via `QG:LitaInset`). Those were the files Guild Gate shared with QG through alpha.24; they will get the same new inner-frame treatment in a later QG pass. This build does not edit Questing Gate.


## 0.1.0-alpha.24 — November 13, 2026

A second polish pass on the tabs and states that alpha.23 spent less time on: the Activities and Requests editors, Requests, Chronicle, Officer, Settings, the invite pop-up, empty states, tooltips, scrollbars, tab hover, and text that was getting cut off.

Empty Activities, Requests, Chronicle and Officer-without-permissions pages no longer show a lone white label. Each has a designed empty state: a gold title, a thin gold rule, and a wrapped white body, centred in the page (or, on Chronicle, in the middle of the gold list inset, not sitting on its trim).

Tooltips use the same gold inset and #000000 dark-stone fill as the inner panels, not a plum plate with metallic chrome. Their height is measured from the wrapped text, so a long tip is no longer clipped and a short one is no longer a tall empty box.

Scrollbars on lists and on Settings sit inside the 12-pixel gold trim. Alpha.23's inset left the thumb sitting on the lip.

The left-hand tabs now answer the mouse: hover lights a quiet dark plate and brightens the gold label; the selected tab keeps the stronger plate. Filter pills (Activities, Requests, Chronicle, and the editors) get a gold underline when selected and the same hover, and they are no longer forced into a width that truncated labels such as "Crafting" and "This addon". Category pills in the Requests editor wrap onto a second row instead of shrinking.

The Activities and Requests editors are a little taller, with the heading 20 pixels down (clear of the gold corners), a gold rule under the title, and the Post and Cancel buttons 20 pixels up from the bottom. The role-picker menu is large enough that its 12-pixel inset no longer covers the buttons. Request card titles, meta and body stretch to the Offer button instead of being cut off at a fixed 420 pixels. Chronicle entry bodies can wrap to two lines; the timestamp column is wider so "from a guild member" is not chopped.

The Invite to Guild pop-up had the group-invite tooltip as its title ("Invite this member to your group (not to the guild)."). It now says "Invite to Guild", with the short help "Invite the current target, or type a name.", and is sized and padded so the heading sits inside the gold trim.

The outer frame is unchanged. J, the Guild/Social micro-button and `/gg` are unchanged. Black is still exactly #000000; there is no grey, ivory or parchment. Sublevels stay between -8 and 7. The native guild window still never opens.


## 0.1.0-alpha.23 — November 13, 2026

Inner borders first, then a more in-game look that is still our own.

Every inner panel — Home cards and the banner, the Members roster list and the member-detail panel, activity and request cards, the activity and request editors, the invite pop-up, the Settings page, Chronicle and request lists — now uses one gold inset. That inset is our own 12-pixel nine-slice (`inset.tga`), the same sheet Questing Gate's L-window insets use, over a pure-black (#000000) underlay and a quiet dark-stone DialogBox fill. The fill is inset 3 pixels so it sits inside the gold lip. There is no glossy wash on the trim, and the four-layer 1-pixel GoldBevel is no longer stacked on top of a panel that already has an inset. Those two things were what made the inner borders look doubled, uneven, or muddy.

Theme.ApplyInset, JewelCard, list frames and the member-detail panel all go through that single path, so thickness and alignment match from tab to tab. Content sits 14 pixels in from the edge so it never collides with the 12-pixel corners. Section dividers in the roster are a single gold hairline, never grey. Small widgets (the help button, nav pills, Sign Up) still use a simple gold rim; they are too short for a 12-pixel inset.

The look is meant to feel like a native WoW window — the same materials, inset depth, GameFont-style gold titles, and panel-button shapes — but the art and the layout stay ours. We did not drop stock Blizzard tooltip or dialog frames onto the cards, and we did not reskin any of the game's own windows. The outer frame is unchanged from Questing Gate 2.0.0-beta.19 and Guild Gate 0.1.0-alpha.19: gold filigree rails, jewel corners, bottom gem, gold plaque, and the LITA rosette crest. Black is still exactly #000000; there is no grey, ivory or parchment.

Alpha.22's J key, Guild/Social micro-button, `/gg`, sublevel clamp (-8..7), and show-path diagnostics are unchanged. The native guild window still never opens. Friends, Who and Raid are still not taken over.


## 0.1.0-alpha.22 — November 13, 2026

Scott installed alpha.21 (confirmed version, Bindings.xml present, `/reload` at 9:56 AM PT, SavedVariables rewritten 9:56) and **none of J, the Guild/Social micro button, or `/gg` opened Guild Gate**. The window itself was failing during construction: Questing Gate beta.19's chrome, which we copied in alpha.19, calls `CreateTexture` with sublevel **-9** on the interior fill, and this client errors with `CreateTexture(): Sublevel must be between -8 and 7`. That error was silent (Config.wtf has no `scriptErrors` CVar). The harness previously accepted any sublevel, so the crash never showed up in tests.

- **Every texture sublevel is clamped to -8..7.** `GW.ClampSublevel` wraps every `CreateTexture`, `SetDrawLayer` and four-argument `CreateFontString` call. The illegal -9 on the QG fill becomes -8; the DialogBox fill above it is also -8 and is still created second, so it still paints on top. Visuals are otherwise unchanged.
- **The harness now errors the same way the client does** if a sublevel is out of range, so this cannot slip through again.
- **The show path is wrapped in `xpcall`.** If construction or show still throws, a **red chat message** is printed and `GuildWaystationDB.diag.lastError` stores the error, stack, timestamp and where it happened. `/gg`, J and the Guild button all go through this path and will still try to show whatever of the frame was built.
- **Primary J path is `SetOverrideBinding(owner, true, "J", "GUILDGATE_TOGGLE")`**, pointing at the Bindings.xml command whose body calls `GuildWaystation_ToggleBinding` (defined at load time, also set on `_G`). The click-button override is the fallback. `SetBinding` is never used. J is still taken when unbound or bound to a guild/social action, and left alone if the player bound it to something else. Re-applied on `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` and `UPDATE_BINDINGS`, out of combat. The Guild/Social micro-button path from alpha.20 is kept. Native guild window still never opens. Friends, Who and Raid are still not taken over.
- **Persistent diagnostics in `GuildWaystationDB.diag`.** After a `/reload` and a press of J or `/gg`, read `WTF/Account/<account>/SavedVariables/GuildWaystation.lua` and look at the keys listed in the verification ledger (lastApply, lastToggle, lastError, toggleCount, toggleByPath, applyLog, toggleLog, eventsFired).

Schema 2 and proto 1 are unchanged. The alpha.19 Questing Gate outer frame is unchanged aside from the sublevel clamp.


## 0.1.0-alpha.21 — November 13, 2026

Scott installed alpha.20 (only one GuildWaystation folder, SavedVariables written at 9:45 AM PT, `replaceGuildKey=true`) and J still did not open Guild Gate. The reason is that he uses default Forever (1.12-era) bindings: `WTF\Account\ANHELIC\bindings-cache.wtf` is 35 bytes and contains only `modifiedclick NONE AUTOLOOTTOGGLE`. On Vanilla / Forever, J is not bound to any guild action by default (the social key is O; there is no `TOGGLEGUILDTAB` on J). Alpha.20 only overrode keys it found already bound to a guild or social command, so it never attached an override to J. The Guild/Social micro-menu path from alpha.20 and the alpha.19 Questing Gate outer frame are unchanged. Native Blizzard windows are not reskinned. The native guild window still never opens. Friends, Who and Raid tabs are still not taken over.

- **J is always overridden when it is unbound.** `SetOverrideBindingClick` is applied to J unconditionally whenever J has no binding, or is bound to a guild/social action (or our own "Toggle Guild Gate" binding). If the player has bound J to something else that is not empty and not guild/social (for example Jump), J is left alone. Any other keys found bound to guild or social actions are still overridden as well. `SetBinding` is never used — override only. The override is re-applied on `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` and `UPDATE_BINDINGS`, out of combat, with a short delayed pass; in combat it is queued.
- **The click button responds to a 1.12-style key click.** Forever's override click may arrive as LeftButton down, up, or both. The button is a plain `Button`, shown off-screen at zero alpha (some 1.12 clients do not deliver a click to a hidden button), registered for both down and up, and a short debounce makes one physical press toggle only once. OnMouseDown and OnMouseUp go through the same debounce.
- **"Toggle Guild Gate" appears in Key Bindings.** A `Bindings.xml` under its own `GUILDGATE` header (not Questing Gate's header) adds that entry. The file is not listed in either TOC, so the client auto-loads it once. This is an extra, optional bind — J is still taken by the override, not by `SetBinding`. (The FrameXML.log line about `QUESTINGGATE` being loaded more than once is Questing Gate's, not this addon's.)
- **`/gg diag` shows what J is bound to and whether our override is on it.** The lines are `GetBindingAction(J): ...` and `override J: active` or `override J: not active`.

Schema 2 and proto 1 are unchanged.


## 0.1.0-alpha.20 — November 13, 2026

Scott's note on alpha.19 was that pressing J does not open Guild Gate. This release makes both the J key and the Guild/Social button on the bottom action-bar menu reliably open Guild Gate, every time, out of combat (and safely queued in combat). The alpha.19 Questing Gate outer frame is unchanged: gold filigree rails, jewel corners, bottom gem, gold plaque, LITA rosette, hanging tabard, 1100×640. Native Blizzard windows are not reskinned. The native guild window still never opens. Friends, Who and Raid tabs are still not taken over.

- **J opens Guild Gate, whatever name the key is bound to.** Forever typically binds J to `TOGGLESOCIAL` or `TOGGLEGUILDTAB`, which often calls `ToggleFriendsFrame()` with no tab. Alpha.19 only took that path over when it already knew the Friends window was on the guild tab, so J did nothing (or showed the native social window) when the selected tab was Friends or unset. The hook now opens Guild Gate for a nil or unknown tab, and still leaves `ToggleFriendsFrame(1)` (and Who / Raid) alone. Every guild-related binding name we know of is discovered — including through `GetBindingAction("J")` — and is bound to our click button. Bank, calendar, and a J bound to something else (for example Jump) are not stolen.
- **The Guild/Social micro-menu button always opens Guild Gate.** That is Vanilla / Forever's `SocialsMicroButton` on the bottom bar, and later-client names (`GuildMicroButton`, and so on). It no longer depends on which Friends tab was last selected. A dedicated Friends button still does not steal Friends / Who / Raid.
- **The key override is re-applied on login, after a reload, and after keybind changes.** Alpha.19 only registered for `UPDATE_BINDINGS` the first time the hook was installed, and only at `PLAYER_LOGIN`. If bindings were empty then, or `UPDATE_BINDINGS` had already fired, the override list stayed empty and J was never stolen. This build re-applies on `PLAYER_LOGIN`, `PLAYER_ENTERING_WORLD` and `UPDATE_BINDINGS` (and once more after a short delay), all out of combat. In combat the refresh and the open are queued and flushed when combat ends.
- **A single keypress cannot open and immediately close the window.** The click button is a plain `Button` (not `SecureActionButtonTemplate`, which can swallow OnClick), it registers only for "up" clicks (not down-and-up), and a short debounce ignores a second fire from the same press. Toggle and micro hooks are themselves guarded so they are not stacked twice.
- **Old backup folders may have been a contributing cause.** Fifteen `GuildWaystation-backup-*` and `QuestingGate-backup-*` folders were sitting in the AddOns directory until they were deleted at 9:29 AM PT on November 13, 2026. Duplicate copies of this addon would each hook the same toggle and could open then close Guild Gate on one press. Those folders are gone; this build still makes the J and button paths robust on their own.

Schema 2 and proto 1 are unchanged.


## 0.1.0-alpha.19 — November 13, 2026

Scott's note on alpha.18 was that the border was not the same one used for Questing Gate. This release puts the exact Questing Gate 2.0.0-beta.19 outer frame on Guild Gate's own window. Native Blizzard windows are not reskinned. Alpha.17's full replacement of the game's guild window, and alpha.18's native buttons, close X, checkboxes, scrollbars and dark-stone insets, are unchanged.

- **The outer frame is Questing Gate's.** The DialogBox border and DialogBox header from alpha.18 are gone. In their place are the gold filigree rails, jewel corners, bottom gem, gold plaque and top-center LITA rosette crest from Questing Gate's Art.lua, at the same scale (0.5) and crest size (110) the Quest Log L window uses, with the same drop math so the medallion only overlaps the plaque's top ornament, never the title. The title is "Guild Gate" in white, the same treatment as "Quest Log." The hanging guild-tabard shield from the approved mockup stays on the left.
- **The art is our own, copied from Questing Gate.** The rail, corner, gem, plaque, crest and gloss textures were re-copied from `/workspace/wow-addon/QuestingGate/media` into this addon's Media folder (they were already byte-identical) so Guild Gate never depends on Questing Gate being installed. Questing Gate was only read, never edited.
- **The fill matches QG beta.19.** A pure-black (#000000) underlay with the game's dark-stone DialogBox background, inset to the rails. The usual parchment is not used, because it is ivory. FriendsFrame four-piece art is not used.
- Everything else from alpha.18 is kept: native red/gold UI-Panel buttons (disabled is dim gold, never grey), the native panel close X, the game's checkboxes and scrollbars, gold-edged dark-stone insets, the fixed 1100×640 window, the approved-mockup layout (left nav, Home banner and 2×2 cards, in-window member detail, Activities picture cards), and the always-on replacement of the game's guild window.

Schema stays 2. Folder, SavedVariables and the `GWYS` prefix are unchanged. This build was not installed and was not uploaded. Prior alpha zips were left untouched.



## 0.1.0-alpha.18 — November 13, 2026

Scott asked for Guild Gate's own window to look as if Blizzard had built it into WoW Forever, while keeping our jewel corners, bottom gem and crest. Native Blizzard windows are not reskinned. Alpha.17's full replacement of the game's guild window is unchanged.

- **The chrome is a Blizzard DialogBox.** The black marble and gold LITA rails are gone. The frame is a tiled, gold-trimmed DialogBox (the art that was already visible on Forever in 0.1.0-alpha.4), with a dark-stone fill and a DialogBox header banner for the "Guild Gate" title, in the game's gold GameFont. FriendsFrame four-piece art is not used — it failed to load on Forever in alpha.5 and left a bare rectangle. If DialogBox art is missing, a gold rim and a black #000000 plate still keep the window visible.
- **The jewel corners, the bottom gem and the hanging crest stay.** They sit on the DialogBox as ornaments. LITA colour is only a subtle gold accent (selected-tab edge, inset trim). There is no purple glow and no purple pill.
- **Widgets follow the Character / Guild / Spellbook language.** Buttons are the red/gold UI-Panel button (gold GameFont text; disabled is dim gold, never grey). The close button is the native panel X. Checkboxes and scrollbars use the game's own art. Cards and lists are dark-stone insets with a gold tooltip-style border, not purple cards. Filter pills and the left nav (still a vertical column, from the approved mockup) are gold-edged dark plates when selected. Parchment was not used, because the usual parchment is ivory, which is not allowed; insets are dark stone on #000000.
- The window is still a fixed 1100×640 with the same generous layout: hanging shield, left nav, Home banner and 2×2 cards, in-window member detail, Activities picture cards.

Schema stays 2. Folder, SavedVariables and the `GWYS` prefix are unchanged. This build was not installed. Prior alpha zips were left untouched. Native windows are not reskinned and are still fully replaced by Guild Gate.



## 0.1.0-alpha.17 — November 13, 2026

Scott asked for Guild Gate to fully replace the game's own guild window, and for that window never to be able to open — not from a keybind, the micro-menu, a slash command, or a button of ours. Native windows are not reskinned. The LITA jewel corners stay.

- **The original guild window cannot be opened.** The "Original guild UI" button is gone, and Settings no longer has an option to turn the replacement off. `/gg orig` (and `/gg original`, `/gg blizzard`) open Guild Gate, not the game's window. A leftover helper that used to bypass the replacement now opens Guild Gate too.
- **Every path that would show the native guild frame is intercepted.** The existing J-key override, Toggle* hooks and micro-menu hooks stay. On top of those, GuildFrame, CommunitiesFrame, and the Friends frame's guild tab are watched: if they show, they are hidden and you are sent to Guild Gate. Friends, Who and Raid tabs are left alone. The guild bank and guild calendar can still be opened from Officer when the client allows it.
- **Combat-safe.** During combat we do not hide or show protected frames. The hide and the open are queued, and when combat ends the native window is hidden and Guild Gate opens (or closes, if that was the queued action).
- **The gem frames are unchanged.** The LITA jewel corners and bottom gem stay. Native Blizzard windows are not decorated or restyled.

Schema stays 2. The leftover `replaceGuildKey` setting, if it is still in a saved store, is ignored. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.16 — November 13, 2026

Scott asked to rename the addon to Guild Gate. This is a name-only release: the look, the fixed 1100×640 window, and every function from 0.1.0-alpha.15 are unchanged.

- **The name you see is now Guild Gate.** The gold title in the addon list, the notes under it, the gold plaque on the window, chat prefix lines, slash-command help, tooltips, and Settings all say Guild Gate. The README and this changelog use the new name too.
- **`/gg` opens the window.** `/gw` and `/guildwaystation` still work, so anything you already type or bind still opens it. `/guildgate` works as well.
- **Your saved data and sharing with older versions are unchanged.** The addon folder is still `GuildWaystation`, the SavedVariables names are the same, and guild messages still use the `GWYS` prefix, so a friend still on an older build can share activities and requests with you.

Schema stays 2. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.15 — November 13, 2026

Scott installed 0.1.0-alpha.14 and asked for work to keep going on the functional side: compare the approved mockup and the product spec against what actually works, and fill the gaps, without a visual redesign. The window stays a fixed 1100×640, the LITA look is unchanged, and schema stays at 2.

- **Activity cards show who signed up.** Each picture card lists the names on the run (and a role, if someone chose one). The count is still N/capacity; if there is no cap, it just says how many signed. You can still Sign Up and Withdraw, and the organizer still cannot withdraw — they cancel instead. A full activity still blocks new sign-ups.
- **Optional roles on dungeon runs.** Sign Up on a Run asks Tank, Healer, Damage or Any. A Role button lets you change it later. Roles are shared with other Guild Gate users in a way that older alpha.12–14 clients still understand (they see the names, and ignore the extra role field).
- **Quiet, optional reminders.** When you log in, if you are signed up for an open activity, a single chat line reminds you — at most once a day per activity, never a guilt message, and never a calendar alarm (an activity's "when" is still just text). Settings has a toggle to turn this off.
- **Home Requests matches the mockup.** If you posted a request and someone has offered help, the Home card shows a green check and a red X to approve or deny, using the existing icons. If you can help, Offer or Withdraw is on the row. Upcoming Activities on Home can be signed up for or withdrawn from without switching tabs.
- **You can withdraw a help offer.** On the Requests page (and on Home), the person who offered can take it back. That is shared with other Guild Gate users. Only that person can withdraw their own offer — a message that pretends to be them is refused.
- **Chronicle keeps its history, and can show guild news from the game.** Addon events were already saved (up to 200, on this account, for the current guild). Chronicle now also reads the game's own guild event log when that API exists, labels those lines "from the game," and will not invent a story if the client cannot provide one. Filters: All, This addon, The game. Settings has "Clear local Chronicle"; game news can be read again after a clear. Private notes, officer notes and whispers are still never recorded.
- **Settings that were saved but unused now do something, where it is honest to.** Interface sounds play a short confirmation when you sign up, offer help, or a reminder is shown (and can still be turned off). The reminders toggle is new and defaults to on. Reduced motion is still saved for a later visual pass — this window has no animated effects to reduce without changing the look. Text size, window position and the "open Guild Gate instead of the original guild window" option already persisted, and still do.
- **Members whisper, group invite, inspect and notes were already working** in alpha.14 and were left as they are. "Member Since" is on the mockup; the game does not give a join date we can trust, so it is not invented.

Schema stays 2. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.14 — November 13, 2026

Scott installed 0.1.0-alpha.13 and asked for work to keep going — still function only, no visual redesign, window still a fixed 1100×640. This pass audits every page and button, hardens guild sync, and makes the Members list fully usable.

- **Every page was audited.** Home, Members, Activities, Requests, Chronicle, Settings and Officer were checked for stubs, unwired buttons and Lua-error risks. Activities, Requests, Chronicle, Settings and Officer were already wired from alpha.12; leftover harmless aliases were left in place. A bad incoming guild message can no longer throw into the UI. Multi-line edits on a member's notes are not overwritten if a roster refresh arrives while you are typing.
- **Guild sync is harder to break.** Duplicate messages are ignored (they no longer rewrite a record or add a second Chronicle line). An older revision cannot overwrite a newer one. A member who logs in late asks for the current state, and online authors (and anyone holding a record whose author is offline) resend what they have, staggered and rate-limited so a login wave does not flood the guild channel. Messages that will not fit in 255 bytes shrink the description (and other trailing fields) cleanly, or are not sent at all — they are never cut mid-message, which used to corrupt them. Outbound messages stay 0.2 seconds apart, the queue is capped, and a snapshot request will not fire again for six seconds.
- **Deletes on the wire are officer-or-author only.** The organizer can still cancel their own activity or close their own request. An officer's cancel or close is now accepted by other members (it was previously ignored, because only the author's name was trusted). A regular member's cancel of someone else's post is refused, including a forged close that puts the author's name in the message body. Locally, MOTD or invite permission alone is no longer enough to delete another member's post — that follows the same officer rule as the Officer tab.
- **Members: sort, filters, detail, and online/offline.** The Online-only checkbox and the rank dropdown are real controls, not hidden stubs. Clicking a column header (Name, Rank, Class, Level, Zone, Status) sorts the table; clicking again reverses the order. The member detail panel on the right stays open on the selected person, and a GUILD_ROSTER_UPDATE refreshes their Online/Offline status (and the list) without dropping them. If a filter hides that person they still show in the panel; if they leave the guild the panel closes. Roster refreshes are debounced and only redraw the window when it is open.

Schema stays 2. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.13 — November 12, 2026

Scott tested 0.1.0-alpha.12 in game. This pass is function-only: the alpha.11/12 LITA look is kept, the window stays a fixed 1100×640, and the default text size is unchanged. The six things he reported are fixed.

- **J opens Guild Gate.** The guild key (whatever is bound to TOGGLEGUILDTAB, TOGGLESOCIAL, TOGGLEGUILD, and the other guild toggle names on this client) is hooked two ways: the existing `hooksecurefunc` path, and a `SetOverrideBindingClick` on a named button so the key opens GW directly. Bindings are refreshed on UPDATE_BINDINGS and never applied in combat (the refresh waits until combat ends). `/gw diag` reports which path last fired (override, hook, micro, or named function). The original guild UI button still bypasses the replacement.
- **The Officer tab is hidden unless you are actually an officer.** Invite and MOTD permission are not enough — many guilds give those to every rank. The guild master always sees it. So does anyone who can view or edit officer notes, or who has officer-chat listen or speak. If you are on Officer when those powers go away, you are sent to Home. The Home guild-message editor is only clickable if the game grants CanEditMOTD.
- **Text size actually changes all Guild Gate text, live and consistently.** The Settings control is 80%–130% in 5% steps (shown as a percent), saved on the account, default 100% (the current size, which Scott said is fine). Every FontString and edit box follows it; applying the scale twice no longer compounds; returning to 100% restores the default. Rows and columns grow with the type so nothing overflows at any step. The window itself does not resize or scale.
- **Officer multi-line edits scroll** inside their boxes, so a long guild-info text no longer spills past the rim.
- **Home banner tagline.** The first non-empty line of the guild-information text is shown. Leading blank lines are skipped, which is why the motto could look empty even when the game had one.
- **Home Online Members** show the real level and zone, fitted inside the list so they are no longer cut off as "...".
- **Members Status** (the header and the Online/Offline values) sits inside the table. The Zone column is no longer forced wide enough to push Status off the right edge.

Schema stays 2. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.12 — November 12, 2026

Scott asked for the guts to be fully working, with visual design later. The alpha.11 LITA look is kept. This release is a functional one: a larger fixed window, truncation fixes, and working Activities, Requests, Chronicle, Officer, and guild sync.

- **Fixed size.** The window is 1100×640 (clamped to UIParent with a margin if the screen is smaller). Window scale and any resize grip are gone. A leftover saved scale from an earlier alpha is ignored and reset to 1. Text size, reduced motion and the other personal settings stay.
- **Spacing and truncation.** Nav buttons, cards and table rows have more room. Members columns are wide enough for names, "Traveler" / "Guild Master", "Hillsbrad Foothills" and "Offline" without cutting off. Rank uses the same row font as the other columns. The Home online list and the guild message have more width and wrap room.
- **Activities are real.** Officers can post a New Activity (title, type, when, where, description, capacity). Members can Sign Up and Withdraw. The organizer (or an officer) can cancel. Filter pills still work. Cards show a live count. Nothing is invented.
- **Requests are real.** Any guild member can post a request. Others can Offer help. The author Approves or Denies each offer, and can Close the request. Officers can close stale ones.
- **Sync between guild members.** Activities and requests are shared over the `GWYS` addon-message prefix on the GUILD channel (255-byte conservative cap). Private notes, officer notes and whispers are never sent. A player may only sign up or withdraw themselves. Only the organizer's cancel is trusted from the wire. Status is honest: local, waiting for a peer, sharing with N peers, or unavailable if the client has no addon messages.
- **Chronicle.** A log of activity and request events this client has seen (created here or received over sync). It is not a complete guild history.
- **Officer.** When the game grants officer permissions: MOTD and guild-info editing, Invite to Guild, native bank and calendar, and cancel/close of addon activities and requests. Rank promote, demote and remove stay on the Members panel. Without those permissions the page says so honestly.
- **Guild invite** is on Settings and the Officer page (it had no button after the Home action row was removed).
- Schema stays 2. Shared activities, requests and the chronicle live in a new guild-scoped table in the account SavedVariables; older saves simply start empty. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.11 — November 12, 2026

A real **layout rebuild** to match Scott's approved mockup (`reference/scott-approved-mockup.png`). Alpha.10 was rejected as "still the alpha.9 layout with a tabard pasted on." The Questing Gate LITA chrome, live tabard read/rosette fallback, art rules, and Forever-safe Lua are kept. The window is no longer 900×700 with a horizontal tab row.

- **Window** is 860×436 (compact, same proportions as Scott's ~863×437 screenshot), not 900×700.
- **Left vertical nav** (~148 px): icon + label for Home, Members, Activities, Requests, Chronicle, Officer, Settings. The active item is a purple glowing rounded pill with a gold edge. The hanging shield crest (live guild tabard) sits at the top of that column and breaks above the frame.
- **Title plaque** is always "Guild Gate", with the QG pointed-ornament plaque. Small ? and X buttons sit on the top-right rail, clear of the TR gem. There is no centre medallion and no "members online" line under the title. **Original Guild UI** lives in Settings.
- **Home**: header strip (live-tabard hanging flag, guild name, first line of guild info as the tagline, painted twilight-castle art on the right), then a **2×2 grid of cards** — thin gold border, #000000 fill, gold title with an icon: Guild Message, Upcoming Activities, Requests (count badge, accept/deny when there are real requests), Online Members (class icon, name, level, zone, green dot). The bottom Bank/Calendar/Invite/Chat button row is gone.
- **Members**: header "Members (N Online)" with a search box on the right, a table (Name, Rank, Class icon, Lv, Zone, Status with a green dot), a "Showing X of Y" footer with a `< 1 / 5 >` pager (8 rows per page), and the **detail panel inside the window on the right** (not a pop-out): portrait, name, level/class, online, rank, zone, member-since when the roster has it, note, and a row of action icon buttons.
- **Activities**: header with All / Events / Runs / Social filter pills and horizontal picture cards (painted thumb on the left, title, type, time, purple Sign Up + count on the right). Live data is not invented; the friendly empty state shows until a real activity store exists. Mockups use Scott's example rows, labelled as example data.
- Live tabard reading is unchanged (C_GuildInfo.GetGuildTabardInfo, GetGuildLogoInfo, GetGuildTabardFileNames, GetGuildTabardFiles, SetLargeGuildTabardTextures / SetSmallGuildTabardTextures; paint is cleared first; rosette only if the read fails). Mockups show a gold lion rampant on crimson — clearly not the tree from the design mockup.
- Schema stays 2. This build was not installed. Prior alpha zips were left untouched.


## 0.1.0-alpha.10 — November 12, 2026

Scott asked that both the top-left shield crest and the Home header banner show the player's **own guild tabard** (emblem, emblem colour, border, and background colours), read live from the game, and never the tree from the design mockup. The LITA rosette is only the fallback if that read fails. All alpha.9 polish (MOTD gap, pop-out LITA chrome and spaced rows, close-button placement) is kept, as is the approved Questing Gate frame.

- **Top-left hanging shield.** A 68×88 crest hangs from the top rail, clear of the top-left corner gem and of the centred plaque. It is window chrome, so it appears on every tab. `Theme.CreateGuildEmblem` (`kind = "hanging"`) paints the live tabard through `Compat.ApplyGuildTabard`.
- **Home header banner.** Below the tabs: the same live tabard on the left, the real guild name, and the guild-information motto. The twilight-castle painting is right-side atmosphere only — it is never used as the guild symbol. If the player is not in a guild, the banner is hidden and the hanging crest shows the rosette.
- **Live read.** `Compat.GetGuildTabard` / `ApplyGuildTabard` try, in order: `C_GuildInfo.GetGuildTabardInfo`, `GetGuildLogoInfo`, `GetGuildTabardFileNames`, `GetGuildTabardFiles`, then `SetLargeGuildTabardTextures("player", emblem, background, border)` and `SetSmallGuildTabardTextures`. A question-mark or empty result falls back to `Media/rosette.tga` (the same bytes as Questing Gate's crest). Previous paint is cleared before a new apply, so a later failed read cannot leave a stale tabard looking successful. The top-center medallion keeps the same live path (`kind = "crest"`).
- **Mockups** use a clearly different example tabard — a gold heraldic lion on a deep crimson field with a gold border — on the hanging shield, the medallion, and the Home banner. Captions explain the live read. This example is review art only; the addon never ships it or the design-mockup tree as a guild symbol.

Schema stays 2. Forever-safe hooks, no grey, black #000000, All Rights Reserved, and "do not install" are unchanged. Prior alpha zips were left untouched.


## 0.1.0-alpha.9 — November 12, 2026

Three polish fixes on the approved Questing Gate frame look, from Scott's alpha.8 review. All other alpha.8 behaviour is unchanged.

- **Home MOTD gap.** The Message of the Day inset was a 96-px box with a large empty band under a typical wrapped MOTD, before Online Members. The inset is now 56 px (about four wrapped lines, then a scroll) with an 8-px gap, and the saved height goes to the online list so the sections flow.
- **Member details pop-out.** The panel is a smaller-scale LITA frame (`Lita.Decorate` at 0.36, no crest, a "Member" plaque, jewel corners and a bottom gem) — the same black-and-gold chrome as the main window. Labels are clear gold / white value rows (Rank, Zone, Status, notes) with generous vertical rhythm. The close button sits on the inner rail, clear of this panel's corner gem. The pop-out is 320×650, still fully outside the right edge, and still only on Members.
- **Close X.** The main-window close matches Questing Gate: size 28, CENTER at TOPRIGHT −37, −39, so it sits on the inner rail and no longer crowds the top-right ruby gem.

Schema stays 2. Forever-safe hooks, no grey, black #000000, All Rights Reserved, and "do not install" are unchanged. Prior alpha zips were left untouched.


## 0.1.0-alpha.8 — November 12, 2026

Scott approved a rebuild so Guild Gate uses the **same window frame as Questing Gate's quest log**. The QG art kit (black marble, gold rails, jewel corners, plaque, rosette crest, purple section bars, gold LITA buttons, gold scroll bars, gold input and close) was copied into Guild Gate's own `Media/` folder. Questing Gate was only read, never edited, and the addon never depends on QG being installed. Both are All Rights Reserved to Scott Hinojosa.

This also fixes the hypercritical issues from his alpha.7 screenshots:

- **Chrome.** The "flat debug panel" (plain black box, thin lines, no texture) is gone. The shell is a plain frame decorated with the same LITA chrome QG uses (`Lita.Decorate`, the same offsets as `QG:Decorate` at scale 0.5). Pages are filled with purple section-header bars and gold-rimmed insets.
- **Crest.** The tiny generic feather in the corner is gone. The guild tabard (emblem plus colours) sits in the **top-center medallion**, the same slot as QG's rosette. `GetGuildTabardFiles` / `GetGuildTabardFileNames` / `C_GuildInfo.GetGuildTabardInfo` / `SetLargeGuildTabardTextures` are tried in that order. If the result is missing or a question-mark placeholder, the QG rosette (`Media/crest.tga`) is shown instead.
- **Original Guild UI.** A clear gold LITA button in the header row, under the plaque and left of the close button, never buried behind the title.
- **Text size.** Fonts follow QG's quest-log sizes: plaque 22, section 16, body 13, labels 13, buttons 13, help 12 (Highlight, not HighlightSmall). Readable at default scale.
- **MOTD.** Shown in full, wrapped, in a scrolling inset. There is no max-lines cutoff; a long message scrolls, with a visible gold LITA scrollbar.
- **Members list.** Real class icons from `Interface\Glues\CharacterCreate\UI-CharacterCreate-Classes` and `CLASS_ICON_TCOORDS` (with a TargetingFrame fallback). Zone and Note columns like the native roster. A full-height scrolling list, no "7 of 7" pager. The mystery yellow-square column is gone; status is the words Online (in class colour) or Offline (metallic ice-silver).
- **Buttons and dropdowns.** Gold-rimmed LITA buttons (the same `btn_black` three-slice as QG's "Zoom Out" / "Browse"). Dropdowns are a LITA button that opens a real `UIDropDownMenu` (QG's Filter pattern), with the previous menu as a fallback if that template is missing.
- **Tabs.** A purple section-bar tab row inside the frame, under the header, with full readable labels, equal widths and a gap, so "Chronicle" is never overlapped. Coming-soon tabs (Requests, Chronicle, Officer) are visible and dimmed.
- **Developer wording** is off the screen. Empty states are "No activities yet. Officers can post one with New Activity." and "No join or rank requests right now."
- **Settings** fits inside a scroll frame that fills the host, with a visible gold LITA scrollbar.

The window is **900×700**, movable and scalable. The member pop-out still opens only on Members, fully outside the right edge, and closes on tab change. Native guild replacement, the Original UI fallback, Forever-safe hooks (font before SetText, no SetHighlightTexture(nil)), no grey (metallic silver / white), black #000000, and All Rights Reserved are unchanged. Schema stays 2. This build was not installed. Prior alpha zips were left untouched.

Mockups at `mockups/*-0.1.0-alpha.8.png` composite the real QG media files (our own art) with labeled example data, then were self-critiqued against the list above.

0.1.0-alpha.7 — November 12, 2026

Scott tested 0.1.0-alpha.6 in game and said "no where near right." Visual direction is on hold until he re-sends his own mockup; this pass only fixes the functional bugs visible in his four screenshots. The look is not redesigned.

- **Member detail pop-out.** It was showing on every tab, half-hidden behind the main frame, with an empty "?" portrait and clipped text. Cause: `Members.RefreshList` forced the panel visible whenever the player was in a guild (even with no one selected), it was parented to the shell so changing tabs did not hide it, and it was anchored at TOPRIGHT −33 (the 1.12 GuildMemberDetailFrame inset) so it sat under the DialogBox edge. It now shows only on Members when a member is selected, is anchored fully outside the right edge with an 8 px gap (220×360), has a close button, hides the portrait when empty, and closes on tab change.
- **Settings overflow.** "Print diagnostics to chat" and "Leave guild" sat outside the frame, over the tabs. The settings page is now a scroll frame that fills the host; those actions scroll into view and stay inside the window.
- **Footer overlap.** The "Local only — sharing between members comes in a later release." line sat on the tabs. That persistent footer is removed. Combat / queue messages still appear, in the title band, and only when they apply.
- **Activities empty state.** Two identical "No activities" panes and a "Later release" footer are replaced with one heading and one wrapped message.
- **Chrome branch.** The window still looks like a plain dark DialogBox (no PortraitFrame). `/gw diag` (and `/gw caps`) now prints a `Chrome:` line: which template CreateFrame accepted, how it was painted, where the close button came from, and the per-template ok/FAIL attempts, so Scott can tell us what Forever actually has. The look is not changed in this pass.
- **Original Guild UI.** It sat in the content's top-right, on top of the half-hidden member panel and in the header. It is now in the title bar, immediately left of the close button, with the title shortened so they do not overlap, and clear of the pop-out.
- The layout test now also requires: the pop-out fully to the right of the frame, the settings viewport inside the host, and Original UI clear of the title, close, portrait and pop-out. Behavioural tests cover pop-out open/close on tab change.

Schema stays 2. Behaviour otherwise, Forever-safe hooks, QG, ARR and "do not install" are unchanged. Prior alpha zips were left untouched.



## 0.1.0-alpha.6 — November 12, 2026

Scott tested 0.1.0-alpha.5 in game. The window rendered as a tiny plain dark rectangle with an orange close X: the FriendsFrame / GuildFrame four-piece art did not appear at all. MOTD, the Online Members header and its summary overlapped; the online rows overlapped Requests; the bottom buttons overlapped ("Original guild UI" covered "Invite"); and the tabs crowded under those buttons. The 67-member roster loaded fine. Pressing Guild Bank printed "The guild bank could not be opened. This client may not provide it, or it is not available here."

Root cause of the missing art: Decorate used vanilla 1.12 texture paths (`Interface\\ClassTrainerFrame\\UI-ClassTrainer-TopLeft`, `Interface\\FriendsFrame\\GuildFrame-BotLeft`, and the matching TopRight / BotRight pieces). Forever is a modern-client-based classic (Interface 16001) and those paths do not load. SetTexture failed silently. Alpha.5 had also removed the DialogBox backdrop that was visible in alpha.4, so there was no fallback chrome — only a bare frame, a close button, and overlapping text.

- The shell is **640×512**, movable, and scaled with the UI-scale setting. Size is set with SetSize, SetWidth and SetHeight.
- Chrome prefers a real Forever / modern-classic template, tried at CreateFrame time in this order: **ButtonFrameTemplate**, **PortraitFrameTemplate**, **PortraitFrameTemplateNoCloseButton**, **BasicFrameTemplateWithInset**, **BasicFrameTemplate**. If every template fails, the window uses a **DialogBox border and a dark background** (the same DialogBox art that was visible on Forever in alpha.4). A last-resort 2px gold rim is painted if even SetBackdrop fails. The frame is never invisible.
- The 1.12 four-piece paths are no longer used as chrome.
- Home is rebuilt from a shared **Layout** module: MOTD box (fixed height, wrapped, max 3 lines, truncated), a scrolling online list, then Requests, then four equal-width red buttons. Every FontString has a width, height, wrap and max-lines. "Original Guild UI" sits at the **top-right**, under the close button, not in the bottom row. Tabs hang **below the frame edge**, like CharacterFrame.
- A harness **layout test** computes every rect at 640×512 and fails on overlap or on text wider than its box (6 px/char for GameFontNormalSmall, 8 for GameFontNormal).
- **Guild Bank** and **Calendar** are probed at runtime. If there is no frame, no toggle and no LoD addon, the button is dimmed (still mouse-enabled for the tooltip) with "Guild bank isn't available in this realm" / "Calendar isn't available in this realm", and the click is silent. If the API exists but the window does not open, the player is told "Visit a guild vault to open the guild bank." The old chat error is no longer printed.
- Schema stays 2. Tabard / rosette, replacement, Original UI fallback, Forever-safe hooks, QG untouched, ARR to Scott Hinojosa are unchanged. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.5 — November 12, 2026

Scott's feedback on alpha.4 (installed on his PC, alpha.3 backed up there): "the design is ass" and "use the ingame window looks if you must." This pass drops every custom-drawn frame and uses the stock FriendsFrame / GuildFrame construction from classic FrameXML.

- The shell is a **384×512** FriendsFrame / GuildFrame, not a 680-wide DialogBox. Chrome is the game's own four art pieces at their **native 256×256 and 128×256 sizes**, never stretched: guild-tab `Interface\ClassTrainerFrame\UI-ClassTrainer-TopLeft/TopRight` plus `Interface\FriendsFrame\GuildFrame-BotLeft/BotRight`, with Character / Friends pieces as fallback.
- A **60×60 portrait** sits at TOPLEFT (7, -6), in the hole already cut into the TopLeft art. No extra MiniMap ring and no custom gold rim. The guild tabard (rosette fallback) is the only LITA touch.
- The title is **GameFontNormal** at TOP (0, -18), sitting in the gold banner that is part of the top art. No separate header plaque. The title is the guild name, as FriendsFrame.lua does it.
- **One UIPanelCloseButton**, 32×32, at the FriendsFrame offset TOPRIGHT (-30, -8).
- Bottom tabs are **CharacterFrameTabButtonTemplate / FriendsFrameTabTemplate**, first tab at BOTTOMLEFT (11, 47), overlap -14. Disabled upcoming tabs use dim metallic-silver text, no "soon" badges.
- Buttons are **UIPanelButtonTemplate** (the red Forever buttons, texcoords 0–0.625 / 0–0.6875 from UIPanelTemplates.xml). Scroll, check and dropdown use the native templates. List rows use `Interface\QuestFrame\UI-QuestTitleHighlight`.
- The castle painting is **gone** from Home. No custom rivet border, no GoldBevel on the main window. Member detail is a **GuildMemberDetailFrame**-style 212×270 DialogBox popout at TOPRIGHT (-33, -28), which is how the real guild window shows a member.
- Schema stays 2. Behaviour, native-window replacement, Original UI fallback, Forever-safe hooks and ARR to Scott Hinojosa are unchanged. This build was not installed. Prior alpha zips were left untouched.



## 0.1.0-alpha.4 — November 12, 2026

Visual rebuild so the window belongs in a classic-era WoW client. Scott's feedback on alpha.3 (installed on his PC) was that it still looked like a website app, not a Blizzard game. Icons and borders were fine; the overall web-app feel was the problem. Functionality is the same Phase 1 slice (native-window replacement, tabard, Forever-safe hooks, schema 2). This is a chrome and layout pass, not a jump to Activities sync.

- The shell is a **DialogBox** panel (~680×512): `UI-DialogBox-Background` and `UI-DialogBox-Border`, a gold `UI-DialogBox-Header` title bar, a **round portrait slot** at the top-left holding the player's guild tabard (LITA rosette fallback), and **exactly one** `UIPanelCloseButton`. The QG corner jewel that created a second close in alpha.3 is gone. The hanging-banner-plus-plaque stack is gone; the portrait is the emblem.
- Navigation is **classic bottom folder tabs** (CharacterFrameTabButtonTemplate). Requests, Chronicle and Officer are disabled tabs with **dim metallic-silver** text — never grey, and with no "soon" badges crowding the labels.
- Buttons are **UIPanelButtonTemplate** (red/gold Blizzard buttons) with full labels, so the clipped header-strip captions of alpha.3 are gone. Bank, Calendar, Invite, Chat and Original Guild UI sit as a row of standard buttons on Home. Scrollbars, checkboxes and dropdowns use the native templates. Fonts are **GameFontNormal** (gold), **GameFontHighlight** (white) and **GameFontNormalLarge** for titles — not custom web fonts.
- Panels are dark DialogBox / tooltip insets with thin gold-metallic edges (`UI-Tooltip-Border`). No rounded-corner cards, no web drop shadows, no flat coloured rectangles, no cream parchment fills. LITA accents stay subtle: midnight blue, crimson and purple tints on pure black, metallic gold and silver.
- Icons come from `Interface\Icons` (INV_*, Spell_*, class) in standard square `UI-Quickslot2` frames.
- Home is a single Blizzard-panel layout: framed twilight-castle banner, MOTD inset, Friends-style online list, honest Requests inset, full-label action buttons.
- Members is a QuestLog / GuildFrame list|detail: inset roster, inset detail, native-looking pager buttons, standard action buttons.
- Activities is a QuestLog list|detail with a dropdown filter (not pills), a framed painted thumb, and Sign Up as a UIPanelButton. The live addon still does not invent activities.
- Schema stays 2. The 0.1.0-alpha.1, 0.1.0-alpha.2 and 0.1.0-alpha.3 zips were left untouched. This build was not installed as part of this work.



## 0.1.0-alpha.3 — November 12, 2026

Visual rebuild to a premium WoW-addon frame. Functionality is the same Phase 1 slice; this is a look-and-layout pass, not a jump to Activities sync.

- Ornate gold-bevel frame, title plaque, hanging guild banner, and a vertical **icon nav** with a **glowing purple pill** on the selected tab.
- Home is a **2×2 jewel-card grid**: a castle banner card with the painted twilight castle, a Message of the Day card (still click-to-edit when permitted), a Requests card (honest empty in the live addon; check/X appear in the labeled mockup only), and Online Members with class icons from the real roster.
- Gold-trim **deep plum** card headers with icons. Panel fills are jewel plum, never olive or khaki, never grey.
- Secondary actions (bank, calendar, invite, chat, original UI) moved to a compact **icon header strip**. The invite icon opens a small name box; bank and calendar still open the native windows. No big text-button rows.
- Members: roster table with class icons and a status column, a **portrait medallion** (class jewel, not a photoreal face) on the detail card, and a **pager**. Promote, demote, notes and the other native actions remain.
- Activities is a real tab with filter pills and an honest empty state. The live addon still does not invent activities. The mockup shows example cards with the painted thumbs and purple Sign Up buttons, clearly labeled EXAMPLE DATA.
- New gold line-art icons in `Media/Icons/` (64×64 BLP-safe TGAs). Schema stays 2. The 0.1.0-alpha.1 and 0.1.0-alpha.2 zips were left untouched.



## 0.1.0-alpha.2 — November 12, 2026

Phase 1 continues: Guild Gate replaces the native guild window by default, keeps every native guild function this phase covers reachable, and takes on the WoW × LITA look.

- Native-window replacement is **on by default** (guild key J, micro-menu, `ToggleGuildFrame`, Friends guild tab). A Settings option turns it off. The Original guild UI button is a safety valve that bypasses the replacement and opens the real native window.
- Hooks use `hooksecurefunc` and optional micro-button `HookScript` only. The addon never assigns to `Toggle*` globals and never uses `SetOverrideBinding`, to avoid tainting secure key bindings. Friends is not stolen when the tab is not the guild tab, or when the tab cannot be determined.
- Opens, closes and native-frame hides are queued in combat and flushed when combat ends.
- The crest, the hanging banner and the Home header show the player's own guild tabard when the client provides it. If it does not, they show the LITA 9-loop rosette, copied (not edited) from Questing Gate into `Media/rosette.tga`.
- Native functions stay reachable from Home, Members and Settings, gated by actual `Can*` permissions: guild invite, guild information text, open guild bank, open guild calendar, promote, demote, remove (with a confirm), leave guild (with a confirm), and editing public and officer notes. Bank and calendar open the native windows; they are not reimplemented.
- Polish: the online count is no longer repeated under the Home title; private notes are clipped inside a fixed box; buttons have a real metallic gold and silver sheen; the footer sits inside the frame.
- SavedVariables schema 2. An alpha.1 account store (default `replaceGuildKey` off) is migrated to on. Alpha.1 was not installed.
- LITA-styled tooltips, dropdowns, and Yes/No confirms (StaticPopup interaction, LITA chrome).
- Painted Home header: a twilight castle (`header_twilight_castle.tga`, 1024×512). The left third fades to black so text sits on the left and the castle reads on the right.
- Painted activity thumbnails for open-world, dungeon and social types. `Theme.ActivityThumb` picks one by the activity's type. `C.ActivityCard` uses that helper. The live addon does not invent activities just to show the pictures.

## 0.1.0-alpha.1 — November 12, 2026

First playable slice for World of Warcraft Forever (Interface 16001).

- New addon: Guild Gate, a guild home and roster workspace.
- Home: real guild name, message of the day (with write rights respected), online count, quick actions, and honest empty states. Activities are described as coming later, not filled with sample events.
- Members: virtualized roster, search, sort, online and rank filters, a detail panel, Whisper / Invite / Inspect, and private local notes kept separate from public and officer notes.
- Settings: personal scale and text size, reduced motion, the original-UI button, and an option (off by default) to open this window with the guild key.
- Activities, Requests, Chronicle and Officer tabs are labeled "coming soon."
- Compatibility adapter around every client API; COMBAT_LOG events are never registered; font is set before SetText; SetText is given strings only.
- Slash commands `/gw` and `/guildwaystation`.
- No libraries bundled. No install and no upload with this package.
