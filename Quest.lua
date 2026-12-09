local _,ST=...
-- Standalone, rules-neutral quest designs. Nothing is transmitted or executed.
-- Quest packages have their own scope; campaign materialization is an explicit
-- validated STK3 import so it can never overwrite an existing chapter's content.
ST.questLimit=40
ST.questObjectiveLimit=12
ST.questTypes={"Investigate","Talk","Travel","Find","Challenge","Choice","Other"}
ST.questMethods={"Freeform","Local dice","External/manual"}
local fields={title=100,location=150,hook=12000,author=100,giver=100,dialogue=3000,prerequisites=2000,
    success=4000,failure=4000,notes=4000,handoutTitle=100,handout=6000}
local objectiveFields={title=100,task=4000,notes=4000,kind=20,method=20,dice=100,dc=10,
    complete=64,alternate=64}
local permissions={Public=true,Retelling=true,Anonymous=true}
local function has(list,x) for _,v in ipairs(list) do if v==x then return true end end end
local function field(raw,key,max,strict)
    local v=raw[key]
    if v==nil then return "" end
    if type(v)~="string" or not ST.safe(v) or (strict and (#v>max or v:find("[%z\1-\8\11\12\14-\31\127]"))) then error("Invalid "..key.." (max "..max.." bytes).",0) end
    return ST.clean(v,max)
end
local function normalize(raw,strict)
    if type(raw)~="table" or ST.isJSONArray(raw) then error("Invalid quest.",0) end
    local q={}
    for key,max in pairs(fields) do q[key]=field(raw,key,max,strict) end
    if q.title=="" then error("Give your quest a name.",0) end
    if q.dialogue~="" and q.giver=="" then q.giver="Quest giver" end
    if q.handout~="" and q.handoutTitle=="" then q.handoutTitle="Quest handout" end
    if q.handout=="" then q.handoutTitle="" end
    if raw.source~=nil then
        local r=raw.source
        if type(r)~="table" or ST.isJSONArray(r) or not permissions[r.permission] then error("Quest adaptation requires Public, Retelling or Anonymous permission.",0) end
        q.source={title=field(r,"title",100,strict),author=field(r,"author",100,strict),kind=field(r,"kind",5,strict),permission=r.permission}
        if q.source.title=="" or (q.source.kind~="Tale" and q.source.kind~="Rumor") then error("Invalid source credit.",0) end
        if q.source.permission=="Anonymous" then q.source.author="Anonymous" end
    end
    local list=raw.objectives or {}
    if type(list)~="table" or (strict and not ST.isJSONArray(list)) or #list>ST.questObjectiveLimit then error("Quest supports up to "..ST.questObjectiveLimit.." objectives.",0) end
    q.objectives={}
    local positions={}
    for i,r in ipairs(list) do
        if type(r)~="table" or ST.isJSONArray(r) then error("Invalid objective.",0) end
        local o={}
        for key,max in pairs(objectiveFields) do o[key]=field(r,key,max,strict) end
        o.id=field(r,"id",64,strict)
        if o.id=="" or not o.id:match("^step_%d+$") or positions[o.id] then error("Invalid or duplicate objective ID.",0) end
        positions[o.id]=i
        if o.title=="" then error("Objective "..i.." needs a name.",0) end
        o.kind=o.kind~="" and o.kind or "Investigate"
        o.method=o.method~="" and o.method or "Freeform"
        if not has(ST.questTypes,o.kind) or not has(ST.questMethods,o.method) then error("Choose a valid objective type and resolution.",0) end
        if r.optional~=nil and type(r.optional)~="boolean" then error("Invalid optional objective.",0) end
        o.optional=r.optional==true
        if o.method=="Local dice" then
            local spec,e=ST.parseDice(o.dice); if not spec then error(e,0) end
            o.dice=spec.notation
            if o.dc~="" then local dc=ST.integer(o.dc,-60000,60000); if not dc then error("DC must be a whole number (-60000 to 60000).",0) end o.dc=tostring(dc) end
        else o.dice="" o.dc="" end
        o.complete=o.complete~="" and o.complete or "next"
        o.alternate=o.alternate~="" and o.alternate or (o.optional and "next" or "failure")
        q.objectives[#q.objectives+1]=o
    end
    for i,o in ipairs(q.objectives) do
        for _,k in ipairs({"complete","alternate"}) do
            local v=o[k]
            if v~="next" and v~="success" and v~="failure" and (not positions[v] or positions[v]<=i) then
                error("Objective "..i.." has a missing or backwards route. Choose Next, an ending, or a later objective.",0)
            end
        end
    end
    return q
end
local function checked(raw,strict)
    local ok,q=pcall(normalize,raw,strict)
    if not ok then return nil,tostring(q) end
    return q
end
function ST.questList()
    if type(ST.db.quests)~="table" then ST.db.quests={} end
    return ST.db.quests
end
function ST.quest(id) return ST.find(ST.questList(),id) end
function ST.saveQuest(raw,id)
    local list=ST.questList()
    local old,index=ST.find(list,id)
    if id and not old then return nil,"Quest no longer exists." end
    if not old and #list>=ST.questLimit then return nil,"Quest library is full (40 quests)." end
    local q,e=checked(raw,false); if not q then return nil,e end
    q.id=old and old.id or ST.id()
    q.created=old and old.created or ST.now(); q.updated=ST.now()
    if old then list[index]=q else list[#list+1]=q end
    return q
end
function ST.patchQuest(id,patch)
    local old=ST.quest(id)
    if not old then return nil,"Save the quest first." end
    local q=ST.deepCopy(old)
    for k in pairs(fields) do if patch[k]~=nil then q[k]=patch[k] end end
    return ST.saveQuest(q,id)
end
function ST.deleteQuest(id)
    local _,i=ST.find(ST.questList(),id)
    if not i then return false end
    table.remove(ST.questList(),i); return true
end
function ST.saveQuestObjective(id,raw,oid)
    local q=ST.quest(id)
    if not q then return nil,"Save the quest first." end
    q=ST.deepCopy(q)
    local old,index=ST.find(q.objectives,oid)
    if oid and not old then return nil,"Objective no longer exists." end
    if not old and #q.objectives>=ST.questObjectiveLimit then return nil,"Objective limit reached." end
    local o=ST.deepCopy(raw)
    if old then o.id=old.id q.objectives[index]=o
    else
        local i=1 while ST.find(q.objectives,"step_"..i) do i=i+1 end
        o.id="step_"..i; q.objectives[#q.objectives+1]=o
    end
    local saved,e=ST.saveQuest(q,id); if not saved then return nil,e end
    return saved,o.id
end
function ST.moveQuestObjective(id,oid,delta)
    local q=ST.quest(id)
    if not q then return nil,"Quest no longer exists." end
    q=ST.deepCopy(q)
    local o,i=ST.find(q.objectives,oid)
    if not o or (delta~=1 and delta~=-1) or not q.objectives[i+delta] then return nil,"Cannot move that objective." end
    q.objectives[i],q.objectives[i+delta]=q.objectives[i+delta],o
    return ST.saveQuest(q,id) -- rejects backward branch links atomically
end
function ST.deleteQuestObjective(id,oid)
    local q=ST.quest(id)
    if not q then return nil,"Quest no longer exists." end
    q=ST.deepCopy(q)
    local _,i=ST.find(q.objectives,oid)
    if not i then return nil,"Objective no longer exists." end
    for _,o in ipairs(q.objectives) do
        if o.complete==oid or o.alternate==oid then return nil,"Change other objectives' routes before removing this objective." end
    end
    table.remove(q.objectives,i); return ST.saveQuest(q,id)
end
function ST.questCredit(q)
    local s=q.source
    if not s then return "" end
    return "Adapted from Campfire Tales "..s.kind..": "..s.title.." | Credit: "..(s.author~="" and s.author or "Uncredited").." | "..s.permission
end
function ST.questRoute(q,oid,route)
    local o,i=ST.find(q.objectives,oid)
    if not o then return nil end
    if route=="next" then return q.objectives[i+1] and q.objectives[i+1].id or "success" end
    return route
end
function ST.questRouteName(q,route)
    if route=="next" then return "Next objective" end
    if route=="success" then return "Success ending" end
    if route=="failure" then return "Alternate ending" end
    local o,i=ST.find(q.objectives,route); return o and (i..". "..o.title) or "Missing objective"
end
function ST.questIssues(q)
    local issues={}
    if not q or q.hook=="" then issues[#issues+1]="Write a quest hook explaining why the party should act." end
    if not q or #q.objectives==0 then issues[#issues+1]="Add at least one objective." end
    if q then
        for i,o in ipairs(q.objectives) do if o.task=="" then issues[#issues+1]="Objective "..i.." needs a public task or scene prompt." end end
        if q.success=="" then issues[#issues+1]="Write a success ending (what changed?)." end
        if #q.objectives>0 then
            local reached={}
            local function walk(id)
                if reached[id] then return end; reached[id]=true
                local o=ST.find(q.objectives,id)
                if o then walk(ST.questRoute(q,id,o.complete)); walk(ST.questRoute(q,id,o.alternate)) end
            end
            walk(q.objectives[1].id)
            if not reached.success then issues[#issues+1]="No path reaches the success ending." end
            for i,o in ipairs(q.objectives) do if not reached[o.id] then issues[#issues+1]="Objective "..i.." is unreachable; adjust a route or reorder." end end
        end
    end
    return issues
end
function ST.questReady(q)
    local v,e=checked(q,false); if not v then return nil,e end
    local issues=ST.questIssues(v); if #issues>0 then return nil,issues[1] end
    return v
end
local function copyPortable(q)
    local v,e=checked(q,false); if not v then return nil,e end
    v.objectives=ST.jsonArray(v.objectives)
    return v
end
function ST.exportQuest(q)
    local v,e=copyPortable(q); if not v then return nil,e end
    local ok,data=pcall(ST.jsonEncode,{format="WQQ1",kind="Quest",quest=v})
    if not ok then return nil,"Quest could not be encoded." end
    local result="WQQ1:"..data
    if #result>ST.backupLimit then return nil,"Quest package exceeds the 200,000-byte limit." end
    return result
end
function ST.inspectQuest(input)
    if type(input)~="string" or #input>ST.backupLimit then return nil,"Quest package is too large." end
    local s=ST.trim(input)
    if s:sub(1,5)~="WQQ1:" then return nil,"Paste a complete WQQ1 quest package." end
    local ok,p=pcall(ST.jsonDecode,s:sub(6))
    if not ok or type(p)~="table" or ST.isJSONArray(p) or p.format~="WQQ1" or p.kind~="Quest" then return nil,"Invalid WQQ1 quest package." end
    return checked(p.quest,true)
end
function ST.importQuest(input)
    local q,e=ST.inspectQuest(input); if not q then return nil,e end
    return ST.saveQuest(q)
end
-- Revalidate the current permission and exact projected entry after review.
-- Only public fields cross the bridge. Never copy notes, trail or CFT IDs.
function ST.questFromCampfire(snapshot)
    if type(snapshot)~="table" then return nil,"Choose a permitted Campfire Tales entry." end
    local source
    for _,r in ipairs(ST.campfireHooks()) do
        if r.id==snapshot.id and r.key==snapshot.key and r.title==snapshot.title and r.body==snapshot.body and r.author==snapshot.author
            and r.permission==snapshot.permission and r.kind==snapshot.kind and r.location==snapshot.location then source=r break end
    end
    if not source then return nil,"Source changed or permission no longer permits adaptation. Choose it again." end
    local where=source.location~="" and (" in "..source.location) or ""
    local rumor=source.kind=="Rumor"
    local q,err=ST.saveQuest({title=source.title,location=source.location,hook=source.body,
        source={title=source.title,author=source.author,permission=source.permission,kind=source.kind},
        notes="Draft from a permitted "..source.kind:lower()..". Decide what is true in your own version. Review the hook before sharing; do not reveal private information.",
        objectives={
            {id="step_1",title=rumor and "Trace the rumor" or "Follow the tale",
                task="Find a lead"..where.." connected to "..source.title..". Decide who to ask or where to look.",kind="Investigate",method="Freeform"},
            {id="step_2",title=rumor and "Verify the account" or "Uncover the legacy",
                task=rumor and "Compare two clues or accounts. Decide what can be trusted; the rumor need not be true."
                    or "Revisit the event, place or character mentioned in the tale. Decide what evidence, if any, the party discovers.",kind="Choice",method="Freeform"},
            {id="step_3",title=rumor and "Act on the truth" or "Resolve the story",
                task="Let the party decide how to respond to what they learn. Write an ending that reflects their choices.",kind="Other",method="Freeform"}
        }})
    if q and ST.recordQuestAdaptation then ST.recordQuestAdaptation(q,source) end
    return q,err
end
function ST.questExample()
    return ST.saveQuest({title="The Lantern at the Crossroads",location="A quiet crossroads (adapt to any zone)",
        author="The Broken Compass",giver="The roadkeeper",dialogue="The old lantern hasn't been lit in days. Would you look into it?",
        hook="A worried roadkeeper asks the party to investigate a dark lantern at a familiar crossroads. Travelers whisper that it once guided them safely home.",
        prerequisites="No level, class, dice system or additional addon required.",
        success="The party uncovers the truth and chooses how to restore safe passage. The roadkeeper thanks them.",
        failure="The road stays dark tonight, but the party returns with a clue. Another attempt or different approach remains possible.",
        notes="Use the witness or clue to suit your group. Maybe the caretaker moved the lamp to protect someone. Let players surprise you.",
        handoutTitle="A weathered note",handout="If the light goes out, look for three stones beside the road. Follow the trail only if you choose.",
        objectives={
            {id="step_1",title="Ask the roadkeeper",task="Find the roadkeeper and ask what changed. Offer at least two possible leads.",notes="Offer the handout if the group asks for evidence.",kind="Talk",method="Freeform",alternate="next"},
            {id="step_2",title="Examine the crossroads",task="Look for the three stones, tracks or another sign. Decide what the evidence means.",notes="An optional challenge can reveal a clue; use freeform, any dice system, or choose an outcome.",kind="Investigate",method="Freeform",alternate="next"},
            {id="step_3",title="Choose what to do",task="Confront the problem, repair the lantern, negotiate, or propose a different solution.",notes="Reward creativity; no required combat.",kind="Choice",method="Freeform",alternate="failure"}
        }})
end
function ST.questRunStart(q)
    local ready,e=ST.questReady(q); if not ready then return nil,e end
    return {quest=ready,current="intro",history={},status="In progress"}
end
function ST.questRunStep(run,choice)
    if not run or run.status~="In progress" then return nil,"Start a new playtest." end
    local q=run.quest
    if run.current=="intro" then
        if choice~="complete" then return nil,"Begin the quest first." end
        run.current=q.objectives[1].id; return run
    end
    local o=ST.find(q.objectives,run.current)
    if not o or (choice~="complete" and choice~="alternate" and not (choice=="skip" and o.optional)) then return nil,"Choose a valid outcome." end
    run.history[#run.history+1]={id=o.id,outcome=choice}
    run.current=ST.questRoute(q,o.id,choice=="complete" and o.complete or o.alternate)
    if run.current=="success" or run.current=="failure" then run.status=run.current=="success" and "Completed" or "Alternate ending" end
    return run
end
function ST.questRunText(run)
    local q=run.quest
    if run.current=="intro" then return q.title,q.hook..(q.dialogue~="" and "\n\n"..q.giver..": "..q.dialogue or ""),q.notes end
    if run.current=="success" then return "Success ending",q.success,"" end
    if run.current=="failure" then return "Alternate ending",q.failure~="" and q.failure or "The story takes a different turn. Work with the party to decide what changes.", "" end
    local o,i=ST.find(q.objectives,run.current)
    return i..". "..o.title,o.task,o.notes,o
end
-- Generate portable scene/objective/check/handout assets. STK3 validation
-- and import handle all ID remapping and capacity checks atomically.
function ST.questModule(q)
    local v,e=ST.questReady(q); if not v then return nil,e end
    local a=ST.jsonArray
    local credit=ST.questCredit(v)
    local description=credit..(v.author~="" and ((credit~="" and "\n" or "").."Quest creator: "..v.author) or "")
    if v.prerequisites~="" then description=description.."\nPrerequisites: "..v.prerequisites end
    local p={format="STK3",kind="Module",title=v.title,description=ST.clean(description,12000),entry="quest_module",
        scenes=a(),npcs=a(),checks=a(),objectives=a(),handouts=a(),modules=a()}
    local root={id="quest_module",title=v.title,description=p.description,scenes=a(),npcs=a(),checks=a(),objectives=a(),handouts=a()}
    p.modules[1]=root
    local function scene(id,title,narration,notes)
        local s={id=id,title=ST.clean(title,100),location=v.location,narration=narration,notes=notes or ""}
        p.scenes[#p.scenes+1]=s; root.scenes[#root.scenes+1]=id; return s
    end
    local intro=scene("quest_intro",v.title,v.hook,ST.clean(description.."\n"..v.notes,12000))
    intro.labelA="Begin quest"; intro.nextA=v.objectives[1].id
    if v.giver~="" then
        p.npcs[1]={id="quest_giver",title=v.giver,role="Quest giver",dialogue=v.dialogue}
        root.npcs[1]="quest_giver"; intro.npcs=a({"quest_giver"})
    elseif v.dialogue~="" then intro.notes=ST.clean(intro.notes.."\nSuggested dialogue: "..v.dialogue,12000) end
    if v.handout~="" then
        p.handouts[1]={id="quest_handout",title=v.handoutTitle,kind="Document",body=v.handout}
        root.handouts[1]="quest_handout"; intro.handouts=a({"quest_handout"})
    end
    local function dest(o,route)
        local d=ST.questRoute(v,o.id,route)
        return d=="success" and "quest_success" or d=="failure" and "quest_alternate" or d
    end
    for i,o in ipairs(v.objectives) do
        local s=scene(o.id,o.title,o.task,ST.clean((o.optional and "Optional objective; skip uses alternate route.\n" or "")..o.notes,12000))
        s.labelA="Complete"; s.nextA=dest(o,o.complete); s.labelB=o.optional and "Alternate / skip" or "Alternate"; s.nextB=dest(o,o.alternate)
        local oid="objective_"..i
        p.objectives[#p.objectives+1]={id=oid,title=o.title,description=o.task,notes=o.notes,initial="Pending"}
        root.objectives[#root.objectives+1]=oid; s.objectives=a({oid})
        if o.method~="Freeform" then
            local id="check_"..i
            p.checks[#p.checks+1]={id=id,title=ST.clean(o.title.." check",100),method=o.method,notation=o.dice,dc=o.dc,
                mode="Normal",comparison=o.method=="Local dice" and o.dc~="" and "At least" or "Manual",
                notes="Optional resolution. GM chooses the route; no automatic progress."}
            root.checks[#root.checks+1]=id; s.checks=a({id})
        end
    end
    scene("quest_success","Success ending",v.success)
    scene("quest_alternate","Alternate ending",v.failure~="" and v.failure or "The story takes a different turn. Decide what changes with your group.")
    local ok,code=pcall(ST.jsonEncode,p)
    if not ok or #code+5>ST.backupLimit then return nil,"Generated quest module is too large. Shorten the quest text." end
    code="STK3:"..code
    local parsed,err=ST.inspectPackage(code); if not parsed then return nil,err end
    return parsed,code
end
function ST.buildQuest(q,c,chapterID)
    if (chapterID and not c) or (c and type(c)~="table") then return nil,"Destination campaign no longer exists." end
    local p,code=ST.questModule(q); if not p then return nil,code end
    if c then
        if ST.campaign(c.id)~=c or not ST.chapter(c,chapterID) then return nil,"Choose an existing campaign and chapter." end
        local destination,kind,id=ST.importPackage(code,c)
        if not destination then return nil,kind end
        local module=ST.asset(destination,"module",id)
        ST.moveScenesToChapter(destination,chapterID,module.scenes)
        if ST.recordQuestBuild then ST.recordQuestBuild(destination,id,q) end
        return destination,id
    end
    -- Standalone quest becomes a new independent adventure, ready for Run.
    -- p is a validated STK3 module graph. Convert to campaign format.
    p.format="STK3"; p.kind="Campaign"; p.entry=""; p.setting=q.location
    p.premise=q.hook; p.notes=ST.clean(ST.questCredit(q).."\n"..q.notes,12000)
    p.activeScene="quest_intro"; p.activeModule="quest_module"; p.activeRuleset=""
    p.session=1; p.round=1; p.started=false; p.turn=""; p.created=ST.now()
    local ok,encoded=pcall(ST.jsonEncode,p)
    if not ok or #encoded+5>ST.backupLimit then return nil,"Generated adventure is too large. Shorten quest text." end
    local result,err=ST.importPackage("STK3:"..encoded,nil,true)
    if not result then return nil,err end
    result.title=q.title
    local chapter=ST.chapter(result,result.activeChapter)
    if chapter then chapter.title=ST.clean(q.title,100) end
    if ST.recordQuestBuild then ST.recordQuestBuild(result,result.activeModule,q) end
    return result,result.activeModule
end
