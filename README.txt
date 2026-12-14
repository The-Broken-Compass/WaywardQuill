0.13.14 | The red and gold close button is back. Close and reopen the book without losing saved work.

0.13.13 | New: overlapping book windows now stack as complete windows. Click an exposed window or its title to bring it forward. Your drafts stay open.

0.13.12 | New: selected buttons stay readable and glow in your book.

RIGHT-EDGE BOOKMARKS: Primary page navigation is now on the right edge. The guide ends with a reminder to consult this README for full tutorials; detailed lesson walkthroughs are in START-HERE.txt and REFERENCE.txt in this folder.

New: book-style navigation, separate header controls, corner-drag resize and shorter guides. Quill gets the first automatic guide prompt.
The book styling uses decorative page textures and short optional native fades; resizing is proportional. Full manuals remain external.

0.13.26 | Interface and tutorial polish
New: shorter tutorials, clearer navigation and separate window controls. Quill gets the first automatic guide invitation.
Full detailed lessons remain in START-HERE.txt and REFERENCE.txt.

IN-GAME BEGINNER GUIDE: /quill tutorial | Shift-click minimap icon.
First login after installation or each version update: optional guide prompt.
Skip, Later, Resume, Replay and searchable lessons; no automatic game actions.
QoL VI-C: Tutorials is visible in Player and GM workspaces. Larger guide text and side placement help you practice. Guarded navigation now reports when a draft or dialog blocks a guide shortcut.
QoL VI-D: Use Text for lesson text, Editor for supported editor text, and Move right/left in guided help. Tab and Shift-Tab navigate visible editable fields in the same form. /quill text 100, 125 or 150 sets editor size. Short fields may be capped. Native acceptance is pending; see QA-QoL6D.txt. All lessons remain optional.

StorytellersToolkit | 0.13.12

NEW TO THE ADDON?
1. Open the in-game Tutorials guide to learn by doing.
2. Use COLLECTION-START.txt for installation; START-HERE.txt mirrors the lessons.
3. Use REFERENCE.txt for detailed walkthroughs and advanced options.

EDITIONS: Forever and Retail | 0.13.26
Install in World of Warcraft\_forever_\Interface\AddOns\ (Forever)
or World of Warcraft\_retail_\Interface\AddOns\ (Retail)
Expected manifest: StorytellersToolkit\StorytellersToolkit_Mainline.toc (Retail) or StorytellersToolkit_Camelot.toc (Forever)

This adds the optional Roleplay Card companion bridge; ordinary workflows are unchanged.
Offline verification does not replace live client QA.

Roleplay Card preview: see ROLEPLAY-CARD.txt and QA-RoleplayCard.txt.

QoL V-A: optional Scene Director. See Q14 in START-HERE.txt and QA-SceneDirector.txt.

USABILITY CHECKPOINT
GM: Prepare > More tools (Scene setup, Cues); Storyteller > More tools
(Character cards); Library > More tools (Rulesets, Check setup, Handouts, Tools).
Player view and core GM tabs remain unchanged.
See START-HERE.txt, ROLEPLAY-CARD.txt and QA-Usability.txt.

0.13.15 | Book Polish
New: Refined book edges and page framing. Use the right-edge tabs to change pages; Tutorials explains each workspace.

Character Exchange (0.13.23)
In Quiet Horizon use /qh exchange. Link a saved Quill sheet to your card first, then choose Include linked Quill sheet. Preview and import a bundle with Quill enabled.
A new local sheet is created. Private notes and external profile identity are excluded; readiness sharing stays off for the imported sheet.
BCP1 remains supported; BCP2 card + optional linked records, BCD1 authored local dossier, BCC1 bundle with optional dossier and extra entries.

Connected Compass: /bc opens installed companions, local title search, review shortcuts and private relationships (Quiet Horizon). See Q16 in guided help. No automatic sends or accepts.
Shift-right-click any Broken Compass minimap icon to open the shared hub. /bc search, /bc notices and /bc relations open specific tabs.

STORYTELLER'S WORKSHOP | 0.13.25
/quill workshop opens the NPC compendium and guided encounter builder. Save NPCs locally and copy into a campaign. The builder creates one opening scene, two outcome scenes, a linked objective, and a saved encounter. Use Run to activate the opening, then Resolve active encounter to follow a branch and mark the goal. Existing conditional scene branches and campaign builder remain available. /quill offers reviews incoming direct WQH1 handouts. Send only a saved public preview to a willing target or group member; recipients must accept to save, or decline. Offers are session-only and expire after five minutes. Disable receiving with Toggle receiving. Transfer limit 16,000 encoded bytes; use clipboard WQH1 for longer records. No delivery receipt. NPC compendium is stored in SavedVariables, not campaign export; back up the full WTF folder.

0.13.26 | Four-phase workshop preview

Q19. Use the Creator Library
WHY: Reuse authored modules, encounters and rulesets across campaigns.
DO: Type /bccreator. List records, enter a campaign number for Export adventure, or campaign,record numbers for modules, encounters and rulesets. Paste a code, Preview import, choose a destination campaign number if needed, then Confirm import.
CHECK: Rulesets use BCRS1; adventures, modules and encounters use existing STK formats. Adventure designs omit live progress. Author packages may contain GM secrets; share only with trusted GMs. No automatic publication.


ROLEPLAY COMPOSER | 0.13.29
/rpcompose or /quill compose: a separate multiline editor for up to 12,000 bytes. Alt-left-click the minimap or assign the optional binding. Review then Send next for each UTF-8-safe, at most 240 escaped-byte passage. SAY, EMOTE, PARTY, RAID, GUILD and WHISPER. Use a native recipient for whisper. No automatic sends or native chat hooks. Local character draft and progress survive reload; editing remaining unlocks unsent text. Clear draft requires confirmation. Combat/lockdown blocks sending; native server delivery is not acknowledged.

COMPOSER WINDOW | 0.13.29
Drag the bottom-right / grip to resize the actual writing area (size saved). Click _ to minimize to a draggable RP Composer bar, + to expand, or x to close. Draft and submitted count remain saved; review again before sending. Middle-click or Alt-left-click the Quill minimap button to open or restore the composer. Other minimap shortcuts remain unchanged.

COMPOSER RECOVERY | 0.13.29
Drag inside the draft to select text using the native editor. Mouse: Native switches to Mouse: Assisted if needed. Review draft enables Send next; unchanged text callbacks do not cancel review. If chat is refused, read the status and retry explicitly. Actual edits require another review.
