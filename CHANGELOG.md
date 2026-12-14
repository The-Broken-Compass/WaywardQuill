# Changelog

All notable changes to The Wayward Quill. Newest first. Releases up to 0.9.5 target WoW: Forever (Interface 16001); 0.10.0 onwards ships one package for Forever and Retail.

## [0.13.29] - beta, Forever and Retail

Upstream released 0.13.3 to 0.13.29 as paired Forever and Retail builds, last shipped in the Broken Compass Composer Recovery collection. The Lua is identical in both apart from the version and edition, so this stays one package.

### Added

- Guided help: in-game lessons (`/quill tutorial`) with search, replay, a reminder when you finish and adjustable text size (`/quill text 100`, `125`, `150`).
- Workshop (`/quill workshop`): an NPC compendium you copy into adventures, living encounters with goals, choices and outcomes, and sending a handout to a player who reviews it in `/quill offers`. Offers expire after five minutes.
- Creator Library (`/bccreator`): reusable adventure templates, modules, encounters and BCRS1 rulesets.
- Chat composer: prepare a passage or roll, pick the channel, then send. Native mouse selection by default with an assisted fallback, and an explicit retry if chat refuses.
- Scene Director and scene atmosphere for GMs.
- Connected Compass (`/bc`): a shared hub for the installed Broken Compass addons with title search, review shortcuts and notices. Shift-right-click any Broken Compass minimap button.
- Roleplay Card bridge to Quiet Horizon, and profile companions: create a local sheet draft from MyRolePlay, MSP or TRP3 and see cached public RP names in character cards and encounter rosters. Nothing is written to a profile or shared on its own.
- Key bindings (`Bindings.xml`).
- Player docs in the addon folder: `START-HERE.txt`, `REFERENCE.txt`, `ROLEPLAY-CARD.txt` and `COLLECTION-START.txt`. Where Forever and Retail differ, both versions are in the one file.

### Changed

- Book-style windows with right-edge bookmarks; overlapping windows stack properly, resize from the corner and close without losing saved work.
- Forever routes messages by full character name, with legacy aliases; Retail keeps realm handling.
- `README.txt` is upstream's again.
- Upstream QA notes for these releases are in `docs/qa/`.

## [0.13.2] - beta, Forever and Retail

Upstream released 0.10.1 to 0.13.2 as paired Forever and Retail builds. The Lua is identical in both apart from the version and edition, so this stays one package.

### Added

- Quest Designer (0.11): `/quill quests` opens it, no campaign needed. Objectives (talk, investigate, choice and freeform), optional dice checks, success and alternate endings, and a playtest mode that never sends anything or touches live campaigns. Quests travel as WQQ1 packages; see `Examples/LanternCrossroads-Quest.wqq`.
- Campaign Builder (0.12): `/quill builder` lays out chapters from saved quests, with side quests, a finale and prerequisites, then builds a live adventure from the design. See `Examples/CompassBeneathTheTide.wqc`.
- Adventure Journal (0.13): `/quill journal` keeps a player's rewards, abilities, conditions and discoveries, with or without a character sheet. Adding an entry to a sheet always shows the result first. `/quill publish` lets the GM write public updates for the group.
- Campfire Tales bridge (with Campfire Tales 0.2.11 or later): turn a permitted tale into a quest draft, see which quests came from which tale, and send a public recap of a finished quest back to Campfire Tales as a Private draft.
- Quiet Horizon bridge (with Quiet Horizon 0.5.1 or later): `/quill horizon` or Horizon illustrations in GM tools opens the illustrations linked to the selected campaign, quest, scene, encounter or module. No progress, story text or notes go across.

### Changed

- Text editing (0.10.1, 0.10.2): drag selection, Shift-click, double-click, copy, cut and paste now work in every multiline field, including the Player sheet fields. Read-only previews stay read-only.
- Upstream QA notes for these releases are in `docs/qa/`.

## [0.10.0] - beta, Forever and Retail

Upstream released this as 0.10.0-forever.1 and 0.10.0-retail.2. The Lua was already identical apart from the version and edition, so the two are now one package.

### Added

- Adventure hub: a persistent last GM playthrough, ordered chapters with checkpoints, independent fresh runs, and pause / complete / archive status. `/quill adventures` opens it.
- Player adventure bookmarks (`/quill myadventures`).
- STK4 private campaign backups that keep chapters and checkpoints. STK1 to STK3 still import; older Quill versions can't read STK4.
- Optional three-chapter tutorial and the `LanternRoad-ChapterCampaign.stk` example.
- Optional Extended quest workshop (from 0.9.6): Quick Object Import for simple items, readable documents and quest drafts, with manual linear progression. Needs Total RP 3: Extended. Adds the `MislaidCompass-ExtendedDemo.stk` example.
- Minimap button with a bundled quill icon (from 0.9.5.1): left click opens Quill, right click opens GM tools, drag to move, `/quill minimap show|hide|reset`.
- Retail (Midnight 12.1.7) support. `StorytellersToolkit_Mainline.toc` loads on Retail and `StorytellersToolkit_Camelot.toc` on Forever; `## X-Edition` sets the edition.
- Release packaging: `.pkgmeta`, a tag-triggered release workflow and a pull request check workflow.

### Changed

- One messaging restriction check (`ST.messagingRestricted`) everywhere. Retail fails closed if the lockdown check is missing; Forever accepts a missing check but refuses a locked one. Incoming addon messages are dropped while restricted.
- Unit, chat and TRP3 results are guarded against restricted values; chat sends only count as sent on a positive result.
- The header shows the edition and the version from the release tag.
- QA reports moved to `docs/qa/` and no longer ship in the addon folder.

## [0.9.5] - Forever

Navigation click hotfix. In 0.9.4, GM tools and the Player section tabs did not respond to clicks in the live client.

### Fixed

- Buttons explicitly enable mouse clicks and register `LeftButtonUp`.
- Navigation has its own raised frame levels, below visible dialogs.
- Window dragging is limited to the title strip.
- Draft tracking uses the native `userInput` flag, so hidden edit boxes and programmatic updates no longer create a false draft.
- The dialog blocker only captures clicks while a dialog is actually visible; closing or reopening the window and closing dialogs keep it in step.
- A render error releases the painting guard and reports the error.

### Added

- Direct Player shortcuts: `/quill quick`, `/quill sheets`, `/quill handouts`, `/quill readiness`.
- `/quill status` reports the current page, draft flag, open dialog and last navigation click, without any player data.

### Notes

- All 12 offline suites pass, including simulated native events, hit-testing, frame levels, click registration and dialog blocking.
- Still needs a live retest in the Forever client; the exact cause of the reported click failure was not observed directly.

## [0.9.4] - Forever

### Added

- Player-first compact interface (760 x 680) with direct Quick play, Optional sheets, Handout inbox and Readiness tabs.
- GM tools expand to 980 x 720; returning to Player collapses the window.
- Separate local roll result, so rolling dice never overwrites a saved or unsaved note.
- Paged pickers for saved notes, sheets and handouts, with an explicit New button.
- Guided tutorial shortcut in Campaigns and an Open Run shortcut.
- Run asset category picker, default NPC dialogue without custom cues, and reusable handout, approval and NPC cue dialogs.

### Changed

- Unsaved edits block role, record and page switching.
- Readiness and character card redraws wait while a draft or dialog is open.
- Wrapped text height uses native measurement where available, and changing a record resets scrolling.

### Fixed

- Ready sharing is revoked when the designated sheet is saved anywhere, not only through the UI.
- A linked sheet can no longer be approved for the wrong active TRP3 profile.
- A failed first ready status response rolls back queued sheet chunks; retries stay within expiry, scope and consent.
- Invalid or stale TRP3 links are cleaned up on load.
- Private character card notes keep their link to the right actor after a full campaign restore.
- A full journal refuses new entries instead of deleting an old note.

## [0.9.2] to [0.9.3]

### Added

- Optional TRP3 sheet creation, profile links and auto-follow.
- Profile-aware readiness and storyteller character cards.

## [0.9.1]

### Added

- Individual private or shareable character sheet exports (WQS1), previewed imports, and paged full sheet-library backups (WQB1).

## [0.9]

### Added

- Complete tutorial (The Lantern Road), ready-to-import examples and offline QA.

## [0.8]

### Added

- STK3 packages, legacy STK1/STK2 migration, dependency and privacy checks.

## [0.7]

### Added

- Improvisation tools and an optional, permission-aware Campfire Tales bridge.

## [0.6]

### Added

- Standalone Player workspace, optional flexible sheets, handouts, opt-in readiness and storyteller requests for optional sheets.

## [0.5]

### Added

- Optional customisable rules: roll high, roll low or manual, five outcome tiers plus freeform. Any outside resolution system can be used by hand.

## [0.4]

### Added

- Linked scene assets, goals and rewards, conditional branches and cues, objectives, clues, flags and a private timeline.

## [0.3]

### Added

- Streamlined workspaces and a live scene dashboard.
