# Third-party and reused material

Guild Gate 0.1.0-alpha.2 bundles no Ace, LibStub, ChatThrottleLib, or other addon libraries.

## LITA Astral fonts — SIL Open Font License 1.1

- `Media/Fonts/LITA-Astral-Text.ttf` — LITA Astral Text, a modified derivative of Libre Caslon Text. The copy in this folder has its OpenType GSUB table removed so ligatures are off. The branding original was not edited.
- `Media/Fonts/LITA-Astral-Titling.otf` — LITA Astral Titling, an original design, no base font.
- Full license: `Media/Fonts/OFL-LITA-Astral-Text.txt`.

Libre Caslon Text: Copyright (c) 2012 The Libre Caslon Text Project Authors (https://github.com/impallari/Libre-Caslon-Text).
Modifications and Titling: Copyright (c) 2026 Lost in the Astral LLC.

These fonts stay under the SIL OFL 1.1. They are not covered by the addon's All-rights-reserved license.

## Frame textures copied from Questing Gate

The gold-rail corners, edges, plaque, crest, gem, gloss, buttons, input, inset, scrollbar and similar files in `Media/` were copied on November 12, 2026 from Questing Gate's `media/` folder, by the same owner, without editing the Questing Gate originals. The marble background was not copied (this addon uses a pure black fill).

`Media/rosette.tga` is a later, byte-identical copy of Questing Gate's title-crest (`QuestingGate/media/crest.tga`), taken the same day, used only as the fallback guild-banner symbol when the player's tabard is not available. `Media/crest.tga` is the same bytes and remains the addon's identity icon. Questing Gate's files were only read; their modification time is unchanged.

Questing Gate art is all-rights-reserved. The copies here are used only in Guild Gate, for the same owner. See `Media/MEDIA-SOURCE.txt`.

## Candidates not bundled (Phase 2 and later)

These were named in the handoff as libraries to evaluate, not as dependencies of this slice:

- Ace3, LibStub, CallbackHandler
- ChatThrottleLib
- LibGuildSync (previously identified as MIT; recheck repository, license and Forever support before any use)

None of their code is included in this release.

## Painted illustrations

The Home header (twilight castle) and the three activity thumbnails (open world, dungeon, social) were prepared for Guild Gate on November 12, 2026. They are all-rights-reserved with the addon. Source JPEGs are kept in the project `art-in` folder and are not in the shipped zip. The in-game copies are power-of-two 32-bit TGAs in `Media/`. See `Media/MEDIA-SOURCE.txt`.
