# The Wayward Quill package formats (STK4, STK3, STK2, WQH1, WQS1, WQB1)

## STK4 private campaign backup in v0.10 (Retail and Forever)

STK4 is STK3 Campaign with the following additional fields. Module and Encounter exports stay STK3. STK4 is not a reusable published campaign or player-safe snapshot. Older Quill builds cannot read it. STK1/2/3 Campaign imports migrate to a single Chapter 1.

| Root field | Meaning |
|---|---|
| playthroughName | Group/copy name, 1–100 bytes |
| playthroughStatus | Not started, In progress, Paused, Completed, Archived |
| lastPlayed | Unix timestamp or 0 |
| activeChapter | Existing chapter ID |
| chapters | Ordered array of 1–40 chapter objects |

Chapter objects have id (unique standard record ID), title (1–100 bytes), scenes (ordered array of scene IDs), bookmark (scene ID in the chapter or empty), and status (Not started, In progress, Paused, Completed). Every campaign scene is assigned to exactly one chapter. An active scene, if present, must be the active chapter bookmark. On restore all chapter and scene references are remapped consistently with the existing package ID validation. Import preserves live progress. Fresh playthrough uses the same validated copy path but resets chapter status/bookmarks, turn, roster, history, flags, clues and objectives. No personal Player bookmarks are exported; they are in the local SavedVariables only.


## STK3 in v0.9.0

New exports use STK3: followed by JSON with format STK3. STK2 and STK1 remain importable. The STK2 reference below is the base shape of STK3, except for these additions. GM packages can contain private GM preparation.

| Record | Additional STK3 fields |
|---|---|
| scenes | goal, reward (text); flagA/flagB (flag IDs or empty); expectedA/expectedB (exact flag values); arrays npcs, checks, encounters, objectives, clues, handouts |
| npcs | cues: array of up to 30 objects with title, dialogue, notes, flag (ID or empty), expected. Cue identity is its array position. |
| checks | method (Freeform, Local dice, External/manual), comparison (At least, At most, Manual), criticalSuccess, criticalFailure, partialMargin (integer strings or empty), partialText, criticalSuccessText, criticalFailureText, ruleset (ID or empty). External notation is descriptive. |
| objectives | id, title, description, notes, initial, status. Pending/Active/Complete/Failed. |
| clues | id, title, text, notes, initial, status. Hidden/Discovered. |
| flags | id, title, initial, value, notes. Exact text values, max 150 bytes. |
| handouts | id, title, kind, body, notes. |
| rulesets | id, title, description, method, notation, mode, dc, comparison, criticalSuccess, criticalFailure, partialMargin, healthLabel. |
| timeline | id, category, text, session, created. Campaign only; private history. |
| modules/encounters | reference arrays objectives, clues, flags, handouts, rulesets in addition to legacy arrays. |
| Campaign root | activeModule, activeRuleset (IDs or empty), all new collections. |

Arrays default to empty; long text fields max 12,000 bytes, title 100, kind 40, notation 100, IDs 64. STK3 Module or Encounter includes transitive dependencies, including scene-linked encounters reached through scenes; Encounter entry identifies its root encounter (no modules). For reusable packages, objectives/clues reset to initial status and flags to initial value. No live state or history. Full Campaign retains current state, not personal Player data or transient Ready Check summaries. STK2 legacy example below remains valid.

## WQH1 player handout

WQH1:{"format":"WQH1","title":"A letter","kind":"Letter","body":"Meet at the old oak after dusk."}

All four fields required; extra fields rejected. No campaign or GM IDs, notes or data. Copy manually; import via Player > Handout inbox > Preview > Accept. Decline saves nothing. Ready Check transport is transient and separate from package formats.

## WQS1 individual character sheet (v0.9.1)

One saved optional Player sheet. Prefix WQS1: followed by a JSON object
with format="WQS1", kind="Private" or "Shareable", and sheet (object).
The sheet contains title (required, 100 bytes), concept (300),
abilities, inventory, conditions (each 12,000), and notes (12,000).
All fields are strings; empty optional fields are valid. For Private
exports notes is required (even when empty); Shareable exports must
omit notes entirely. No IDs, GM records, remote readiness status or
sharing permissions. Unknown fields and invalid UTF-8 are rejected.
Imports create fresh, private local records; they never overwrite.

## WQB1 entire sheet-library backup (v0.9.1)

Prefix WQB1: followed by JSON fields format="WQB1", page (1-based
integer), total (number of pages), count (number of sheets across all
pages), sheets (array of private sheet objects as defined above).
Every page contains one or more complete sheets; max 200,000 bytes
per page; maximum library 24 sheets. Store all numbered pages and
import each once. Validation and available capacity are checked before
writing any records on that page. Player journal, handouts and consent
settings are excluded. These are private local backup files.

Both transfer types use data only, never executable Lua.

## Legacy STK2 reference (base format of STK3)


Version 0.2.0 introduced a portable, human-editable text format. It is
designed so players and external tools can write an adventure package
outside WoW and paste it into the addon. The v0.2.1 rebranding did not
change this format. A package is JSON data, **not
Lua code, macros, event handlers or executable scripts**. The scripts
are narration, dialogue, outcome text and GM instructions.

The three checked examples in the Examples folder can be opened in
any text editor. Copy the complete text including the STK3 prefix (or STK2 for legacy files).
For hand-authored packages, plain JSON with the format field also works.
The prefix is optional on import. JSON keys are case-sensitive.

## Package types

- Campaign: full private campaign snapshot, including all modules,
  prepared scenes, NPC cast, dice checks, saved encounters, live
  participants, active turn, sessions, recaps and notes. Import makes
  a separate campaign copy. Legacy STK1 backups still restore.
- Module: reusable collection of scenes, cast, dice checks and saved
  encounters, together with their required dependencies. Import adds
  independent records to the selected campaign and stores the module
  definition. No live participants, recaps or running state are imported.
- Encounter: one reusable encounter, its roster, public briefing, GM
  script, attached scenes, cast and dice checks. Import adds the template
  and dependencies but does not load its live roster or start it.

All three formats may contain private GM information, including spoilers.
Review scripts, titles and other information before distributing a module.
Reusable roster templates omit actual game-name fields; a detected
player display name that matches the actual game name becomes "Player
slot". User-written names and scripts can still contain identifying
information. Full campaign backups remain private and include live
player references and private session recaps.

## Document shape

A complete module might look like this (copy as plain JSON, not the
Markdown fence):

```json
{
  "format": "STK2",
  "kind": "Module",
  "title": "A Light in the Marsh",
  "description": "A short mystery for an evening of roleplay.",
  "entry": "module-marsh",
  "modules": [
    {
      "id": "module-marsh",
      "title": "A Light in the Marsh",
      "description": "GM: a lost fisherman needs help.",
      "scenes": ["scene-road"],
      "npcs": ["npc-fisher"],
      "checks": [],
      "encounters": ["encounter-shore"]
    }
  ],
  "scenes": [
    {
      "id": "scene-road",
      "title": "The Road",
      "location": "Dustwallow Marsh",
      "narration": "A distant lantern flickers along the shore.",
      "notes": "The light is carried by a frightened fisherman.",
      "labelA": "Approach the shore",
      "nextA": "scene-shore"
    },
    {
      "id": "scene-shore",
      "title": "The Shore",
      "narration": "Someone calls for help from the reeds.",
      "notes": "Let the players choose how to respond."
    }
  ],
  "npcs": [
    {
      "id": "npc-fisher",
      "title": "Tamsin Reed",
      "role": "Fisherman",
      "description": "Tired but grateful, muddy cloak.",
      "dialogue": "I thought nobody would see my lantern!",
      "notes": "She knows the local paths."
    }
  ],
  "checks": [
    {
      "id": "check-listen",
      "title": "Listen for movement",
      "notation": "1d20+2",
      "mode": "Normal",
      "dc": 12,
      "successText": "You hear a voice just beyond the reeds.",
      "failureText": "The wind covers the words, but the light remains visible.",
      "notes": "Resolve only if a roll is appropriate."
    }
  ],
  "encounters": [
    {
      "id": "encounter-shore",
      "title": "The Shore",
      "briefing": "The reeds rustle as you approach.",
      "notes": "The fisherman will greet peaceful travelers.",
      "scenes": ["scene-shore"],
      "npcs": ["npc-fisher"],
      "checks": ["check-listen"],
      "actors": [
        {
          "title": "Frightened fisherman",
          "kind": "NPC",
          "maxHP": 10,
          "hp": 10,
          "initiative": 0,
          "status": "Uncertain"
        }
      ]
    }
  ]
}
```

### Required root and lists

| Field | Meaning |
|---|---|
| format | Exact string STK2 |
| kind | Campaign, Module or Encounter |
| title | Package title, 1-100 bytes |
| description | Optional synopsis, up to 12000 bytes |
| entry | Module or encounter root record ID; omit for Campaign |
| scenes | Array of scene records, up to 80 |
| npcs | Array of NPC records, up to 80 |
| checks | Array of saved dice checks, up to 60 |
| encounters | Array of saved encounter records, up to 30 |
| modules | Array of module definitions, up to 24 |
| actors | Live participant records, up to 40 (Campaign only) |
| recap | Recap records, up to 180 (Campaign only) |

An omitted array defaults to empty. An omitted optional text field
defaults to empty. A Module must contain exactly one module root;
an Encounter must contain exactly one encounter root and no modules.
Their root title must match the package title. Unattached assets are
rejected: every included scene, NPC, check and encounter must be linked
from the root or reachable through a referenced scene branch or attached
encounter. Campaigns may contain unused assets.

### IDs and references

All top-level records must have a unique nonempty id of at most 64 ASCII
characters using letters, digits, underscore, colon or hyphen. A template's
nested actor entries do not need IDs. Every reference must target an ID
of the specified kind in the same package. No self-links on scenes.
Cycles between different scenes are allowed. Import creates fresh local
IDs and remaps every reference, including the active scene and active
turn for a full campaign. Imported copies never update previous imports.

Any field ending in Text, or narration, description, briefing, premise,
dialogue and notes, is plain text, up to 12000 bytes. A JSON newline within
a script must be escaped as \n; quotation marks as \"; backslashes as
\\. Unicode is supported. IDs and names are not game routing addresses.

### Record fields

- Scene: id, title, location (150 bytes), narration, notes, labelA,
  labelB (80 bytes each), nextA, nextB (scene IDs or empty).
- NPC: id, title, role (150 bytes), description, dialogue, notes.
- Check: id, title, notation (32 bytes; e.g. 2d6+3, d20), mode (Normal,
  Advantage, Disadvantage; default Normal), dc (integer or numeric
  string, optional empty), successText, failureText, notes. 1-50 dice,
  2-1000 sides, modifier +/-10000, DC -60000 to 60000. Advantage and
  disadvantage require one die. Outcome scripts require a DC.
- Encounter: id, title, briefing, notes, scenes (scene IDs), npcs (NPC
  IDs), checks (check IDs), actors (roster). No nested encounters.
- Module: id, title, description, scenes, npcs, checks, encounters
  (arrays of referenced IDs). Modules do not contain other modules.
- Actor: title, kind (Player/NPC/Other), status (80 bytes), maxHP
  (1-99999), hp (0-maxHP), initiative (-999 to 999), gameName
  (optional, 100 bytes; stripped from reusable templates).
  A campaign's live actors also require id.
- Recap (Campaign only): id, text, visibility (Public/Private),
  session (integer), created (integer timestamp).

### Campaign-only metadata

Campaign bodies additionally accept setting (150 bytes), premise, notes,
created (integer timestamp, default 0), session and round (positive
integers, default 1), started (boolean, default false), activeScene
(scene ID or empty), turn (actor ID or empty). A started encounter
must have a valid current actor; an idle one must have no current turn.
Recap session values cannot exceed the campaign session.

### Validation and portability

Maximum text package size is 200,000 bytes, including the header.
Record counts, IDs, referenced assets, dice notation and numeric values
are validated before any saved records change. Invalid JSON, duplicate
keys and IDs, unsupported formats, broken references, missing
required fields, invalid UTF-8 and over-limit imports are rejected.
JSON numbers must be whole numbers; null and floating-point numbers
are not supported. Extra fields are ignored, not executed. User-edited
valid JSON is accepted, unlike checksummed legacy STK1. Exported JSON
is a snapshot, not encrypted or authenticated. Import only from a
source you trust and review the package before narrating scripts.

No automatic chat is sent by importing any package or loading any
roster. Scripts may be reviewed and sent only through the ordinary
explicit narration workflow. No external library is required.


### Optional character sheet identity (v0.9.3)

WQS1 sheet objects and WQB1 sheet-library backup entries may include
two optional strings: identity (up to 12,000 bytes) and icon (up to
128 bytes; a WoW icon name, Interface\Icons\ name or numeric file ID).
Absent fields default to empty, so existing WQS1/WQB1 files import.
Older versions may reject exports containing the new fields. Private
sheets include personal notes; shareable sheets exclude personal notes
but include identity if present. Review the full identity text before
sharing. Neither format contains profile IDs, links, auto-follow
settings, ready sharing approvals or remote ready responses. Import
always creates independent private copies; link to a named TRP3
profile only through an explicit local action after import.

The WQREADY1 wire projection is unchanged: title, concept, abilities,
inventory, conditions and a truncation flag. Optional identity text
and icon are not added to the ready-check wire format.
