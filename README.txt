THE WAYWARD QUILL | v0.9.5 | FOREVER ALPHA
A STORYTELLER'S TOOLKIT | THE BROKEN COMPASS COLLECTION

Not every road is charted. Not every story is written.
Prepare the world. Tell the story. Let the players decide.

A standalone, local-first roleplaying toolkit for World of Warcraft:
Forever (interface 16001). Total RP 3 and Campfire Tales are optional.
Neither version of Campfire Tales is modified. Only the storyteller
needs Quill; other players can participate through normal game chat.
Players with Quill have a standalone optional Player workspace.
No dice, character sheet, initiative, combat or shared ruleset is required.

INSTALL & UPGRADE
1. Close WoW and back up your addon and WTF folder if upgrading.
2. Extract the ZIP into World of Warcraft\_forever_\Interface\AddOns\.
   The result should be StorytellersToolkit\StorytellersToolkit.toc.
3. Enable The Wayward Quill at character selection and log in.
4. /quill or /waywardquill opens the compact Player workspace on a
   fresh login/reload. No setup is required. Click GM tools to expand.
   /quill player returns to Player; /quill gm opens GM tools.
   /quill dice opens GM Dice, /quill ready opens the GM Ready Check.
   /quill quick, /quill sheets, /quill handouts and /quill readiness
   open the corresponding Player tabs directly. /quill status reports
   the current page, draft flag, dialog and last navigation click.
   /quill help lists commands. /stk and /storyteller still work.
5. Storyteller: GM tools > Prepare > Campaigns > Load tutorial.
   Player: stay in Quick play, or click any optional Player tab.

Overwrite the existing StorytellersToolkit folder, not WTF. The saved
variable StorytellersToolkitDB and legacy slash commands are preserved.
Existing campaigns remain intact when advanced collections are added.
STK1 and STK2 can still be imported. New exports use STK3; old addon
versions cannot read STK3. Back up before downgrading.

WORKSPACES
PLAYER (default): Quick play, Optional sheets, Handout inbox, Readiness.
All four tabs are directly accessible. The compact Player screen is
760 x 680 logical UI units. It does not show campaigns or GM records.
Click a Saved notes/sheets/handouts button to open the paged picker.
+ New creates a blank local note or sheet. Only a sheet name is required.
GM TOOLS (expanded): 980 x 720 logical UI units.
PREPARE: Campaigns, Scenes, Cast, Encounters, Scene setup, Cues.
STORYTELLER: Run, Dice, Ready check, Character cards.
LIBRARY: Packages, Rulesets, Check setup, Handouts, Tools.
CHRONICLES: Recap, Progress, Timeline.

Click Player or GM tools to switch role views. Closing/reopening during
the session retains the current role and selection; a reload defaults
to Player. Both views use the same saved data, but Player never displays
GM records.

Highlighted tabs show the selected workspace/page/record. + New
creates a record; arrows page through lists. Save or Discard draft
before changing forms. Closing the window keeps the draft during this
session, not through /reload. The gold caret blinks every 0.5 seconds;
click between letters, select text and use arrows/Home/End and scroll.
The window is draggable and scales down to fit smaller UI dimensions.

WHAT'S NEW
0.3: Streamlined workspaces and a live scene dashboard.
0.4: Linked scene assets, goals/rewards, conditional branches and cues,
     objectives, clues, flags and private timeline.
0.5: Optional customizable rules, roll-high/low/manual, five outcome
     tiers plus freeform. Any outside resolution system supported manually.
0.6: Standalone player workspace, optional flexible sheets, handouts,
     opt-in readiness and DM requests for optional sheets.
0.7: Improvisation tools and optional permission-aware CFT bridge.
0.8: STK3 packages, legacy migration, dependency and privacy checks.
0.9: Complete tutorial, ready-to-import examples and offline QA.
0.9.1: Individual private/shareable character sheet exports, previewed
       imports and paged full sheet-library backups.
0.9.2-0.9.3: Optional TRP3 sheet creation, profile links, auto-follow,
       profile-aware readiness and storyteller character cards.
0.9.4: Player-first compact interface, direct navigation, separate local
       roll result and personal notes, contextual buttons and tutorial,
       faster Run asset selection, reusable dialogs, safer readiness
       and backups, text scrolling and regression hardening.
0.9.5: Navigation click hotfix: explicit left-click registration
       and navigation frame levels, title-only dragging, genuine-user
       draft tracking, dialog mouse-capture recovery, slash shortcuts
       and a diagnostic status command.

====================================================================
STORYTELLER WALKTHROUGH: THE LANTERN ROAD
====================================================================
This original, optional 30-45 minute Duskwood mystery is not an official
quest. Players can investigate, negotiate, sneak, fight or invent another
approach. One person is the storyteller; Rani, Cait, Daniel and Joanna
can participate if available. Discuss the group's preferred style first.

1. Campaigns
GM tools > Prepare > Campaigns > Load tutorial creates a separate copy of The
Lantern Road (Tutorial). Read the premise and GM-only solution. Nothing
is seeded automatically. An earlier tutorial remains unchanged.
To create your own, + New > campaign name, setting, premise and private
notes > Save campaign. Select it on the left. Delete requires confirmation
and removes its records; make a private backup before deleting if needed.

2. Scenes and branch choices
Prepare > Scenes. Select 1. The Missing Courier. Public narration and
private notes are separate. + New creates a scene; enter name, location,
narration and notes, then Save scene. Create another scene, return to the
first, enter Choice A label, Choose scene A, choose destination, Save.
Repeat for B. Clear link removes a destination. Loops between different
scenes are allowed, self-links are not. Delete clears incoming links.
Set active marks a scene; Follow A/B chooses a branch. A player can
suggest any action in chat; the GM can manually select another scene.

3. Cast and cues
Prepare > Cast. Select Serra Wren. Read her public prepared dialogue and
separate private acting information. Prepare dialogue prefixes her name.
This is text from your character, not a real NPC or impersonation.
+ New > NPC name, role, description, dialogue and notes > Save NPC.
Prepare > Cues. Select Serra; Choose topic > Ask for a map. New topic
creates a topic, public dialogue, private acting notes and optional
flag condition. Save topic. Choose topic edits saved cues; Delete topic
removes a cue. Conditional topics appear in Run only when satisfied.

4. Rulesets & checks (OPTIONAL)
Library > Rulesets > + New. Enter a ruleset name and description. For
dice-free RP, leave Freeform and Manual. Save ruleset; Set as default
pre-fills new advanced checks. Existing checks are not modified.
Resolution methods:
- Freeform: choose story outcome, no dice or number required.
- Local dice: optional simple NdS +/- modifier randomizer.
- External/manual: any other dice system (WoW /roll, physical dice,
  Fate, custom pools, traits, cards or narrative judgment). Describe the
  result in free text and choose an outcome manually.
Comparison: At least = total >= threshold; At most = total <= threshold;
Manual = GM chooses. The built-in roller does not parse every system.
Ruleset descriptions and health labels are reference material only.

Library > Check setup > + New. For a sample local check, enter "Read
the tracks", Local dice, Normal, 1d20, At least, threshold 12, critical
success 20, critical failure 2, partial margin 3. Put separate scripts
in PUBLIC success/failure/partial/critical fields and private notes in
the PRIVATE field. Save check. Critical outcomes take precedence;
partial margin is a near miss on the failing side. Blank critical
scripts fall back to the corresponding ordinary success/failure.
Roll-under sample: d100, At most, threshold 40, critical success 5,
critical failure 96, partial margin 5. A total of 42 is partial.
Use ruleset copies the selected preset settings into the draft.
For simple legacy checks, Library > Packages > Dice checks works too;
Advanced setup opens the complete editor for a saved check.
Tutorial checks intentionally demonstrate three different styles:
Read muddy tracks = Local dice; Calm bandit = Freeform; Listen at hut =
External/manual. None is required for the story to progress.

5. Progress
Chronicles > Progress cycles Objectives, Clues, Flags. + New creates
an asset. Objectives: Pending, Active, Complete, Failed. Clues: Hidden,
Discovered. Flags are named text values, e.g. "Mara trusts the group"
with initial/current value "no". Save progress.
Tutorial: Find the courier (objective), The lantern cord (clue), Mara
trusts the group (flag). State changes are private and logged. Initial
state is used in reusable packages; full campaign backups retain actual
state. Deleting a record removes links and conditions; recheck branches.

6. Handouts
Library > Handouts > + New. Enter title, type, PUBLIC player-facing text
and PRIVATE GM context. Save handout. Serra's sketch is a tutorial map.
Prepare text stages the body for game chat. Copy for player makes WQH1
text containing title, type and body ONLY, no private notes. Copy it
and manually give the text to a consenting player through a suitable
external/private method. They paste into Player > Handout inbox.
Players without Quill can read handout text in chat. No automatic handout
delivery or campaign synchronization.

7. Scene setup
Prepare > Scene setup. Choose a saved scene; enter goal/reward, optional
branch A/B flag and exact expected text. Use the six link buttons (npcs,
checks, encounters, objectives, clues, handouts) to choose relevant
assets; Select all or Clear all, Done, then Save scene setup. Edit scene
returns to the scene. Empty flag = unconditional. Categories without
scene links fall back to the selected module or whole campaign.
The lantern scene's branch A and Mara's special cue are conditional:
"Mara trusts the group" must equal "yes". A GM may still manually choose
a different scene if the players take an unexpected route.

8. Run the adventure
Storyteller > Run. Click Module in the left column and choose The
Lantern Road (or All campaign scenes). Choose scene 1. The left column
is scenes; the center shows narration, private notes, choices, goal
and reward; the right shows linked cast/checks/encounters/objectives/
clues/handouts/flags. Click Assets: [category] and choose a category from
the picker. Arrows page results; empty categories show a useful hint.
Selecting a scene activates it but does not narrate. Goal / reward opens
the full private text. Quick recap opens a new private recap draft.

Prepare narration opens the shared composer. It defaults to SAY.
Cycle SAY, EMOTE, PARTY, RAID, GUILD, then Confirm [CHANNEL]. Confirmation
does not send. Send passage sends one passage; click again for the next.
Changing channel requires confirmation again. Close cancels unsent text.
Client chat restrictions are respected; no automatic sends or bypasses.

Ask players where they go. Follow the chosen branch. In Run > Cast,
choose an NPC and topic or Default dialogue; review dialogue and private
notes, then Prepare dialogue if desired. If only one topic is available,
it opens directly. Locked topics remain hidden. At the tracks, Run > Checks > Read the muddy tracks.
The resolver shows instructions and resolution style. Roll local dice
if desired, OR choose any of Critical failure, Failure, Partial success,
Success, Critical success, Freeform yourself. An optional external
result/reason can describe any system. Record privately adds result
to timeline and recap; Prepare outcome stages only the public script.
Nothing advances from a roll by itself.

At the lantern, Run > Clues > The lantern cord. Review, Change state
to Discovered, optionally Prepare public description. Run > Flags >
Mara trusts the group. Set Current value to yes after the players gain
her trust; Save progress. Return to Run. Branch A and the special cue
are unlocked. You can always choose a different scene manually.

9. Encounters (OPTIONAL)
Run > Encounters > The Woodcutters' Hut. Prepare public briefing or
Load saved encounter roster. Confirm loading: replaces idle roster,
never a running one, and does not start. Players can negotiate without
a turn tracker. Start/Next/End and -1/+1 fictional HP are on Run.
Roster opens Prepare > Encounters. + New adds a participant manually.
Add target uses target game name, optionally TRP3 display name; toggle
TRP3 on/off on Campaigns. No TRP3 writes, profile requests or invitations.
Add to encounter from Cast creates a separate participant.
Enter initiative, HP, max HP, status, Player/NPC/Other; Save participant.
Start chooses highest initiative; Next turn rotates and increments
round. HP clamps 0..max. Zero HP never kills or skips a player.
End encounter clears turn/round, not roster. Remove confirms.
All values are fictional bookkeeping, not real combat or health.

10. Dice (OPTIONAL)
Storyteller > Dice or /quill dice. Type d20, 2d6+3, 1d100-10. Supports
1-50 dice, 2-1000 sides, +/-10000 modifier; DC -60000..60000 or blank.
Normal rolls all specified dice; Advantage/Disadvantage rolls a single
die twice, keeps higher/lower. Simple Dice grades at least DC. Advanced
Check setup supports roll-under and manual. Roll dice is local and
labeled [Local RP roll], not Blizzard's server-verified /roll. Use /roll
for game-verifiable rolls. Prepare result requires channel confirmation.
History holds 20 results until reload; Log privately/publicly saves one.

11. Chronicles
Chronicles > Recap > + New. Default Private. Write private note,
e.g. "The lookout escaped." Save recap. + New, switch to Public; write
what actually happened, such as "The companions peacefully returned
the courier to Serra." Save. Copy this session or Copy all public
excludes Private entries. Prepare entry accepts saved Public only.
New session increments number, retains earlier notes.
Chronicles > Timeline displays private scene/decision/state/check
history. Add note records a manual note. Not a transcript.
Chronicles > Progress updates objectives, clues and flags.

====================================================================
STANDALONE PLAYER TUTORIAL
====================================================================
Open /quill (or /quill player) without creating a campaign. The GM tools
are hidden by default. All four Player tabs are visible at the top.
Quick play: Write "I offered a peaceful solution; no roll needed" in
Personal notes or manual result. Save personal note. Select/edit saved
notes using Saved notes or + New. Roll locally displays a separate,
labeled local result without altering any saved note or unsaved draft.
Save roll as new note stores a separate note; Prepare roll for chat
stages the result. Prepare text for chat stages only the note you chose.
Both require channel confirmation and a separate Send passage click.
Delete note explicitly removes the selected note after confirmation.
Optional sheets: click the Optional sheets tab. + New, enter a
name and any optional concept, attributes/abilities, inventory, conditions,
personal notes. These are free text, no prescribed stats. Save optional
sheet. A sheet is not necessary to participate, even if the storyteller
requests one. You can make several profiles for different RP styles.
Handout inbox: click Handout inbox. Import handout.
Paste a complete WQH1 package (try the included PlayerHandout example).
Preview; Decline or close saves nothing. Accept saves only the public
handout. Select to read; Delete handout removes the local copy.
Readiness: click Readiness. Status responses are on
by default for deliberate checks from your party/raid or mutual target.
Turn them off any time. Sheet details are private by default. Choose
and enable sharing > choose optional sheet > inspect exact preview >
Enable ready sharing. Only title, concept, attributes, inventory and
conditions are sent (bounded summaries of longer fields); NEVER personal
notes. Private means local separation, not encryption. Review each
field yourself. Disable sheet sharing revokes future sharing. Editing
or deleting the designated sheet requires approving sharing again.

====================================================================
CHARACTER SHEET IMPORT, EXPORT & BACKUP (v0.9.1)
====================================================================
Player > Optional sheets > Sheet transfers. No campaign is required.
Save any edits before opening Sheet transfers.

Export private sheet: select a saved sheet, export, Select all and Ctrl+C.
Paste complete WQS1 text into a private .txt file. Contains every saved
field including personal notes. Never put this in public chat.

Export shareable sheet: select a saved sheet, export, Select all and
Ctrl+C. Contains the complete title, concept, attributes/abilities,
inventory, conditions and optional identity text/icon, but NO personal
notes, internal IDs, local TRP3 profile links or Ready Check settings. Review the remaining fields for personal information
before giving to another player/DM. This is manually copied text; no
automatic chat or sharing.

Backup all sheets: exports every saved character sheet including notes,
as numbered WQB1 backup pages. Click Select all, Ctrl+C and save each
page as a separate private text file. Use Next page/Previous page for
large libraries. Keep the whole set. Each page is at most 200,000 bytes.

Import / restore sheets: paste one complete WQS1 sheet or WQB1 page,
click Preview import. Read the sheet(s), then Import copies, or Cancel.
Nothing changes during preview. Each copy is assigned a new local ID,
retains its name and never replaces an existing sheet of the same name.
For large backups restore each numbered page in order, once. Import
is all-or-nothing per page. There must be room under the 24-sheet cap.
Imported sheets stay private until explicitly approved in Readiness.
Restore links manually through Profile / identity; local profile IDs and
auto-follow preferences are intentionally not part of portable exports.
The new version imports older WQS1/WQB1 files. Older addon versions may
reject a new file containing the optional identity or icon field.
VAULT TIP: These backups contain character sheets only, not Quick play
notes, accepted handouts or readiness settings. For those, also copy
the full StorytellersToolkit.lua SavedVariables file with WoW closed.

Example: import Examples/LanternRoad-CharacterSheet.wqs as a shareable
sheet, then save a private note on it and export privately. Restore that
copy and verify the notes survived. Try shareable export again; the
notes should be absent. Import Examples/LanternRoad-SheetBackup.wqb
for a sample WQB1 private backup. No actual player data is in examples.

====================================================================
OPTIONAL TRP3 INTEGRATION (v0.9.3)
====================================================================
TRP3 is optional. No TRP3 Extended dependency. Player > Readiness >
TRP3 integration and the Campaigns TRP3 on/off control govern the same
preference. Manual sheets work in all cases.
Quill reads available profile information; it never edits TRP3, requests
profiles, sends character biographies through Ready Check, or imposes
a dice system.

1. SMART SHEET CREATION
   In TRP3, select a character profile. Open /quill player and click
   Optional sheets. Click Create from TRP3. Preview the name, concept,
   title, race, class, occupation, appearance, supported About text and
   personality trait labels if available. Click Create sheet to save a
   local snapshot, or Cancel to leave everything unchanged. Mechanics,
   inventory, conditions and personal notes remain blank. Profile /
   identity lets you edit the imported identity text and icon without
   modifying TRP3. Review optional identity text before exporting: it
   may include a detailed biography. It is NOT sent via Ready Check.
   The TRP3 snapshot will not overwrite your edited Quill character.

2. PROFILE LINKS AND AUTO-FOLLOW
   Named TRP3 profiles get a local one-to-one link when you create a
   sheet from them. Create from TRP3 opens the previously linked sheet
   if it exists. To associate an existing or restored sheet, select it,
   choose Profile / identity > Link active profile, then Confirm. This
   replaces any existing conflicting link, so check the active profile.
   Unlink sheet removes the association. Default TRP3 profiles can be
   imported but cannot be linked, since their IDs change between logins.
   For lasting associations, create a named TRP3 profile first.
   Example: create Ari on one named profile, and Briar on another. Turn
   Auto-follow on while looking at Optional sheets. Switch between the
   profiles in TRP3. Quill selects the associated sheet without discarding
   unsaved changes. If you switch to a named profile without a linked
   sheet, Quill offers a blank sheet; you can create/link one or select an
   existing sheet. Auto-follow starts Off and never enables sharing.
   Ready Check respects the active linked profile. With auto-follow on,
   a named unlinked profile reports No sheet, even if other profiles
   have sheets. Sharing pauses when an approved linked sheet is not for
   the active profile, or if TRP3 is unavailable/disabled. A profile
   switch during a transfer cancels unsent chunks. Return to the linked
   profile to resume eligibility, or explicitly approve another sheet.
   Inactive linked sheets cannot be approved. With auto-follow on,
   approval must match the active named profile. Linking, unlinking,
   or saving an approved sheet revokes approval.

3. STORYTELLER CHARACTER CARDS
   Storyteller > Character cards works even without a campaign. Target
   Rani or group up with Cait; Refresh cards lists group/target players,
   active encounter player actors and the most recent ready responses.
   The list uses cached TRP3 display names, icons, title, race/class,
   occupation, appearance fields, Currently text and IC/OOC status when
   available. No profile requests or guesses are made. Select a card to
   inspect the details. View TRP3 profile opens the native TRP3 viewer
   if supported; full remote About text and OOC notes are not copied.
   View shared sheet shows only the last explicitly approved Ready Check
   response, if received. Ready check > Character card is a shortcut.
   Cached information and previous ready replies can be stale; Refresh
   cards rereads the cache, not the network. With TRP3 off or missing,
   names, roster information and compatible ready responses still work.
   With a campaign selected, Private notes opens a character-specific
   note history. Add a note and Save private note; it is recorded in the
   private campaign recap and private full campaign backup, never the
   public recap or reusable module/encounter packages. It is not synced
   or written to the other player's profile.

TRP3 Extended item, document and quest integration is reserved for a
future module/campaign-specific update.

====================================================================
DM READY CHECK
====================================================================
A lightweight check, not a synchronized meeting, mandatory character
creation, or invitation. Players can play without a sheet or the addon.

1. On each tester's client, install v0.9 and /quill player. Have Rani
   create a simple optional sheet, open Readiness, choose it and enable
   sharing after reviewing the preview. Have Cait leave sheets empty.
2. Group up in party/raid. DM: Storyteller > Ready check (or /quill ready).
   Click Check party / raid. Or target a player, click Check target.
   For an ungrouped target, both should target one another; unrecognized
   outsiders are ignored. The initial list shows Waiting / unknown.
3. A compatible responder with an opted-in sheet automatically supplies
   its approved public fields; select the player's row to see the
   populated summary. Sheet ready means the data arrived. A compatible
   addon with an unshared sheet shows Sheet private. A responder with
   no relevant saved sheet shows No sheet (active profile if auto-follow
   is enabled). No reply may be no addon, opt-out,
   restricted messaging or an unavailable player; it is not proof.
4. Select Cait's No sheet row, click Request optional sheet and Confirm.
   Cait sees a popup with Open Player or Decline. Open Player opens a
   blank optional sheet form; Decline changes nothing. Status updates
   to Will prepare sheet or Declined (optional). If a native popup is
   unavailable, a local chat notice provides the manual path instead.
   Prompting never creates a sheet or sends personal data.
5. Cait can save and optionally approve sharing in Readiness. Recheck
   after 10 seconds to retrieve the approved sheet. Rani can disable
   sharing or status responses and the next check reflects that choice.
6. Check a player without the addon or with status responses off; the
   row remains unknown (after 90 seconds No reply / unknown). Partial
   transfers time out as Incomplete / unknown. For best results test
   in party/raid outside restricted instances. Consent applies to
   future requests; a DM may already have seen an earlier summary.
   Responses are transient, not stored in campaign backups, and clear
   with a new check/reload. They do not automatically create a participant
   or enforce sheet values. A GM can manually use them in a roster.

====================================================================
LIBRARY & PORTABLE CONTENT
====================================================================
Library > Packages has Modules, Saved encounters and Dice checks.
STK3 is human-editable JSON data, not executable Lua or macros. GM
packages may contain spoilers; never use a GM package as a handout.

Saved encounters:
1. Prepare an idle roster; Library > Packages > Saved encounters >
   + New. Enter name, public briefing, private script.
2. Snapshot live roster copies stats. Attach scenes, cast and checks;
   More attachments includes objectives, clues, flags, handouts, rulesets.
   Save encounter. Export encounter gives a template plus dependencies.
3. Load roster confirms and does not start. Templates omit actual game
   names and detected matching display/game names become Player slot.
   Review authored names/text yourself before sharing.

Modules:
1. Library > Packages > Modules > + New. Name, GM synopsis, attach
   starting scenes, cast, checks and encounters; More attachments adds
   advanced assets. Save module.
2. Export module resolves branches, scene attachments, cue/branch flags,
   encounter content and rulesets. Initial progress resets; live roster,
   turn, session history, timeline are excluded. Independent snapshots
   can be distributed to trusted GMs, never auto-synchronized.
3. Choose a destination campaign; Library > Packages > Import package.
   Paste full text; Preview import; Cancel leaves no changes, Confirm
   appends independent records with new remapped links. No activation,
   roster replacement or narration occurs. STK2 also works.

Private backup/restore:
1. Prepare > Campaigns > Private backup. Copy all STK3 text into a
   private file. Contains private notes, all GM content, current flags/
   progress, active scene/module/ruleset, roster/turn, recap/timeline.
   Do not post it to general chat or share with players.
2. Restore copy > paste whole package > Restore as copy. Creates an
   independent campaign, original unchanged. STK2 and STK1 supported.
3. Invalid/damaged packages are rejected before records change. Max
   package 200,000 bytes. For larger content, and for retaining personal
   Player data, close WoW and copy StorytellersToolkit.lua from account
   SavedVariables under WTF. It contains all local private data.

Examples (inside ZIP; open in text editor, copy entire file):
LanternRoad-Campaign.stk: full GM tutorial backup.
LanternRoad-Module.stk: complete reusable adventure, advanced assets.
LanternRoad-Encounter.stk: hut encounter plus attached dependencies.
LanternRoad-PlayerHandout.wqh: public map note without GM secrets.
LanternRoad-CharacterSheet.wqs: example shareable profile.
LanternRoad-SheetBackup.wqb: example private player-sheet backup.
See PackageFormat.md for external package authoring.

Improvisation: Library > Tools > choose NPC, Weather, Encounter, Reward,
Twist, Tavern or Rumor > Generate. Edit the prompt if desired. Save
as scene or NPC creates a local record; Prepare public text stages it.
The generators are original fantasy fiction, not lore claims.

Optional Campfire Tales bridge:
1. Library > Tools > Choose permitted hook. Only explicit Public,
   Retelling or Anonymous permissions qualify, with no private flag.
   Personal does not allow retelling, Confidential, Private and missing
   permissions are excluded. Private notes/source trails are never read
   into the Quill hook; Anonymous stays Anonymous.
2. Choose hook > Confirm creates a new GM-only adaptation draft with
   credited author and public story content in notes. Respect source
   permissions and lineage in later retellings; this is a private prompt,
   not a new public CFT tale. Review content that may identify sources.
3. Save an explicitly Public session recap. Tools > Export public recap
   to CFT. Enter optional title/author, Prepare CFT backup. Copy page
   into Campfire Tales' backup import. Only that session's Public recap
   enters the CFTBACKUP2 Public tale, never private notes or metadata.
   Review before importing/assigning Public permission. You can also
   paste a copy of public recap into a new Tale manually.
4. No automatic CFT writes, private journal import or messages.

LIVE TEST CHECKLIST
1. Install/reload: /quill starts in compact Quick play. Verify exactly
   four Player tabs and the GM tools switch; no campaigns/GM panels.
   Click each tab, open a saved record, switch GM tools > Player, then
   return. Check height/width changes, highlighted states, cursor,
   click editing, scroll, scaling and saved/unsaved draft protection.
   Roll while editing a note; the note must remain unchanged.
   Select Save roll as new note after saving/discarding the note draft.
2. Run tutorial: confirm PARTY, verify nothing sent on confirmation,
   send and change channel. Private notes must not appear.
3. Test local dice, freeform (no roll) and custom external results;
   five outcome tiers and manual overrides, private log.
4. Verify lantern branch and Mara cue lock/unlock via flag, discover
   clue and complete objective; save timeline note.
5. Test roster load/start/next/end/HP and target with TRP3 on/off.
6. A player opens /quill player without creating a campaign, saves
   notes and optional sheet, imports WQH1, declines then accepts.
6a. Export a private and shareable sheet; preview/cancel then import.
    Confirm the identity and icon appear in the transfer preview.
    Back up sheet library; restore a page, check private notes/IDs.
    Verify imported profiles do not turn on readiness sharing.
7. Run ready-check tutorial with two people. Try share/private/no sheet/
   decline/opt-out/no reply, verify only approved public sheet fields
   appear, edits disable sharing. Try party and mutual-target check.
7a. Test TRP3 creation with two named profiles, cancel and confirm,
    local identity edits, relink, auto-follow and unsaved draft safety.
    Approve one linked sheet, switch profile and check that the old
    sheet is not sent. Test with TRP3 disabled or absent.
7b. Test cards for target/group/roster/ready results, cached identity
    and IC/OOC, native profile view, shareable ready summary and private
    notes. Verify no duplicate group/target cards and no public notes.
8. Export module/encounter, cancel import then confirm into separate
   campaign. Verify remapped links and initial state. Restore full copy
   and compare current state. Truncated input rejected. Try legacy STK2.
9. Test each improvisation type and CFT permission filters, then import
   CFT public recap. /reload and relog, verify saved data and no lingering
   remote sheet statuses. Report steps, expected/actual, version and Lua
   errors (/console scriptErrors 1, then /reload).

TEST STATUS
Twelve offline suites pass: original model, backup, dice, chat, editor,
package tests; expanded mock UI; advanced model; simulated two-client
addon transport for ready checks; character sheet transfer/backup;
TRP3 snapshot, linking, privacy and cached cards; hardening cases. Covers STK1/STK2 import, STK3 round
trip, refs, reset/current state, private handout projection, permission
bridge verified with original CFT decoder, optional mechanics, mock
ready request/response and consent, WQS1 individual imports/exports,
WQB1 multi-page backups, rejected invalid/capacity-conflicting imports,
mock optional TRP3 profile creation, switching, queued sharing safety and
character card navigation, 250 deliberately truncated package/sheet
imports with no mutations, chunk retry and scope/approval validation,
private restored card notes, compact role navigation, layout bounds
for buttons and non-destructive local rolls. See QA-0.9.4.txt.
The v0.9.5 hotfix also tests all five navigation clicks, native-style
programmatic/user-input event distinction, dialog capture, and direct
Player slash commands. See QA-0.9.5.txt.
Real WoW Forever client, native
layout, addon-message routing and actual multiplayer still need live
verification. This is an alpha, not a claim of live-client certification.

LIMITS & PRIVACY
24 campaigns; per campaign 80 scenes, 80 cast, 40 live participants,
180 recaps, 60 checks, 30 encounters, 24 modules, 60 objectives, 80 clues,
60 flags, 60 handouts, 24 rulesets, 240 timeline records, 30 cues/NPC.
Player: 24 sheets, 100 notes (rejects new note at cap), 100 handouts.
Most long fields 12,000 bytes; chat slices up to 240 after pipe escaping.
Package and sheet backup page cap 200,000; WQH1 import cap 80,000. Ready projection title
100, concept 200, each attributes/inventory/conditions 350 bytes.
GM and Player local views are not encryption or access control against
another user of the same account/computer. Player notes, sheets and
handout inbox are not included in GM STK3 exports. Ready sharing is
opt-in; only status responds by default to group/mutual-target checks.
No mandatory character sheet, dice, TRP3, Campfire Tales, automatic
public chat, real game combat, live campaign/roster sync or cloud service.
Retail port remains a separate future release.

THANK YOU
Daniel, Joanna, Rani and Cait: thank you for your prior Campfire Tales
feedback, which informed the editing, sharing and privacy design.
The Wayward Quill v0.9.5 alpha still needs live testing in Forever.

Support development (optional):
https://ko-fi.com/bc2026

All example prose is original unofficial roleplaying fiction.
The Wayward Quill is not affiliated with or endorsed by Blizzard.

NAVIGATION TROUBLESHOOTING (v0.9.5)
If a tab does not respond, check the header version is v0.9.5.
Title-strip dragging is intentional; navigation buttons use left-click.
Real unsaved text or a visible dialog must be saved/closed/discarded
before changing sections. Programmatic refreshes do not create drafts.
Try /quill gm, /quill sheets, /quill handouts or /quill readiness.
If a button still fails, click it and run /quill status immediately.
This reports page, draft, dialog, blocker and last navigation click.
Report that line and any first Lua error (/console scriptErrors 1,
then /reload). Do not share private notes or sheet exports.
