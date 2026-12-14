# The Wayward Quill

*A Storyteller's Toolkit. Not every road is charted. Not every story is written.*

The Wayward Quill is a local-first roleplaying toolkit for World of Warcraft. The storyteller prepares campaigns, scenes, cast, encounters and handouts, then runs the session and sends public text to chat one passage at a time. Players with the addon get an optional Player workspace for notes, character sheets, handouts and ready checks. Players without it can still join in through normal game chat.

No dice, character sheet, initiative or shared ruleset is required. Everything is stored on your own machine, and nothing private is sent without your say-so.

Download it from [CurseForge](https://www.curseforge.com/projects/1856653): one zip works on both WoW: Forever and Retail.

Part of The Broken Compass collection.

## Game versions

| Flavour | Interface | Status |
| --- | --- | --- |
| WoW: Forever 1.60.1 | 16001 | Supported (alpha) |
| Retail (Midnight 12.1.7) | 120107 | Supported (alpha). See [docs/retail-parity.md](docs/retail-parity.md) for what still needs a live test. |

## Install

1. Close WoW. If you are upgrading, back up your `WTF` folder first.
2. Extract the zip into `World of Warcraft\_forever_\Interface\AddOns\` (Forever) or `World of Warcraft\_retail_\Interface\AddOns\` (Retail). One download serves both: you should end up with `AddOns\StorytellersToolkit\` holding `StorytellersToolkit_Camelot.toc` and `StorytellersToolkit_Mainline.toc`. Delete an old `StorytellersToolkit.toc` if one is left from 0.10 or earlier.
3. Enable The Wayward Quill at character selection and log in.
4. Type `/quill`.

When upgrading, overwrite the `StorytellersToolkit` folder and leave `WTF` alone. Your saved data lives in `StorytellersToolkitDB` and carries over.

## Slash commands

`/quill`, `/waywardquill`, `/storyteller` and `/stk` all open the same window.

| Command | What it does |
| --- | --- |
| `/quill` | Open or close the window (Player workspace on a fresh login) |
| `/quill gm` | Open GM tools |
| `/quill player` | Return to the Player workspace |
| `/quill quick`, `/quill sheets`, `/quill handouts`, `/quill readiness` | Open that Player tab directly |
| `/quill dice` | Open GM Dice |
| `/quill ready` | Open the GM Ready Check |
| `/quill adventures` | Open the GM adventure hub |
| `/quill myadventures` | Open your adventure bookmarks in Player |
| `/quill quests` | Open the Quest Designer |
| `/quill builder` | Open the Campaign Builder |
| `/quill journal` | Open the Adventure Journal |
| `/quill publish` | Write a public update for your group |
| `/quill horizon` | Open the selected record's illustrations in Quiet Horizon |
| `/quill workshop` | Open the Workshop: NPC compendium, living encounters, sending handouts |
| `/quill offers` | Review handouts other players sent you |
| `/quill tutorial` | Start or resume the guided lessons |
| `/quill text 100`, `125`, `150` | Set editor text size |
| `/bccreator` | Creator Library: adventure templates, modules, encounters and BCRS1 rulesets |
| `/bc` | Connected Compass hub for the installed Broken Compass addons |
| `/quill minimap show`, `hide`, `reset` | Show, hide or reset the minimap button |
| `/quill status` | Print the current page, draft flag and open dialog, for bug reports |
| `/quill help` | List the commands |

## Getting started

The addon folder has `START-HERE.txt` (the lessons in text), `REFERENCE.txt` (full walkthroughs), `ROLEPLAY-CARD.txt` and `COLLECTION-START.txt`.


- **Storyteller:** GM tools > Prepare > Campaigns > Load tutorial. The Lantern Road is a short original Duskwood mystery that walks through every part of the toolkit.
- **Player:** stay in Quick play, or open any of the optional Player tabs.

`README.txt` in the addon folder has the full in-game walkthrough. The `Examples` folder has ready-to-import campaign, encounter, module, handout and character sheet files.

## Optional addons

All of these are optional. The Wayward Quill works on its own.

- **Total RP 3.** Quill reads cached profile names and details to fill in character cards, encounter targets and new character sheets. It never edits TRP3 profiles, requests profiles from other players or sends extra messages. Turn it off under Player > Readiness or on the Campaigns page.
- **Campfire Tales.** Quill can read tales marked Public, Retelling or Anonymous to use as private adventure hooks, and can turn a session's public recap into a Campfire Tales backup page that you paste in yourself. With Campfire Tales 0.2.11 or later the two link up: a tale can become a quest draft, and a quest's public recap can go back as a Private Campfire Tales draft that you review and save. Quill never saves into your journal for you and never reads private entries.
- **Quiet Horizon.** With Quiet Horizon 0.5.1 or later, `/quill horizon` opens the illustrations linked to the selected campaign, quest, scene, encounter or module. Nothing else crosses over.

## Sharing content

Campaigns, modules, encounters, handouts and character sheets can be exported as text and pasted into another player's Quill. The formats (STK3, WQS1, WQB1 and handouts) are documented in [PackageFormat.md](PackageFormat.md).

## Reporting a bug

Open an issue with your game client and version, the addon version, steps to reproduce, what you expected and what happened. If there was a Lua error, turn errors on with `/console scriptErrors 1`, `/reload`, and include the first error. `/quill status` output helps too. No private profile data is needed.

## For developers

- [CHANGELOG.md](CHANGELOG.md) lists changes by release.
- [docs/retail-parity.md](docs/retail-parity.md) is the Retail readiness audit.
- [docs/qa/](docs/qa/) holds the QA reports for past releases.
- `py scripts/check_package.py` lists what a release would ship and checks every file in the TOC exists.
- Releases are built by the packager when a `v*` tag is pushed. The addon folder is always `StorytellersToolkit`.
