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

# Current hotfix status — 0.1.0-alpha.42.2

The November 15 hotfix fixes large snapshot truncation, hotfix-version detection and guard ordering. Focused checks pass; the real two-player WoW sharing check remains open. Keep the prerelease designation.

CurseForge was checked by the parent worker: project 1802778 is approved and the existing 0.1.0-alpha.42.1 file is approved as **Beta**. The historical “nothing uploaded” statements below describe earlier build-machine activity; they are not the current project status. This .42.2 working copy has not yet been published by this reviewer.

# Release readiness — Guild Gate (Week 22, out-of-alpha week)

The plan says: "Leave alpha once sharing is proven, the new look is in, and the approved extras have landed." This build is labelled **0.1.0-alpha.42**, as asked, and is ready to be the release candidate.

| Condition | Where it stands (alpha.42) |
|---|---|
| The new look is in | Done in earlier builds and kept unchanged. |
| The approved extras have landed | Done: the Guild Gate items scheduled through Week 22 are built, including the calendar board, roster builder, wishlist, crafting directory, attendance, to-do board, trophy wall, spotlight, recruiting, mentors, polls, welcome card, and the Chronicle and other-addons work in this build. |
| Sharing is proven | Covered in the harness (/gg check, all ops round-trip). The **two-player in-game check is still open** (see Docs/verification-ledger.md, "In-game"). |
| CurseForge page | Drafts are in release/ (curseforge-description.md). Nothing has been uploaded from here. |

To leave alpha after the in-game check: set `GW.VERSION` and both TOC `## Version` lines to the public version (for example `0.1.0`). Move the harness version pins to match, rebuild, and upload. Folder, saved variables, GWYS prefix, sync proto 1 and Interface 16001 stay the same, so players keep their data.
