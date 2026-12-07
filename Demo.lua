local _,ST=...
-- Optional, original one-session campaign. Nothing is seeded automatically.
function ST.demo(legacyTutorial,chapterTutorial)
    local c,err=ST.newCampaign({
      title="The Lantern Road (Tutorial)",
      setting="Duskwood / Darkshire",
      premise=[=[A merchant's courier vanished on the road. A lantern still swings in the trees every night, but the missing traveler is very much alive. Let the players choose whether to follow the tracks, investigate the light, negotiate, or invent another approach. Plan for 30-45 minutes. All characters and events are original fictional RP material.]=],
      notes=[=[GM ONLY: A pair of opportunistic bandits stole the courier's lockbox and arranged the lantern as a distraction. The courier hid in an abandoned woodcutters' hut. A local watch volunteer has been trying to rescue him without drawing attention. Nothing requires combat. Use DC 12 for ordinary uncertain checks, DC 15 for difficult checks, and accept thoughtful alternatives. If anyone dislikes horror, let the lantern be plainly mundane. Do not claim a real WoW NPC or quest exists.]=]
    })
    if not c then return nil,err end
    local function scene(title,location,narration,notes,a,b)
        return assert(ST.upsert(c,"scene",{title=title,location=location,narration=narration,notes=notes,labelA=a or "",labelB=b or "",nextA="",nextB=""}))
    end
    local start=scene("1. The Missing Courier","Darkshire, roadside",
        "A weary merchant approaches your fire. Her cloak is damp, her voice barely more than a whisper. The courier should have arrived before dusk. All she found was a torn strap and a lantern moving in the trees. Will you help her find him?",
        "Offer two obvious leads but let players choose other actions. The merchant heard no screams. Someone may ask about the lockbox; she says it contains business records, nothing magical.","Follow the muddy tracks","Investigate the lantern")
    local tracks=scene("2. Tracks in the Mud","The forest path",
        "The road narrows, and the soft earth preserves several footprints. One set veers away from the main trail. A broken twig marks a path toward an old woodcutters' hut.",
        "DC 12 if a roll is appropriate. On failure, still reveal the hut but introduce time pressure or a noise. The footprints belong to the courier and one bandit. A clever scout can avoid the bandits entirely.","Head to the hut","Investigate the light")
    local light=scene("3. The Swinging Light","Beneath the dark boughs",
        "A small lantern swings between the trees, though the air is still. As you draw nearer, a length of thin cord gleams in the firelight. Someone has been moving the lantern from behind an old stump.",
        "A watch volunteer, Mara, steps forward when approached peacefully. She saw the bandits running toward a distant hut. Let players question her or use their own plan. The light is a distraction, not a ghost.","Follow Mara to the hut","Return to the tracks")
    local hut=scene("4. A Choice at the Hut","The abandoned hut",
        "You hear a muffled argument inside the hut. One voice insists the lockbox is not worth the trouble. Another demands silence. A third voice coughs behind a shuttered window.",
        "Courier is frightened but unharmed. Bandits wanted valuables and now regret the raid. Resolve through persuasion, a distraction, stealth or optional fictional combat. Use the encounter tracker only if the group wants it. Let consequences follow what players decide.","Return to Darkshire")
    local ending=scene("5. Home by Firelight","Darkshire",
        "The merchant waits where you left her, beside a fire that has grown low. Whatever news you bring, the warmth of the hearth offers a moment to breathe. What will you tell her about your night on the road?",
        "Do not assume success. Ask players to describe outcomes, rewards negotiated in character, unfinished threads and what they will remember. Write a public recap and a separate private note if needed.")
    start.nextA=tracks.id start.nextB=light.id
    tracks.nextA=hut.id tracks.nextB=light.id
    light.nextA=hut.id light.nextB=tracks.id
    hut.nextA=ending.id
    ST.upsert(c,"npc",{title="Serra Wren",role="Merchant and worried employer",description="Middle-aged, tired, orderly; checks her ledger when nervous. Cares about the courier more than the lockbox.",dialogue="If you find him, please tell him the ledger can wait. I only want him home.",notes="Secret: Serra has a map of the old footpath if asked."})
    ST.upsert(c,"npc",{title="Mara Fen",role="Volunteer watchkeeper",description="Practical, suspicious of boasts, relieved to find backup.",dialogue="Keep your voice low. There is a hut beyond these trees, and I heard someone arguing inside.",notes="Secret: Mara followed the bandits but avoided confronting them alone."})
    ST.upsert(c,"npc",{title="The Courier",role="Missing traveler",description="Young adult; exhausted; knows what happened but worries about losing his job.",dialogue="They can take the box. Just get me out of here and back to the road.",notes="Can identify the bandits if the players ask gently."})
    ST.upsert(c,"actor",{title="Nervous Bandit",kind="NPC",maxHP=10,hp=10,initiative=12,status="Uncertain"})
    ST.upsert(c,"actor",{title="Bandit Lookout",kind="NPC",maxHP=8,hp=8,initiative=8,status="Watching"})
    if ST.saveAsset then
        local track=assert(ST.saveAsset(c,"check",{title="Read the muddy tracks",notation="1d20",mode="Normal",dc="12",
            successText="The footprints reveal a clear trail toward the hut. You also notice a second set of tracks cutting through the brush.",
            failureText="The rain has washed away some of the prints. You can still follow the trail toward the hut, but a crack from the undergrowth makes the route feel less certain.",
            notes="DC 12 only if the group wants to roll. Failure introduces a complication, not a blocked story."}))
        local calm=assert(ST.saveAsset(c,"check",{title="Calm the nervous bandit",notation="1d20+2",mode="Normal",dc="15",
            successText="The bandit lowers his weapon and glances toward the window. He seems willing to talk.",
            failureText="The bandit hesitates, then takes a step back. He asks for a promise that his companion will not be harmed.",
            notes="Let a reasonable offer succeed without a roll if appropriate. The script is a possible outcome, not a forced player action."}))
        local listen=assert(ST.saveAsset(c,"check",{title="Listen near the hut",notation="1d20",mode="Advantage",dc="12",
            successText="You hear a third voice cough, confirming that someone else is inside.",
            failureText="The conversation is indistinct, but you hear movement from within.",
            notes="Advantage is an example preset. Use only if the circumstances justify it."}))
        local e=assert(ST.saveAsset(c,"encounter",{title="The Woodcutters' Hut",briefing=hut.narration,notes=hut.notes,actors=assert(ST.snapshotRoster(c)),
            scenes={hut.id},npcs={c.npcs[3].id},checks={calm.id,listen.id}}))
        assert(ST.saveAsset(c,"module",{title="The Lantern Road",description="A complete reusable Duskwood mystery. Includes GM spoilers, NPC dialogue, branching scenes, optional encounter roster and three scripted checks.",
            scenes={start.id},npcs={c.npcs[1].id,c.npcs[2].id,c.npcs[3].id},checks={track.id},encounters={e.id}}))
        if ST.saveAdvanced and not legacyTutorial then
            local f=assert(ST.saveAdvanced(c,"flags",{title="Mara trusts the group",initial="no",value="no",notes="Set yes after a kind or convincing approach; no roll needed."}))
            local o=assert(ST.saveAdvanced(c,"objectives",{title="Find the courier",description="Discover the courier's whereabouts and decide how to help.",initial="Active",status="Active"}))
            local clue=assert(ST.saveAdvanced(c,"clues",{title="The lantern cord",text="A thin cord runs from the lantern to a stump. Someone is operating it deliberately.",initial="Hidden"}))
            local h=assert(ST.saveAdvanced(c,"handouts",{title="Serra's sketch of the footpath",kind="Map note",body="From the crooked oak, follow the narrow track past the fallen log. The old woodcutters' hut lies beyond the clearing.",notes="Only offer this if the players ask Serra for directions."}))
            local rules=assert(ST.saveAdvanced(c,"rulesets",{title="Lantern Road: narrative first",method="Freeform",comparison="Manual",description="Talk through decisions collaboratively. Dice are optional. Choose consequences consistent with the fiction."}))
            c.activeRuleset=rules.id
            track.partialMargin="3"; track.partialText="The trail leads toward the hut, but the group will have to take a detour."
            track.criticalSuccess="20"; track.criticalSuccessText="The route and the lookout's hiding place are both visible."
            track.criticalFailure="2"; track.criticalFailureText="The trail is muddled. Offer a new lead through Mara."
            calm.method="Freeform"; calm.comparison="Manual"; calm.notation=""; calm.dc=""; calm.ruleset=rules.id
            listen.method="External/manual"; listen.notation="Any player-approved system"; listen.comparison="Manual"; listen.dc=""; listen.mode="Normal"
            assert(ST.saveCue(c,c.npcs[1].id,{title="Ask for a map",dialogue="Of course. I sketched the old path just this morning. Take it, and please be careful.",notes="Offer the map handout if requested."}))
            assert(ST.saveCue(c,c.npcs[2].id,{title="Mara's trusted lead",dialogue="You have my trust. Follow the footpath and I'll show you the hut.",flag=f.id,expected="yes",notes="Available after the trust flag is yes."}))
            assert(ST.saveSceneMeta(c,start.id,{goal="Invite the players into the mystery.",reward="Serra offers her gratitude and a map.",npcs={c.npcs[1].id},objectives={o.id},handouts={h.id}}))
            assert(ST.saveSceneMeta(c,tracks.id,{goal="Offer a lead even if a check fails.",checks={track.id},objectives={o.id}}))
            assert(ST.saveSceneMeta(c,light.id,{goal="Discover the human source of the lantern.",npcs={c.npcs[2].id},clues={clue.id},flagA=f.id,expectedA="yes"}))
            assert(ST.saveSceneMeta(c,hut.id,{goal="Resolve the conflict in a way the players choose.",checks={calm.id,listen.id},npcs={c.npcs[3].id},encounters={e.id},objectives={o.id},reward="The courier's thanks; a negotiated reward."}))
            assert(ST.saveSceneMeta(c,ending.id,{goal="Invite the players to narrate the aftermath.",npcs={c.npcs[1].id},objectives={o.id}}))
        end
    end
    if chapterTutorial and ST.saveChapter then
        ST.saveChapter(c,"The Missing Courier",c.activeChapter)
        local investigation=assert(ST.saveChapter(c,"Footprints in the Fog"))
        local finale=assert(ST.saveChapter(c,"The Silent Lantern"))
        assert(ST.moveScenesToChapter(c,investigation.id,{tracks.id,light.id}))
        assert(ST.moveScenesToChapter(c,finale.id,{hut.id,ending.id}))
    end
    return c
end
