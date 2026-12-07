# Retail parity audit

Status: audit only. No Retail code changes have been made.

- **Current target:** WoW: Forever 1.60.1, `## Interface: 16001`, addon folder `StorytellersToolkit`, SavedVariables `StorytellersToolkitDB`.
- **Proposed second target:** Retail, Midnight 12.1.7, `## Interface: 120107`.
- **Audited at:** v0.9.5 (`chore(init): first`), branch `dt-21-release-ci`.
- **Compared with:** Campfire Tales Retail build `0.2.7-retail.1` (`CampfireTales-v0.2.7-retail.1-Retail.zip`, read in memory) and Campfire Tales Forever (`F:\GitHub\CampfireTales`).

> **Status at 0.10.0:** items 1, 2 and 4 are done (`ST.messagingRestricted()`, incoming messages dropped while restricted, per-edition TOCs). Items 3 and 5 are partly done: the header shows `ST.edition` (now read from `## X-Edition`), and chat sends refuse `false` or non-zero results, but nothing listens for `ADDON_ACTION_BLOCKED`. Items 6 to 10 are still open; the line numbers below are from 0.9.5.

## Method

1. Stripped comments and strings from every `.lua` file and listed each identifier that is not a Lua keyword, a Lua 5.1 standard library name, or declared locally in the same file. False positives (multi-line table keys, loop variables) were removed by hand. The resulting list is also the `read_globals` list in `.luacheckrc`.
2. Grepped frame methods, templates, texture paths, events and `C_*` namespaces separately, since they hide behind `:` and `.`.
3. Read every call site and its guard, and compared the guard patterns with Campfire Tales Retail's `CT.safe`, `CT.publicCall`, `CT.locked`, `CT.grouped`, `CT.raided` and `CT.guilded` (`Core.lua` lines 11 to 39 and 229 to 233 of the Retail build).

Line numbers below refer to the files at the commit this document was added in.

## Headline

Quill is in better shape for Retail than expected. Its `ST.call` (Core.lua:20) is the same helper as Campfire Tales Retail's `CT.publicCall`: `pcall` the function, then drop the result if either return value is a secret value. Every unit, group and realm query already goes through it. There are **no unguarded calls** to `UnitFullName`, `UnitIsPlayer`, `IsInGroup`, `IsInRaid`, `IsInGuild`, `GetNumGroupMembers` or `GetNormalizedRealmName`.

The gaps are smaller:

1. The chat lockdown check is repeated inline in four places and **fails open** when `C_ChatInfo.InChatMessagingLockdown` does not exist. Campfire Tales Retail centralises it in `CT.locked()` and fails closed.
2. The addon message receive path does not check lockdown at all. Campfire Tales Retail drops incoming chat while locked.
3. A public passage sent with `SendChatMessage` can be silently blocked on Retail (hardware event rules for `SAY`/`YELL`), and Quill would report it as sent.
4. The window header says `FOREVER` unconditionally.
5. Nothing has been run in a Retail client. Templates, TRP3's Retail API and Retail's chat restrictions all need a live pass.

## Findings

Classification:

- **Retail-safe:** exists in Retail 12.x with the same behaviour, or is already guarded so it cannot break.
- **Needs guard:** works on Retail today but can misbehave under Retail-only rules (secret values, chat lockdown, protected calls) or needs a small change.
- **Forever-only:** text or behaviour specific to Forever that must change or branch for Retail.
- **Verify live:** expected to be fine, but only a Retail client can confirm it.

### Secret values and guard helpers

| API or global | Where | Class | Notes |
| --- | --- | --- | --- |
| `issecretvalue` | Core.lua:4 | Retail-safe | `ST.safe` tests for the function before calling it, so Forever (no secret values) and Retail both work. Same as `CT.safe`. |
| `ST.call` (pcall plus secret check) | Core.lua:20-24 | Retail-safe | Identical in behaviour to Retail `CT.publicCall`. Checks the first two returns only, which covers every call site (none uses a third return). |
| `ST.clean`, `ST.trim`, `ST.plain` | Core.lua:5-19 | Retail-safe | All reject secret values before touching them. Retail `CT.plain` only gained this check in the Retail build; Quill already has it. |

### Unit, group and realm queries

| API | Where | Class | Notes |
| --- | --- | --- | --- |
| `UnitFullName` | Ready.lua:16, Ready.lua:23, Roleplay.lua:36 | Retail-safe | Through `ST.call`. A secret or missing name becomes `nil` and the caller reports "identity unavailable" or skips the unit. |
| `UnitIsPlayer` | Ready.lua:15, Roleplay.lua:35 | Retail-safe | Through `ST.call`, compared with `~=true`, so a secret result counts as "not a player". |
| `IsInGroup` | Core.lua:218, Ready.lua:36 | Retail-safe | Through `ST.call` with `~=true` / `==true`. Equivalent to `CT.grouped()`. |
| `IsInRaid` | Core.lua:219, Ready.lua:34, Ready.lua:122 | Retail-safe | As above. Equivalent to `CT.raided()`. |
| `IsInGuild` | Core.lua:220 | Retail-safe | As above. Equivalent to `CT.guilded()`. |
| `GetNumGroupMembers` | Ready.lua:35 | Retail-safe | Through `ST.call`, `tonumber`, clamped to 40. A secret count falls back to 40 and each `raidN` unit is then filtered by `unitName`. |
| `GetNormalizedRealmName` | Ready.lua:9, Ready.lua:18, Ready.lua:25, Roleplay.lua:5 | Retail-safe | Through `ST.call`, type-checked. |
| Unit tokens `party1-4`, `raid1-40`, `target`, `player` | Ready.lua:33-36, Ready.lua:39-43, Roleplay.lua:35-36 | Retail-safe | Standard tokens. |

### Chat and addon messaging

| API | Where | Class | Notes |
| --- | --- | --- | --- |
| `C_ChatInfo.InChatMessagingLockdown` | Core.lua:215-216, Ready.lua:53, Roleplay.lua:34, TRPBridge.lua:128 | Needs guard | Called through `ST.call` and compared with `~=false`, so an error or secret result fails closed. But each site is wrapped in `if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown`, so if the predicate is missing the check is skipped and the action goes ahead (fails open). Retail `CT.locked()` fails closed: `CT.publicCall(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown)~=false`. Fine on Forever, which may not have the predicate; on Retail it should be one helper that fails closed. |
| `CHAT_MSG_ADDON` handler `ST.readyReceive` | Ready.lua:213-216, Ready.lua:143-146 | Needs guard | Checks `ST.safe` on prefix, message and channel, and `nameKey` checks the sender, so secret payloads are dropped. It does not check lockdown. Retail `CT.onChat` returns early on `CT.locked()`. Low risk, since `permitted()` cannot resolve group names while locked, but it should match. |
| `C_ChatInfo.RegisterAddonMessagePrefix` | Ready.lua:45-47 | Retail-safe | Accepts `true`, `0` and `Enum.RegisterAddonMessagePrefixResult.DuplicatePrefix`, then defers to `IsAddonMessagePrefixRegistered`. Uses raw `pcall` rather than `ST.call`; harmless because the next line overrides the result. |
| `Enum.RegisterAddonMessagePrefixResult` | Ready.lua:47 | Retail-safe | Guarded with `Enum and ...`. |
| `C_ChatInfo.IsAddonMessagePrefixRegistered` | Ready.lua:48 | Retail-safe | Through `ST.call`. |
| `C_ChatInfo.SendAddonMessage` | Ready.lua:52, Ready.lua:58 | Retail-safe | Raw `pcall`; success is `0`, `nil` or `true`. Retail returns `Enum.SendAddonMessageResult`, where `0` is success, so throttled or locked results count as failures and the queue retries within expiry. |
| `C_ChatInfo.SendChatMessage` with `SendChatMessage` fallback | Core.lua:259 | Needs guard, verify live | Prefers the Retail namespace, falls back to the global. Retail only lets addons send `SAY` and `YELL` from a hardware event (and historically only inside instances). The send is triggered directly by the Send passage button (UI.lua:554-563), so it should count, but a blocked call fires `ADDON_ACTION_BLOCKED` instead of raising an error, so `pcall` succeeds and Quill reports "Narration sent". Needs a live check and, if blocked sends are silent, a way to notice them. |
| Channels `SAY`, `EMOTE`, `PARTY`, `RAID`, `GUILD` | Core.lua:211-212 | Verify live | `EMOTE`, `PARTY`, `RAID`, `GUILD` are not hardware-gated on Retail as far as known. `SAY` is the one to test outside instances. |

### Optional addons

| Global | Where | Class | Notes |
| --- | --- | --- | --- |
| `CampfireTalesDB.entries` | Interop.lua:5-6 | Retail-safe | The Retail build keeps the same saved variable (`SavedVariablesPerCharacter: CampfireTalesDB`), the same `entries` list, the same permission names (`Public`, `Personal`, `Confidential`, `Anonymous`, `Retelling`, `Private`) and a `private` flag. Quill only reads, and type-checks every field through `ST.clean`. |
| `CFTBACKUP2` export | Interop.lua:14-30 | Retail-safe | The Retail build's `Backup.lua` uses the same 22 field order (`id` ... `inherited`) and accepts `CFTBACKUP1` and `CFTBACKUP2` headers. Quill writes 22 values in that order. |
| `TRP3_API.register.*` (`isIDIgnored`, `isUnitIDKnown`, `getUnitIDCurrentProfile`, `getProfile`, `getUnitIDCharacter`, `openPageByProfileID`) | Roleplay.lua:13-30, TRPBridge.lua:126-151 | Verify live | All inside `pcall` and `ST.call`, every result type-checked, so a renamed function degrades to "no TRP3 data" rather than an error. Retail is TRP3's main build, so the names are likely right, but nothing here was checked against a Retail TRP3 install. |
| `TRP3_API.profile.*` (`getPlayerCurrentProfile`, `getPlayerCurrentProfileID`, `getPlayerCharacter`, `isDefaultProfile`), `TRP3_API.navigation.openMainFrame` | TRPBridge.lua:49-62, TRPBridge.lua:147 | Verify live | As above. |

### Frames and UI

| API | Where | Class | Notes |
| --- | --- | --- | --- |
| `CreateFrame(..., "BackdropTemplate")`, `SetBackdrop`, `SetBackdropColor`, `SetBackdropBorderColor` | UI.lua:4-8, UI.lua:38-41, UI.lua:505-508 | Retail-safe | Retail has required `BackdropTemplate` since 9.0; Quill already uses it. |
| `UIPanelButtonTemplate`, `InputBoxTemplate` | UI.lua:18, UI.lua:28 | Retail-safe | Present in Retail. |
| `UIPanelScrollFrameTemplate` | UI.lua:48 | Verify live | Still shipped in Retail but legacy (Blizzard UI has moved to `ScrollBox`). Check the scroll bar layout and mouse wheel on Retail. |
| `SetMouseClickEnabled`, `SetMouseMotionEnabled` | UI.lua:21, 32, 170, 174-175, 344, 354, 1328, 1340 | Retail-safe | Every call is behind `if x.SetMouseClickEnabled then`. Both methods exist on Retail. |
| `SetFont(path, size, flags or "")` | UI.lua:93, UI.lua:197 | Retail-safe | Passes a flags string, which Retail 10.x and later require. |
| `SetColorTexture`, `SetFrameStrata`, `SetScrollChild`, `EnableMouseWheel`, `SetTextInsets`, `GetVerticalScrollRange` | UI.lua (various) | Retail-safe | Standard widget API. |
| `GameFontNormal`, `GameFontNormalLarge`, `GameFontHighlight`, `GameFontHighlightSmall`, `ChatFontNormal` | UI.lua, Director.lua | Retail-safe | Standard font objects. Text widths will differ on Retail fonts; layout should be eyeballed. |
| Textures `Interface\Buttons\WHITE8X8`, `Interface\Tooltips\UI-Tooltip-Border`, TOC icon `Interface\Icons\INV_Misc_Book_09` | UI.lua:6, 40, 507; StorytellersToolkit.toc | Retail-safe | All present in Retail. |
| `UIParent`, `UISpecialFrames` | UI.lua:4, UI.lua:11 | Retail-safe | Escape closes the window on both. |
| `StaticPopupDialogs`, `StaticPopup_Show`, `StaticPopup_Visible` | Director.lua:556-575 | Retail-safe, verify live | Guarded and wrapped in `pcall`, with a chat-print fallback (Director.lua:576). Check the popup still appears in 12.x. |
| `GetCursorPosition`, `IsShiftKeyDown`, `IsControlKeyDown`, `GetTime` | UI.lua:103-104, UI.lua:254-255 | Retail-safe | Guarded with existence checks. |
| `geterrorhandler` | UI.lua:1296 | Retail-safe | Guarded. |
| `DEFAULT_CHAT_FRAME` | Core.lua:26 | Retail-safe | Guarded. |
| `SlashCmdList`, `SLASH_STORYTELLERSTOOLKIT1-4` | UI.lua:1354-1358 | Retail-safe | `/quill` and `/stk` do not clash with Blizzard commands that I know of; check on Retail in case another popular addon claims `/quill`. |
| Header text `FOREVER` | UI.lua:319 | Forever-only | Hard-coded flavour name in the title strip. Needs to come from the TOC or a flavour check. |
| No Settings panel, no Addon Compartment entry | n/a | Forever-only (gap) | Nothing breaks, but Retail players expect an entry under Options > AddOns or the Addon Compartment. Optional. |

### Events and timers

| API | Where | Class | Notes |
| --- | --- | --- | --- |
| `ADDON_LOADED` | Ready.lua:213-215, UI.lua:1372-1375 | Retail-safe | Matches the folder name `StorytellersToolkit`, which stays the same on both flavours. |
| `CHAT_MSG_ADDON` | Ready.lua:213, Ready.lua:216 | Needs guard | See the chat section: add the lockdown check on receive. |
| `OnUpdate` polls | Ready.lua:218-219 (0.25 s), Director.lua:491-492 (1 s) | Retail-safe | Both run while the window is hidden. The Director poll calls TRP3 through `pcall` every second. Not a Retail problem, but cheap to stop while hidden. |
| `time()`, `math.random`, `string.format` | Core.lua:24, Ready.lua:64, Dice.lua:20, Generators.lua:14 | Retail-safe | |

### Not used (so nothing to port)

Quill does not use `GetAddOnMetadata` (moved to `C_AddOns` on Retail), `InterfaceOptions_AddCategory` (removed on Retail), `UIDropDownMenu`/`EasyMenu`, `C_Timer`, secure templates, combat lockdown functions, nameplates, `CombatLogGetCurrentEventInfo` or any protected function other than `SendChatMessage`.

## Patterns Campfire Tales Retail has and Quill lacks

| Campfire Tales Retail | Quill today | Gap |
| --- | --- | --- |
| `CT.safe(v)` | `ST.safe(v)`, Core.lua:4 | None. |
| `CT.publicCall(fn, ...)` | `ST.call(fn, ...)`, Core.lua:20 | None. |
| `CT.grouped()`, `CT.raided()`, `CT.guilded()` | Inline `ST.call(IsInGroup)==true` etc. | Cosmetic. Same behaviour; named helpers would make call sites shorter. |
| `CT.locked()`, fails closed when the predicate is missing | Inline check at four sites, fails open when the predicate is missing | **Real gap.** Add `ST.locked()` and use it everywhere. |
| `CT.onChat` returns early when locked | `ST.readyReceive` has no lockdown check | **Real gap**, low risk. |
| `CT.startCapture` refuses to start while locked | No equivalent feature (Quill does not listen to chat) | Not applicable. |
| `CT.edition = "Retail"` and Retail-only content files | No flavour flag | Needed for the header (UI.lua:319) and any future Retail-only behaviour. |
| Retail TOC: `## Title: Campfire Tales (Retail)`, own icon file | One TOC | See the TOC layout below. |
| Minimap button guards `SetMouseClickEnabled` | Same guard on every button | None. |

## Work items

| # | Item | Size | Notes |
| --- | --- | --- | --- |
| 1 | Add `ST.locked()` in Core.lua (fail closed when `C_ChatInfo.InChatMessagingLockdown` is missing **on Retail only**, so Forever keeps working if it lacks the predicate) and replace the four inline checks. | S | Core.lua:215, Ready.lua:53, Roleplay.lua:34, TRPBridge.lua:128. |
| 2 | Drop incoming `CHAT_MSG_ADDON` while locked. | S | Ready.lua:143-144. |
| 3 | Flavour detection (`ST.flavour` from `WOW_PROJECT_ID` or an `## X-Flavor` TOC field read through `C_AddOns.GetAddOnMetadata` with a fallback) and a flavour-aware header. | S | UI.lua:319. |
| 4 | Per-flavour TOC files and packaging. | S | See below. Extend `scripts/check_package.py` if needed (it already checks every `*.toc` at the root). |
| 5 | Detect silently blocked chat sends: listen for `ADDON_ACTION_BLOCKED` / `ADDON_ACTION_FORBIDDEN` naming this addon around `ST.sendPassage`, and say so instead of "Narration sent". | S | Core.lua:255-264, UI.lua:562-564. Only worth doing if the live test shows blocking. |
| 6 | Retail UI pass: scroll frames, font widths, window sizes at common Retail UI scales, popup, Escape to close. Fix what the live test finds. | M | Mostly UI.lua. Size depends on findings. |
| 7 | Verify the eleven TRP3 API functions against a current Retail TRP3 build; adjust names if any changed. | M | Roleplay.lua, TRPBridge.lua. Code is already defensive, so this is mainly testing. |
| 8 | Optional: Retail Settings category (`Settings.RegisterCanvasLayoutCategory`) or Addon Compartment entry that opens Quill. | M | New code, Retail-only, behind a guard. |
| 9 | Optional: stop the Director and ready polls while the window is hidden and no ready check or queue is active. | S | Director.lua:491-492, Ready.lua:218-219. |
| 10 | Full Retail live test (plan below), including restricted contexts. | L | Needs two or more Retail accounts, a dungeon and ideally a raid encounter or Mythic+ key. |

Rough total: about one focused session for items 1 to 5, then a test-driven session for 6 and 7.

## Proposed per-flavour TOC layout

Follow Campfire Tales, which is moving to per-flavour TOC files. The addon folder stays `StorytellersToolkit` and the saved variable stays `StorytellersToolkitDB` on both. Each flavour has its own `WTF` folder (`_forever_`, `_retail_`), so saved data never mixes.

```
StorytellersToolkit/
  StorytellersToolkit.toc            -- fallback, same as the Forever TOC
  StorytellersToolkit_Camelot.toc    -- WoW: Forever, ## Interface: 16001
  StorytellersToolkit_Mainline.toc   -- Retail,      ## Interface: 120107
  Core.lua ... UI.lua                -- shared
```

- Each TOC lists the same 17 files. If Retail ever needs its own file (for example a Settings panel), list it only in `_Mainline.toc`.
- Add `## X-Flavor: Forever` / `## X-Flavor: Retail` so item 3 can read the flavour without guessing.
- `## Version: @project-version@` in all three.
- Retail title can stay `The Wayward Quill`; Campfire Tales adds "(Retail)" to its title, which is optional here.
- Confirm the Forever client really loads `_Camelot.toc` before relying on it. Until that is confirmed, keep the plain `StorytellersToolkit.toc` as the Forever TOC. The current repo keeps only the plain TOC.
- One zip can carry all TOCs, so one release covers both flavours. When CurseForge is set up, list both game versions on the project.

## Retail test plan

Run on Retail 12.1.7 with only Quill enabled first, then with Total RP 3 and Campfire Tales Retail. Turn on Lua errors (`/console scriptErrors 1`, `/reload`) and keep BugSack or similar running.

**Load and UI**

1. Install into `_retail_\Interface\AddOns\StorytellersToolkit`. The addon shows in the AddOns list without "out of date". `/quill` opens Player; `/quill gm`, `/quill status`, `/stk`, `/storyteller`, `/waywardquill` all work.
2. Check every Player tab and every GM page at UI scale 0.64, 0.8 and 1.0. Text fits, scroll frames scroll with the wheel and the bar, Escape closes the window, dragging only works on the title strip.
3. Edit a long multi-line field with non-ASCII text; check caret, selection and scrolling.
4. Load The Lantern Road tutorial; import every file in `Examples/`; export and re-import a campaign.

**Chat**

5. Outside an instance, send a passage to `SAY`, `EMOTE`, `PARTY`, `GUILD`. Confirm each appears in chat. Watch for `ADDON_ACTION_BLOCKED` (item 5).
6. Inside a dungeon, repeat `SAY` and `PARTY`.
7. During a boss encounter or an active Mythic+ key, try a passage: Quill must refuse with "Chat is restricted right now." and send nothing.

**Ready check and addon messages** (two or more players with Quill)

8. Ready check to target and to party; responses for no sheet, private sheet and shared sheet; optional sheet prompt popup, accept and decline.
9. Repeat in a raid group of six or more.
10. Start a ready check, then pull a boss: no sends or crashes during the encounter, the check expires cleanly, sheet chunks resume only if still in scope and unexpired.
11. Target a hostile player and an NPC inside an instance: Add target refuses cleanly rather than showing a blank or garbled name.

**Optional addons**

12. With TRP3: Create from TRP3, profile link, auto-follow, character cards with RP names, View TRP3 profile. Then turn TRP3 off in Quill and confirm everything still works with game names.
13. With Campfire Tales Retail: permitted hooks list only Public, Retelling and Anonymous tales; export a public recap and import the `CFTBACKUP2` page in Campfire Tales.

**Regression on Forever**

14. Repeat steps 1, 5, 8 and 12 on Forever after any Retail change, since both flavours share every Lua file.

## Not verified

- Nothing in this audit was run in a Retail client. Classifications come from reading the code, comparing with Campfire Tales Retail, and known Retail API behaviour.
- Retail's exact hardware event rules for `SendChatMessage` with `SAY` outside instances in 12.x.
- Retail TRP3 function names.
- Whether the Forever client loads a `_Camelot.toc` suffix.
