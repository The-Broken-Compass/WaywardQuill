local _,ST=...
-- Guided adventure content and rules-neutral, GM-driven resolution.
local baseMigrate,baseSave,baseDelete,baseUnlink,baseFollow=ST.migrateContent,ST.saveAsset,ST.deleteAsset,ST.unlinkContent,ST.follow
ST.extKinds={"objectives","clues","flags","handouts","rulesets"}
ST.sceneRefs={"npcs","checks","encounters","objectives","clues","handouts"}
for _,k in ipairs(ST.extKinds) do ST.refKinds[#ST.refKinds+1]=k end
ST.limits.objectives=60 ST.limits.clues=80 ST.limits.flags=60 ST.limits.handouts=60 ST.limits.rulesets=24 ST.limits.timeline=240 ST.limits.cues=30
ST.sceneMetaFields={goal=12000,reward=12000,flagA=64,expectedA=150,flagB=64,expectedB=150}
ST.cueFields={title=100,dialogue=12000,notes=12000,flag=64,expected=150}
ST.advancedFields={
    objectives={title=100,description=12000,notes=12000,initial=20,status=20},
    clues={title=100,text=12000,notes=12000,initial=20,status=20},
    flags={title=100,initial=150,value=150,notes=12000},
    handouts={title=100,kind=40,body=12000,notes=12000},
    rulesets={title=100,description=12000,method=20,notation=100,mode=16,dc=10,comparison=16,criticalSuccess=10,criticalFailure=10,partialMargin=10,healthLabel=40},
    timeline={text=12000,category=40}
}
local checkExtras={method=20,comparison=16,criticalSuccess=10,criticalFailure=10,partialMargin=10,partialText=12000,criticalSuccessText=12000,criticalFailureText=12000,ruleset=64}
for k,v in pairs(checkExtras) do ST.contentFields.check[k]=v end
ST.contentFields.check.notation=100
ST.checkExtras=checkExtras
ST.methods={"Freeform","Local dice","External/manual"}
ST.comparisons={"At least","At most","Manual"}
ST.tiers={"Critical failure","Failure","Partial success","Success","Critical success","Freeform"}
ST.objectiveStates={"Pending","Active","Complete","Failed"}
ST.clueStates={"Hidden","Discovered"}
local function has(list,v) for _,x in ipairs(list) do if x==v then return true end end end
local function cleaned(raw,fields)
    local v={}
    for k,max in pairs(fields) do v[k]=ST.clean(raw[k],max) end
    return v
end
local function listOr(t,k) if type(t[k])~="table" then t[k]={} end end
function ST.migrateContent(c)
    -- Advanced arrays must exist before the original content layer sees references.
    for _,k in ipairs(ST.extKinds) do listOr(c,k) end
    listOr(c,"timeline")
    baseMigrate(c)
    if type(c.activeModule)~="string" then c.activeModule="" end
    if type(c.activeRuleset)~="string" then c.activeRuleset="" end
    for _,s in ipairs(c.scenes or {}) do
        for _,k in ipairs(ST.sceneRefs) do listOr(s,k) end
        for k in pairs(ST.sceneMetaFields) do if type(s[k])~="string" then s[k]="" end end
    end
    for _,n in ipairs(c.npcs or {}) do listOr(n,"cues") end
    for _,r in ipairs(c.checks or {}) do
        if r.method==nil or r.method=="" then r.method="Local dice" end
        if r.comparison==nil or r.comparison=="" then r.comparison="At least" end
        for k in pairs(checkExtras) do if r[k]==nil then r[k]="" end end
    end
end
local function optionalInt(v,lo,hi,name)
    if v=="" then return "" end
    local n=ST.integer(v,lo,hi)
    if not n then return nil,name.." must be a whole number in range." end
    return tostring(n)
end
local function validateRules(v)
    if v.method=="" then v.method="Local dice" end
    if v.comparison=="" then v.comparison="At least" end
    if v.mode=="" then v.mode="Normal" end
    if not has(ST.methods,v.method) or not has(ST.comparisons,v.comparison) or not has({"Normal","Advantage","Disadvantage"},v.mode) then return nil,"Choose valid resolution settings." end
    if v.method=="Local dice" then
        local spec,err=ST.parseDice(v.notation); if not spec then return nil,err end
        if v.mode~="Normal" and spec.count~=1 then return nil,"Advantage/disadvantage requires one die." end
        v.notation=spec.notation
    end
    local a,err=optionalInt(v.dc,-60000,60000,"DC"); if not a then return nil,err end; v.dc=a
    for _,k in ipairs({"criticalSuccess","criticalFailure"}) do
        local x,e=optionalInt(v[k],-60000,60000,k); if not x then return nil,e end; v[k]=x
    end
    local x,e=optionalInt(v.partialMargin,0,1000,"Partial margin"); if not x then return nil,e end; v.partialMargin=x
    local dc,cs,cf=tonumber(v.dc),tonumber(v.criticalSuccess),tonumber(v.criticalFailure)
    if v.comparison~="Manual" and dc then
        if v.comparison=="At least" and ((cs and cs<dc) or (cf and cf>=dc)) then return nil,"Critical success must be at least DC; critical failure below DC." end
        if v.comparison=="At most" and ((cs and cs>dc) or (cf and cf<=dc)) then return nil,"Critical success must be at most DC; critical failure above DC." end
    elseif v.comparison~="Manual" and (cs or cf or (tonumber(x) or 0)>0) then return nil,"Add a DC or choose Manual grading." end
    return v
end
function ST.cleanCheck(raw)
    local v=cleaned(raw,ST.contentFields.check)
    if v.title=="" then return nil,"Enter a check name." end
    local valid,err=validateRules(v); if not valid then return nil,err end
    if v.method=="Local dice" and v.comparison~="Manual" and v.dc=="" and (v.successText~="" or v.failureText~="" or v.partialText~="" or v.criticalSuccessText~="" or v.criticalFailureText~="") then return nil,"Add a DC, choose manual grading, or choose freeform." end
    return v
end
function ST.cleanAdvanced(key,raw)
    local spec=ST.advancedFields[key]
    if not spec or key=="timeline" then return nil,"Unknown record type." end
    local v=cleaned(raw,spec)
    if v.title=="" then return nil,"Enter a title." end
    if key=="objectives" then
        if v.initial=="" then v.initial="Pending" end
        if v.status=="" then v.status=v.initial end
        if not has(ST.objectiveStates,v.initial) or not has(ST.objectiveStates,v.status) then return nil,"Invalid objective status." end
    elseif key=="clues" then
        if v.initial=="" then v.initial="Hidden" end
        if v.status=="" then v.status=v.initial end
        if not has(ST.clueStates,v.initial) or not has(ST.clueStates,v.status) then return nil,"Invalid clue status." end
    elseif key=="handouts" then
        if v.body=="" then return nil,"Add public handout text." end
        if v.kind=="" then v.kind="Letter" end
    elseif key=="rulesets" then
        if v.method=="" then v.method="Freeform" end
        local ok,err=validateRules(v); if not ok then return nil,err end
        if v.healthLabel=="" then v.healthLabel="Fictional HP" end
    end
    return v
end
function ST.saveAdvanced(c,key,raw,id)
    if not c or ST.campaign(c.id)~=c or not ST.advancedFields[key] then return nil,"Select a campaign." end
    ST.migrateContent(c)
    local list=c[key]; local old=id and ST.find(list,id)
    if id and not old then return nil,"Record no longer exists." end
    if not old and #list>=ST.limits[key] then return nil,"Record limit reached." end
    local v,e=ST.cleanAdvanced(key,raw); if not v then return nil,e end
    if old then for k,x in pairs(v) do old[k]=x end return old end
    v.id=ST.id(); list[#list+1]=v; return v
end
function ST.timeline(c,category,text)
    if not c then return end
    ST.migrateContent(c)
    text=ST.clean(text,12000)
    if text=="" then return end
    if #c.timeline>=ST.limits.timeline then table.remove(c.timeline,1) end
    local e={id=ST.id(),category=ST.clean(category,40),text=text,created=ST.now(),session=c.session}
    c.timeline[#c.timeline+1]=e
    return e
end
function ST.setProgress(c,key,id,value)
    local r=c and ST.find(c[key],id)
    if not r then return nil,"Choose a progress record." end
    if key=="objectives" and has(ST.objectiveStates,value) or key=="clues" and has(ST.clueStates,value) then
        if r.status~=value then r.status=value; ST.timeline(c,key,r.title..": "..value) end
    elseif key=="flags" then
        local v=ST.clean(value,150)
        if r.value~=v then r.value=v; ST.timeline(c,"Flag",r.title.." = "..v) end
    else return nil,"Invalid progress value." end
    return r
end
function ST.condition(c,id,value)
    if not id or id=="" then return true end
    local f=ST.find(c.flags,id)
    return f~=nil and f.value==(value or "")
end
function ST.branchAllowed(c,s,b)
    return ST.condition(c,s["flag"..b],s["expected"..b])
end
function ST.follow(c,id,b)
    local s=ST.record(c,"scene",id)
    if s and (b=="A" or b=="B") and not ST.branchAllowed(c,s,b) then return nil,"Branch condition not met. Choose the destination manually if the story calls for an override." end
    local r,e=baseFollow(c,id,b)
    if r then ST.timeline(c,"Decision",s.title..": "..(s["label"..b]~="" and s["label"..b] or "Choice "..b).." -> "..r.title) end
    return r,e
end
local function refList(c,k,list)
    local out,seen={},{}
    for _,id in ipairs(list or {}) do
        if not ST.find(c[k],id) then return nil,"A selected "..k.." record is missing." end
        if not seen[id] then seen[id]=true; out[#out+1]=id end
    end
    return out
end
function ST.saveSceneMeta(c,id,raw)
    local s=ST.record(c,"scene",id); if not s then return nil,"Choose a saved scene." end
    ST.migrateContent(c)
    local v=cleaned(raw,ST.sceneMetaFields)
    for _,k in ipairs(ST.sceneRefs) do
        local out,err=refList(c,k,raw[k]); if not out then return nil,err end
        v[k]=out
    end
    for _,b in ipairs({"A","B"}) do if v["flag"..b]~="" and not ST.find(c.flags,v["flag"..b]) then return nil,"Branch flag no longer exists." end end
    for k,x in pairs(v) do s[k]=x end
    return s
end
function ST.saveCue(c,nid,raw,index)
    local n=ST.record(c,"npc",nid); if not n then return nil,"Choose a saved NPC." end
    listOr(n,"cues")
    if index and (not ST.integer(index,1,#n.cues)) then return nil,"Cue no longer exists." end
    if not index and #n.cues>=ST.limits.cues then return nil,"NPC cue limit reached." end
    local v=cleaned(raw,ST.cueFields)
    if v.title=="" or v.dialogue=="" then return nil,"Enter a topic and public dialogue." end
    if v.flag~="" and not ST.find(c.flags,v.flag) then return nil,"Cue flag no longer exists." end
    if index then n.cues[index]=v else n.cues[#n.cues+1]=v end
    return v
end
function ST.availableCues(c,n)
    local out={}
    if n.dialogue~="" then out[#out+1]={title="Default dialogue",dialogue=n.dialogue} end
    for _,cue in ipairs(n.cues or {}) do if ST.condition(c,cue.flag,cue.expected) then out[#out+1]=cue end end
    return out
end
function ST.saveAsset(c,kind,raw,id)
    local input=ST.deepCopy(raw)
    local old=id and ST.asset(c,kind,id)
    if old then
        -- Original forms edit the old fields; do not erase advanced fields or links.
        for k,v in pairs(old) do if input[k]==nil then input[k]=ST.deepCopy(v) end end
    end
    if kind=="check" and input.ruleset and input.ruleset~="" and not ST.find(c.rulesets,input.ruleset) then return nil,"Selected ruleset no longer exists." end
    return baseSave(c,kind,input,id)
end
local function removeRef(r,k,id)
    for i=#(r[k] or {}),1,-1 do if r[k][i]==id then table.remove(r[k],i) end end
end
function ST.unlinkContent(c,kind,id)
    baseUnlink(c,kind,id)
    local key=({scene="scenes",npc="npcs",check="checks",encounter="encounters"})[kind] or kind
    if not has(ST.refKinds,key) then return end
    for _,list in ipairs({c.scenes,c.modules,c.encounters}) do
        for _,r in ipairs(list) do removeRef(r,key,id) end
    end
    if key=="flags" then
        for _,s in ipairs(c.scenes) do for _,b in ipairs({"A","B"}) do if s["flag"..b]==id then s["flag"..b]="" s["expected"..b]="" end end end
        for _,n in ipairs(c.npcs) do for _,cue in ipairs(n.cues or {}) do if cue.flag==id then cue.flag="" cue.expected="" end end end
    elseif key=="rulesets" then
        for _,r in ipairs(c.checks) do if r.ruleset==id then r.ruleset="" end end
        if c.activeRuleset==id then c.activeRuleset="" end
    end
end
function ST.deleteAdvanced(c,key,id)
    local _,i=ST.find(c and c[key],id); if not i then return false end
    table.remove(c[key],i); ST.unlinkContent(c,key,id); return true
end
function ST.deleteAsset(c,kind,id)
    local ok=baseDelete(c,kind,id)
    if ok and kind=="module" and c.activeModule==id then c.activeModule="" end
    return ok
end
function ST.closure(c,root,kind)
    ST.migrateContent(c)
    local sets={} for _,k in ipairs(ST.refKinds) do sets[k]={} end
    local take
    local function add(r) for _,k in ipairs(ST.refKinds) do for _,id in ipairs(r[k] or {}) do take(k,id) end end end
    take=function(k,id)
        if not id or id=="" or not sets[k] or sets[k][id] then return end
        local r=ST.find(c[k],id); if not r then return end
        sets[k][id]=true
        if k=="scenes" then
            take("scenes",r.nextA); take("scenes",r.nextB)
            take("flags",r.flagA); take("flags",r.flagB)
            for _,ref in ipairs(ST.sceneRefs) do for _,v in ipairs(r[ref] or {}) do take(ref,v) end end
        elseif k=="npcs" then for _,cue in ipairs(r.cues or {}) do take("flags",cue.flag) end
        elseif k=="checks" then take("rulesets",r.ruleset)
        elseif k=="encounters" then add(r) end
    end
    if kind=="Encounter" and root.id then take("encounters",root.id) else add(root) end
    local out={}
    for _,k in ipairs(ST.refKinds) do out[k]={}; for _,r in ipairs(c[k]) do if sets[k][r.id] then out[k][#out[k]+1]=r end end end
    return out
end
function ST.setRunModule(c,id)
    ST.migrateContent(c)
    if id and id~="" and not ST.asset(c,"module",id) then return nil,"Module no longer exists." end
    c.activeModule=id or ""
    local scenes=ST.runScenes(c)
    if not ST.find(scenes,c.activeScene) then c.activeScene=scenes[1] and scenes[1].id or "" end
    ST.timeline(c,"Adventure",id and id~="" and ("Selected module: "..ST.asset(c,"module",id).title) or "All campaign scenes")
    return true
end
function ST.runScenes(c)
    local m=ST.asset(c,"module",c.activeModule)
    return m and ST.closure(c,m,"Module").scenes or c.scenes
end
function ST.contextAssets(c,key)
    local s=ST.record(c,"scene",c.activeScene)
    local out={}
    -- Explicit scene links are preferred; for legacy scenes, use module or campaign assets.
    if s and s[key] and #s[key]>0 then
        for _,id in ipairs(s[key]) do local r=ST.find(c[key],id); if r then out[#out+1]=r end end
        return out
    end
    local m=ST.asset(c,"module",c.activeModule)
    if m then return ST.closure(c,m,"Module")[key] or {} end
    return c[key] or {}
end
local tierText={["Critical failure"]="criticalFailureText",["Failure"]="failureText",["Partial success"]="partialText",["Success"]="successText",["Critical success"]="criticalSuccessText"}
function ST.outcomeText(check,tier)
    local k=tierText[tier]
    local v=k and check[k] or ""
    if v=="" and tier=="Critical success" then v=check.successText end
    if v=="" and tier=="Critical failure" then v=check.failureText end
    return v or ""
end
function ST.grade(total,check)
    local dc=tonumber(check.dc)
    if not dc or check.comparison=="Manual" then return nil end
    local high=check.comparison~="At most"
    local cs,cf=tonumber(check.criticalSuccess),tonumber(check.criticalFailure)
    local function meets(target) return high and total>=target or (not high and total<=target) end
    if cs and meets(cs) then return "Critical success" end
    if cf and (high and total<=cf or not high and total>=cf) then return "Critical failure" end
    if meets(dc) then return "Success" end
    local margin=tonumber(check.partialMargin) or 0
    if margin>0 and math.abs(dc-total)<=margin then return "Partial success" end
    return "Failure"
end
function ST.resolveCheck(check,style,tier,external,rng)
    if not check then return nil,"Select a check." end
    if style=="Local dice" then
        if check.method~="Local dice" then return nil,"This check uses freeform or external resolution." end
        local r,e=ST.roll(check.notation,check.mode,"",rng); if not r then return nil,e end
        local result=ST.grade(r.total,check)
        return {tier=result or "Freeform",text=r.text..(result and (" | "..result..(check.dc~="" and " vs "..check.dc or "")) or " | Choose outcome manually"),outcome=result and ST.outcomeText(check,result) or "",roll=r}
    elseif style=="External/manual" or style=="Freeform" then
        if not has(ST.tiers,tier) then return nil,"Choose a narrative outcome." end
        return {tier=tier,text=(style=="Freeform" and "Narrative decision" or "External/manual result")..": "..tier..(ST.trim(external)~="" and (" | "..ST.clean(external,300)) or ""),outcome=ST.outcomeText(check,tier)}
    end
    return nil,"Choose resolution method."
end
