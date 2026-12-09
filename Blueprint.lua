local _,ST=...
-- Quest-first portable designs, independent from live campaign and player state.
-- A blueprint contains snapshots of WQQ1 designs, not mutable library references.
ST.blueprintLimit=20
ST.blueprintChapterLimit=8
ST.blueprintQuestLimit=12
local function list(k)
    if type(ST.db[k])~="table" then ST.db[k]={} end
    return ST.db[k]
end
function ST.blueprints() return list("blueprints") end
function ST.blueprint(id) return ST.find(ST.blueprints(),id) end
function ST.blueprintRuns()
    local a=list("blueprintRuns")
    for i=#a,1,-1 do if not ST.campaign(a[i].campaign) then table.remove(a,i) end end
    return a
end
function ST.blueprintRun(id) return ST.find(ST.blueprintRuns(),id) end
function ST.blueprintRunFor(c)
    for _,r in ipairs(ST.blueprintRuns()) do if c and r.campaign==c.id then return r end end
end
local limits={title=100,setting=150,synopsis=4000,themes=200,group=80}
local function overview(raw,strict)
    local r={}
    for k,n in pairs(limits) do
        if strict and (type(raw[k])~="string" or #raw[k]>n or raw[k]:find("[%z\1-\8\11\12\14-\31\127]")) then error("Invalid "..k,0) end
        r[k]=ST.clean(raw[k],n)
    end
    if r.title=="" then error("Enter a campaign name.",0) end
    return r
end
function ST.saveBlueprint(raw,id)
    local b=id and ST.blueprint(id)
    if id and not b then return nil,"Campaign design no longer exists." end
    if not b and #ST.blueprints()>=ST.blueprintLimit then return nil,"Campaign design library is full." end
    local ok,r=pcall(overview,raw,false); if not ok then return nil,r end
    if not b then
        b={id=ST.id(),chapters={{id=ST.id(),title="Chapter 1"}},nodes={}}
        ST.blueprints()[#ST.blueprints()+1]=b
    end
    for k,v in pairs(r) do b[k]=v end
    return b
end
function ST.deleteBlueprint(id)
    local _,i=ST.find(ST.blueprints(),id)
    if not i then return false end
    table.remove(ST.blueprints(),i); return true
end
function ST.blueprintChapter(b,id) return ST.find(b and b.chapters,id) end
function ST.blueprintNode(b,id) return ST.find(b and b.nodes,id) end
function ST.blueprintOrdered(b)
    local out={}
    for _,ch in ipairs(b.chapters) do
        for _,n in ipairs(b.nodes) do if n.chapter==ch.id then out[#out+1]=n end end
    end
    return out
end
function ST.blueprintQuest(n) return n and ST.inspectQuest(n.code) end
function ST.blueprintChapterNodes(b,id)
    local out={}
    for _,n in ipairs(b.nodes) do if n.chapter==id then out[#out+1]=n end end
    return out
end
function ST.saveBlueprintChapter(b,title,id)
    if not b then return nil,"Choose a design first." end
    title=ST.clean(title,100); if title=="" then return nil,"Enter a chapter name." end
    local ch=ST.blueprintChapter(b,id)
    if id and not ch then return nil,"Chapter no longer exists." end
    if not ch then
        if #b.chapters>=ST.blueprintChapterLimit then return nil,"Eight-chapter limit reached." end
        ch={id=ST.id()}; b.chapters[#b.chapters+1]=ch
    end
    ch.title=title; return ch
end
function ST.removeBlueprintChapter(b,id)
    local _,i=ST.blueprintChapter(b,id)
    if not i or #b.chapters==1 then return nil,"Keep at least one chapter." end
    if #ST.blueprintChapterNodes(b,id)>0 then return nil,"Move or remove its quests first." end
    table.remove(b.chapters,i); return true
end
local outcomes={["Any ending"]=true,Success=true,Alternate=true}
local function orderErrors(b)
    local pos={}
    for i,n in ipairs(ST.blueprintOrdered(b)) do pos[n.id]=i end
    for _,n in ipairs(b.nodes) do
        if not pos[n.id] then return "A quest has no valid chapter." end
        local seen={}
        for _,g in ipairs(n.gates) do
            if not pos[g.id] or pos[g.id]>=pos[n.id] or seen[g.id] or not outcomes[g.outcome] then
                return "Prerequisites must refer to distinct earlier quests. Change the prerequisite before moving or deleting its quest."
            end
            seen[g.id]=true
        end
    end
end
function ST.moveBlueprintChapter(b,id,d)
    local ch,i=ST.blueprintChapter(b,id)
    if not ch or (d~=1 and d~=-1) or not b.chapters[i+d] then return nil,"Cannot move chapter further." end
    b.chapters[i],b.chapters[i+d]=b.chapters[i+d],ch
    local err=orderErrors(b)
    if err then b.chapters[i],b.chapters[i+d]=ch,b.chapters[i]; return nil,err end
    return true
end
function ST.addBlueprintQuest(b,chapter,q)
    if not ST.blueprintChapter(b,chapter) then return nil,"Choose an existing chapter." end
    if #b.nodes>=ST.blueprintQuestLimit then return nil,"Twelve-quest limit reached. Split into another campaign design." end
    local code,e=ST.exportQuest(q); if not code then return nil,e end
    local n={id=ST.id(),chapter=chapter,code=code,optional=false,finale=false,mode="All",gates={}}
    b.nodes[#b.nodes+1]=n; return n
end
function ST.replaceBlueprintQuest(b,id,q)
    local n=ST.blueprintNode(b,id); if not n then return nil,"Quest no longer exists." end
    local code,e=ST.exportQuest(q); if not code then return nil,e end
    n.code=code; return n
end
function ST.configureBlueprintQuest(b,id,optional,finale,mode,gates)
    local n=ST.blueprintNode(b,id)
    if not n or (mode~="All" and mode~="Any") or type(gates)~="table" or #gates>2 then return nil,"Invalid quest settings." end
    if optional and finale then return nil,"A campaign finale cannot be optional." end
    local copy={}
    for _,g in ipairs(gates) do
        if type(g)~="table" or type(g.id)~="string" or not outcomes[g.outcome] then return nil,"Invalid prerequisite." end
        copy[#copy+1]={id=g.id,outcome=g.outcome}
    end
    local old=n.gates; n.gates=copy
    local e=orderErrors(b); if e then n.gates=old; return nil,e end
    n.optional=optional==true; n.finale=finale==true; n.mode=mode
    return n
end
function ST.moveBlueprintQuest(b,id,d)
    local n,i=ST.blueprintNode(b,id)
    if not n or (d~=-1 and d~=1) then return nil,"Choose a quest." end
    local j=i+d
    while b.nodes[j] and b.nodes[j].chapter~=n.chapter do j=j+d end
    if not b.nodes[j] then return nil,"Cannot move quest further in this chapter." end
    b.nodes[i],b.nodes[j]=b.nodes[j],n
    local e=orderErrors(b); if e then b.nodes[i],b.nodes[j]=n,b.nodes[i]; return nil,e end
    return true
end
function ST.moveBlueprintQuestTo(b,id,chapter)
    local n,i=ST.blueprintNode(b,id)
    if not n or not ST.blueprintChapter(b,chapter) then return nil,"Choose a quest and chapter." end
    local old=n.chapter; n.chapter=chapter
    table.remove(b.nodes,i); b.nodes[#b.nodes+1]=n
    local e=orderErrors(b)
    if e then table.remove(b.nodes); table.insert(b.nodes,i,n); n.chapter=old; return nil,e end
    return true
end
function ST.removeBlueprintQuest(b,id)
    local _,i=ST.blueprintNode(b,id); if not i then return nil,"Choose a quest." end
    for _,n in ipairs(b.nodes) do for _,g in ipairs(n.gates) do if g.id==id then return nil,"Clear dependent prerequisites before removal." end end end
    table.remove(b.nodes,i); return true
end
local function satisfied(n,results)
    if #n.gates==0 then return true end
    local matches=0
    for _,g in ipairs(n.gates) do
        local v=results[g.id]
        if (v=="Success" or v=="Alternate") and (g.outcome=="Any ending" or v==g.outcome) then matches=matches+1 end
    end
    return n.mode=="Any" and matches>0 or matches==#n.gates
end
function ST.blueprintIssues(b)
    local out={}
    if not b or #b.nodes==0 then return {"Add at least one quest."} end
    local e=orderErrors(b); if e then return {e} end
    local ordered=ST.blueprintOrdered(b); local finales=0
    -- Capacity of the fully materialized adventure is checked before any run.
    local counts={}
    for _,n in ipairs(ordered) do
        local q,err=ST.blueprintQuest(n)
        if not q then out[#out+1]=err or "Invalid quest snapshot."
        else
            local issues=ST.questIssues(q)
            for _,msg in ipairs(issues) do out[#out+1]=q.title..": "..msg end
            if #issues==0 then
                local p,why=ST.questModule(q)
                if not p then out[#out+1]=q.title..": "..why
                else for _,k in ipairs({"scenes","npcs","checks","objectives","handouts","modules"}) do counts[k]=(counts[k] or 0)+#p[k] end end
            end
        end
        if n.finale then finales=finales+1 end
    end
    for _,k in ipairs({"scenes","npcs","checks","objectives","handouts","modules"}) do
        if (counts[k] or 0)>(ST.limits[k] or 0) then out[#out+1]="Campaign exceeds the "..k.." capacity; split into smaller designs." end
    end
    if finales==0 then out[#out+1]="Mark at least one quest as a campaign finale." end
    local visited,dead={},false
    -- Bounded by 12 quests. Explore both ending outcomes and optional skips.
    -- A reached finale is terminal; do not mark quests beyond it reachable.
    local function visit(i,state,ended)
        if i>#ordered then if not ended then dead=true end; return end
        local n=ordered[i]
        if ended or not satisfied(n,state) then visit(i+1,state,ended); return end
        visited[n.id]=true
        state[n.id]="Success"; visit(i+1,state,n.finale)
        state[n.id]="Alternate"; visit(i+1,state,n.finale)
        state[n.id]=nil
        if n.optional then visit(i+1,state,false) end
    end
    -- An independent finale can be delayed until other available quests
    -- are explored. Only prerequisites, not arbitrary list order, gate play.
    -- Check ordered paths conservatively, advising finale placement last.
    if finales>0 then
        visit(1,{},false)
        for _,n in ipairs(ordered) do
            if not visited[n.id] then local q=ST.blueprintQuest(n); out[#out+1]="Unreachable before a finale: "..(q and q.title or "quest") end
        end
        if dead then out[#out+1]="An outcome or skipped side quest leaves no reachable finale. Add a fallback ending path." end
    end
    return out
end
function ST.blueprintSummary(b)
    local out={b.title,b.setting,b.synopsis,"Themes: "..b.themes.." | Group: "..b.group}
    for _,ch in ipairs(b.chapters) do
        out[#out+1]="\n"..ch.title
        for _,n in ipairs(ST.blueprintChapterNodes(b,ch.id)) do
            local q=ST.blueprintQuest(n)
            local gates={}
            for _,g in ipairs(n.gates) do local p=ST.blueprintQuest(ST.blueprintNode(b,g.id)); gates[#gates+1]=(p and p.title or "Missing quest").." ("..g.outcome..")" end
            out[#out+1]="  "..(q and q.title or "Invalid snapshot")..(n.optional and " [Side quest]" or "")..(n.finale and " [Finale]" or "")..(#gates>0 and (" | Requires "..table.concat(gates,n.mode=="All" and " + " or " / ")) or " | Available at start")
        end
    end
    return table.concat(out,"\n")
end
local function portable(b)
    local r=overview(b,false); r.chapters=ST.jsonArray(); r.nodes=ST.jsonArray()
    local remap={}
    for i,ch in ipairs(b.chapters) do remap[ch.id]="chapter_"..i; r.chapters[i]={id=remap[ch.id],title=ch.title} end
    for i,n in ipairs(b.nodes) do remap[n.id]="quest_"..i end
    for i,n in ipairs(b.nodes) do
        local gates=ST.jsonArray()
        for _,g in ipairs(n.gates) do gates[#gates+1]={id=remap[g.id],outcome=g.outcome} end
        r.nodes[i]={id=remap[n.id],chapter=remap[n.chapter],code=n.code,optional=n.optional,finale=n.finale,mode=n.mode,gates=gates}
    end
    return r
end
function ST.exportBlueprint(b)
    local ok,s=pcall(function() return "WQC1:"..ST.jsonEncode({format="WQC1",kind="Campaign design",design=portable(b)}) end)
    if not ok or #s>ST.backupLimit then return nil,"Design exceeds the package size limit or is invalid." end
    return s
end
function ST.inspectBlueprint(input)
    if type(input)~="string" or #input>ST.backupLimit or input:sub(1,5)~="WQC1:" then return nil,"Paste a complete WQC1 campaign design (maximum 200,000 bytes)." end
    local ok,b=pcall(function()
        local p=ST.jsonDecode(input:sub(6)); assert(type(p)=="table" and p.format=="WQC1" and p.kind=="Campaign design","Invalid WQC1 type.")
        local d=p.design; assert(type(d)=="table","Invalid design.")
        local b=overview(d,true); b.chapters={}; b.nodes={}
        assert(ST.isJSONArray(d.chapters) and #d.chapters>=1 and #d.chapters<=ST.blueprintChapterLimit,"Invalid chapter list.")
        assert(ST.isJSONArray(d.nodes) and #d.nodes<=ST.blueprintQuestLimit,"Invalid quest list.")
        local chapters,ids={},{ }
        for _,ch in ipairs(d.chapters) do
            assert(type(ch)=="table" and type(ch.id)=="string" and ch.id:match("^chapter_%d+$") and not chapters[ch.id] and type(ch.title)=="string" and #ch.title<=100 and ST.clean(ch.title,100)~="","Invalid chapter.")
            chapters[ch.id]=true; b.chapters[#b.chapters+1]={id=ch.id,title=ST.clean(ch.title,100)}
        end
        for _,n in ipairs(d.nodes) do
            assert(type(n)=="table" and type(n.id)=="string" and n.id:match("^quest_%d+$") and not ids[n.id] and chapters[n.chapter],"Invalid quest placement.")
            assert(type(n.optional)=="boolean" and type(n.finale)=="boolean" and not (n.optional and n.finale) and (n.mode=="All" or n.mode=="Any"),"Invalid quest settings.")
            local q,e=ST.inspectQuest(n.code); assert(q,e); local code=assert(ST.exportQuest(q))
            assert(ST.isJSONArray(n.gates) and #n.gates<=2,"Invalid prerequisites.")
            local gates={}
            for _,g in ipairs(n.gates) do assert(type(g)=="table" and type(g.id)=="string" and outcomes[g.outcome],"Invalid prerequisite."); gates[#gates+1]={id=g.id,outcome=g.outcome} end
            ids[n.id]=true; b.nodes[#b.nodes+1]={id=n.id,chapter=n.chapter,code=code,optional=n.optional,finale=n.finale,mode=n.mode,gates=gates}
        end
        assert(not orderErrors(b),orderErrors(b))
        return b
    end)
    if not ok then return nil,"Invalid campaign design: "..tostring(b) end
    return b
end
function ST.importBlueprint(input)
    if #ST.blueprints()>=ST.blueprintLimit then return nil,"Campaign design library is full." end
    local b,e=ST.inspectBlueprint(input); if not b then return nil,e end
    b.id=ST.id(); local remap={}
    for _,ch in ipairs(b.chapters) do local id=ch.id; ch.id=ST.id(); remap[id]=ch.id end
    for _,n in ipairs(b.nodes) do local id=n.id; n.id=ST.id(); remap[id]=n.id; n.chapter=remap[n.chapter] end
    for _,n in ipairs(b.nodes) do for _,g in ipairs(n.gates) do g.id=remap[g.id] end end
    ST.blueprints()[#ST.blueprints()+1]=b; return b
end
-- Immutable per-group copy. Build only unlocked quests, so locked branches
-- never appear in the ordinary Run dashboard before the GM starts them.
function ST.startBlueprintRun(b,group)
    group=ST.clean(group,100); if group=="" then return nil,"Enter a group name." end
    local issues=ST.blueprintIssues(b); if #issues>0 then return nil,issues[1] end
    local c,e=ST.newCampaign({title=b.title,setting=b.setting,premise=b.synopsis,notes=""})
    if not c then return nil,e end
    ST.renamePlaythrough(c,group)
    local chapters={}
    c.chapters[1].title=b.chapters[1].title; chapters[b.chapters[1].id]=c.chapters[1].id
    for i=2,#b.chapters do local ch=ST.saveChapter(c,b.chapters[i].title); chapters[b.chapters[i].id]=ch.id end
    local r={id=ST.id(),campaign=c.id,design=ST.deepCopy(b),group=group,chapterMap=chapters,results={},active="",module="",finished=false}
    ST.blueprintRuns()[#ST.blueprintRuns()+1]=r
    return r
end
local function possible(r,n,memo)
    if memo[n.id]~=nil then return memo[n.id] end
    if #n.gates==0 then memo[n.id]=true; return true end
    local matches=0
    for _,g in ipairs(n.gates) do
        local v=r.results[g.id]
        local previous=ST.blueprintNode(r.design,g.id)
        if (v and (g.outcome=="Any ending" or v==g.outcome)) or (not v and previous and possible(r,previous,memo)) then matches=matches+1 end
    end
    local yes=n.mode=="Any" and matches>0 or matches==#n.gates
    memo[n.id]=yes; return yes
end
function ST.blueprintQuestState(r,n)
    if r.results[n.id] then return r.results[n.id]=="Success" and "Completed" or "Alternate ending" end
    if r.active==n.id then return "Active" end
    if r.finished then return "Closed" end
    return satisfied(n,r.results) and "Available" or (possible(r,n,{}) and "Locked" or "Unavailable")
end
function ST.startBlueprintQuest(r,id)
    local c=r and ST.campaign(r.campaign); local n=r and ST.blueprintNode(r.design,id)
    if not c or not n then return nil,"Playthrough or quest no longer exists." end
    if r.active~="" then return nil,"Record the active quest's outcome first." end
    if ST.blueprintQuestState(r,n)~="Available" then return nil,"Quest is not unlocked." end
    local ch=ST.chapter(c,r.chapterMap[n.chapter]); if not ch then return nil,"The quest's playthrough chapter was removed." end
    local q,e=ST.blueprintQuest(n); if not q then return nil,e end
    local dest,mid=ST.buildQuest(q,c,ch.id); if not dest then return nil,mid end
    local m=ST.asset(c,"module",mid)
    r.active=n.id; r.module=mid; r.checkpoint=m.scenes[1]
    ST.setRunModule(c,mid); ST.activate(c,m.scenes[1])
    return c
end
function ST.resumeBlueprintQuest(r)
    local c=r and ST.campaign(r.campaign)
    local m=c and ST.asset(c,"module",r.module)
    if not m or r.active=="" then return nil,"No active quest to resume." end
    local target=r.checkpoint or m.scenes[1]
    for _,sid in ipairs(m.scenes) do if c.activeScene==sid then target=sid; break end end
    if not ST.record(c,"scene",target) then return nil,"The quest checkpoint was removed." end
    ST.setRunModule(c,m.id); ST.activate(c,target)
    return c
end
function ST.finishBlueprintQuest(r,outcome)
    local c=r and ST.campaign(r.campaign); local n=r and ST.blueprintNode(r.design,r.active)
    if not c or not n or (outcome~="Success" and outcome~="Alternate") then return nil,"Choose an active quest and outcome." end
    r.results[n.id]=outcome; r.active=""; r.module=""; r.checkpoint=nil
    if n.finale then r.finished=true; ST.setPlaythroughStatus(c,"Completed") end
    for _,ch in ipairs(r.design.chapters) do
        local any,remaining=false,false
        for _,v in ipairs(ST.blueprintChapterNodes(r.design,ch.id)) do
            if r.results[v.id] then any=true
            elseif not v.optional then
                local state=ST.blueprintQuestState(r,v)
                if state=="Available" or state=="Locked" then remaining=true end
            end
        end
        local native=ST.chapter(c,r.chapterMap[ch.id])
        if native and any and not remaining then native.status="Completed" end
    end
    return true
end
-- Preserve the active quest checkpoint even if the GM browses another chapter.
local activate=ST.activate
function ST.activate(c,id)
    local scene,e=activate(c,id)
    if scene and ST.db then
        local run=ST.blueprintRunFor(c)
        local m=run and ST.asset(c,"module",run.module)
        if run and run.active~="" and m then
            for _,sid in ipairs(m.scenes) do if sid==id then run.checkpoint=id; break end end
        end
    end
    return scene,e
end
function ST.sampleBlueprint()
    local b,e=ST.saveBlueprint({title="The Compass Beneath the Tide",setting="A quiet harbor and its surrounding roads",
        synopsis="A missing sailor leaves a compass whose needle points toward an unresolved promise.",themes="Mystery, choices, consequences",group="2-5 players"})
    if not b then return nil,e end
    b.chapters[1].title="I. Whispers at the harbor"
    local finale=ST.saveBlueprintChapter(b,"II. Beneath the black water")
    local function q(title,hook,task,success,failure,optional)
        return {title=title,hook=hook,success=success,failure=failure,location=b.setting,author="The Broken Compass",
            objectives={{id="step_1",title="Investigate and decide",task=task,kind="Choice",method="Freeform",optional=optional==true}}}
    end
    local lead=assert(ST.addBlueprintQuest(b,b.chapters[1].id,q("The Missing Compass",
        "A harbor clerk asks you to find a missing sailor's compass.", "Ask witnesses; decide whether to trust the smuggler's lead.",
        "You learn a route to the sailor's hidden refuge.","The smuggler refuses, but a letter offers another way.")))
    local side=assert(ST.addBlueprintQuest(b,b.chapters[1].id,q("The Smuggler's Debt",
        "The smuggler has a debt and a useful clue.", "Negotiate or find another way to help.",
        "A clue about the tide is revealed.","The smuggler keeps their secret.")))
    ST.configureBlueprintQuest(b,side.id,true,false,"All",{})
    local a=assert(ST.addBlueprintQuest(b,finale.id,q("Rescue at Low Tide","The sailor waits in a sheltered cove.",
        "Help the sailor escape, or agree on a different solution.","The sailor returns to the harbor.","The sailor remains but sends word.")))
    local z=assert(ST.addBlueprintQuest(b,finale.id,q("The Unsent Letter","A letter tells of an old promise.",
        "Recover the letter and negotiate peace.","The promise is fulfilled.","The old dispute remains, but the harbor is safe.")))
    ST.configureBlueprintQuest(b,a.id,false,true,"All",{{id=lead.id,outcome="Success"}})
    ST.configureBlueprintQuest(b,z.id,false,true,"All",{{id=lead.id,outcome="Alternate"}})
    return b
end
