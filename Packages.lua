local _,ST=...
local legacyExport,legacyRestore=ST.export,ST.restore
ST.exportLegacy=legacyExport
local kinds={Campaign=true,Module=true,Encounter=true}
local keys={"scenes","npcs","checks","encounters","modules","actors","recap"}
local specs={scenes=ST.fieldSpec.scene,npcs=ST.fieldSpec.npc,checks=ST.contentFields.check,encounters=ST.contentFields.encounter,modules=ST.contentFields.module,recap=ST.fieldSpec.recap,actors=ST.fieldSpec.actor}
for _,k in ipairs(ST.extKinds) do keys[#keys+1]=k; specs[k]=ST.advancedFields[k] end
keys[#keys+1]="timeline"; specs.timeline=ST.advancedFields.timeline
specs.scenes=ST.deepCopy(specs.scenes)
for k,v in pairs(ST.sceneMetaFields) do specs.scenes[k]=v end
local function fail(msg) error(msg,0) end
local function obj(t,context)
    if type(t)~="table" or ST.isJSONArray(t) then fail(context.." must be a JSON object.") end
    return t
end
local function array(t,max,context)
    if t==nil then return ST.jsonArray() end
    if not ST.isJSONArray(t) or #t>max then fail(context.." must be an array of at most "..max.." items.") end
    return t
end
local function text(v,max,context,required)
    if v==nil then v="" end
    if type(v)~="string" or #v>max or v:find("[%z\1-\8\11\12\14-\31\127]") then fail("Invalid text: "..context.." (max "..max.." bytes).") end
    v=ST.clean(v,max)
    if required and v=="" then fail(context.." is required.") end
    return v
end
local function integer(v,low,high,context,default)
    if v==nil then v=default end
    if type(v)~="number" or not ST.integer(v,low,high) then fail("Invalid integer: "..context..".") end
    return v
end
local function identifier(v,context,empty)
    if empty and (v==nil or v=="") then return "" end
    if type(v)~="string" or #v<1 or #v>64 or not v:match("^[%w:_%-]+$") then fail("Invalid ID: "..context..".") end
    return v
end
local function copyFields(raw,spec,context)
    obj(raw,context)
    local v={}
    for k,max in pairs(spec) do
        if k~="nextA" and k~="nextB" and k~="dc" then v[k]=text(raw[k],max,context.."."..k,k=="title") end
    end
    return v
end
local function actor(raw,portable)
    local v=copyFields(raw,ST.fieldSpec.actor,"participant")
    v.hp=integer(raw.hp,0,99999,"participant HP")
    v.maxHP=integer(raw.maxHP,1,99999,"participant maximum HP")
    v.initiative=integer(raw.initiative,-999,999,"participant initiative",0)
    if v.kind=="" then v.kind="Other" end
    local checked,err=ST.cleanActor(v,portable)
    if not checked then fail(err) end
    if not portable then checked.id=identifier(raw.id,"participant") end
    return checked
end
local function refs(raw,key)
    local out=ST.jsonArray(); local seen={}
    for _,id in ipairs(array(raw[key],ST.limits[key],key.." references")) do
        id=identifier(id,key.." reference")
        if seen[id] then fail("Duplicate "..key.." reference: "..id) end
        seen[id]=true; out[#out+1]=id
    end
    return out
end
local function validate(raw)
    obj(raw,"Package")
    if (raw.format~="STK2" and raw.format~="STK3" and raw.format~="STK4") or not kinds[raw.kind] or (raw.format=="STK4" and raw.kind~="Campaign") then fail("Unsupported package format or kind.") end
    local kind=raw.kind
    local p={format=raw.format,kind=kind,title=text(raw.title,100,"Package title",true)}
    p.description=text(raw.description,12000,"Package description")
    p.entry=identifier(raw.entry,"Package entry",true)
    local ids,by={},{}
    for _,key in ipairs(keys) do
        p[key]=ST.jsonArray(); by[key]={}
        for _,r in ipairs(array(raw[key],ST.limits[key],key)) do
            obj(r,key.." record")
            local v
            if key=="actors" then v=actor(r,false)
            else
                v=copyFields(r,specs[key],key)
                v.id=identifier(r.id,key)
                if key=="scenes" then
                    v.nextA=identifier(r.nextA,"scene branch A",true); v.nextB=identifier(r.nextB,"scene branch B",true)
                    if v.nextA==v.id or v.nextB==v.id then fail("A scene cannot link to itself.") end
                    for _,k in ipairs(ST.sceneRefs) do v[k]=refs(r,k) end
                    v.flagA=identifier(r.flagA,"branch flag A",true); v.flagB=identifier(r.flagB,"branch flag B",true)
                elseif key=="npcs" then
                    v.cues=ST.jsonArray()
                    for _,cue in ipairs(array(r.cues,ST.limits.cues,"NPC cues")) do
                        local x=copyFields(cue,ST.cueFields,"cue")
                        x.flag=identifier(cue.flag,"cue flag",true)
                        if x.dialogue=="" then fail("Cue dialogue is required.") end
                        v.cues[#v.cues+1]=x
                    end
                elseif key=="checks" then
                    v.ruleset=identifier(r.ruleset,"check ruleset",true)
                    if v.mode=="" then v.mode="Normal" end
                    if type(r.dc)=="number" then v.dc=tostring(integer(r.dc,-60000,60000,"check DC")) else v.dc=text(r.dc,10,"check DC") end
                    local checked,err=ST.cleanCheck(v)
                    if not checked then fail("Invalid check "..v.title..": "..err) end
                    checked.id=v.id; v=checked
                elseif key=="encounters" or key=="modules" then
                    for _,k in ipairs(ST.refKinds) do v[k]=refs(r,k) end
                    if key=="encounters" then
                        if #v.encounters>0 then fail("Encounter templates cannot contain other encounters.") end
                        v.actors=ST.jsonArray()
                        for _,a in ipairs(array(r.actors,ST.limits.actors,"encounter roster")) do v.actors[#v.actors+1]=actor(a,true) end
                    end
                elseif key=="recap" or key=="timeline" then
                    if v.text=="" then fail("Recap text is required.") end
                    if key=="recap" then
                        if r.visibility~="Private" and r.visibility~="Public" then fail("Invalid recap visibility.") end
                        v.visibility=r.visibility
                    end
                    v.session=integer(r.session,1,999999999,"recap session")
                    v.created=integer(r.created,0,99999999999,"recap timestamp",0)
                elseif ST.advancedFields[key] then
                    if key=="rulesets" then v.dc=type(r.dc)=="number" and tostring(integer(r.dc,-60000,60000,"ruleset DC")) or text(r.dc,10,"ruleset DC") end
                    local checked,err=ST.cleanAdvanced(key,v); if not checked then fail(err) end
                    checked.id=v.id; v=checked
                    if kind~="Campaign" then
                        if key=="objectives" or key=="clues" then v.status=v.initial end
                        if key=="flags" then v.value=v.initial end
                    end
                end
            end
            if ids[v.id] then fail("Duplicate record ID: "..v.id) end
            ids[v.id]=true; by[key][v.id]=v; p[key][#p[key]+1]=v
        end
    end
    local function checkRef(key,id)
        if id~="" and not by[key][id] then fail("Missing "..key.." reference: "..id) end
    end
    for _,s in ipairs(p.scenes) do
        checkRef("scenes",s.nextA); checkRef("scenes",s.nextB)
        checkRef("flags",s.flagA); checkRef("flags",s.flagB)
        for _,k in ipairs(ST.sceneRefs) do for _,id in ipairs(s[k]) do checkRef(k,id) end end
    end
    for _,n in ipairs(p.npcs) do for _,cue in ipairs(n.cues) do checkRef("flags",cue.flag) end end
    for _,r in ipairs(p.checks) do checkRef("rulesets",r.ruleset) end
    for _,list in ipairs({p.encounters,p.modules}) do
        for _,r in ipairs(list) do
            for _,key in ipairs(ST.refKinds) do for _,id in ipairs(r[key]) do checkRef(key,id) end end
        end
    end
    if kind=="Campaign" then
        if p.entry~="" then fail("Campaign package cannot have an entry ID.") end
        p.setting=text(raw.setting,150,"Campaign setting")
        p.premise=text(raw.premise,12000,"Campaign premise")
        p.notes=text(raw.notes,12000,"Campaign notes")
        p.created=integer(raw.created,0,99999999999,"Campaign creation",0)
        p.session=integer(raw.session,1,999999999,"Campaign session",1)
        p.round=integer(raw.round,1,999999999,"Campaign round",1)
        if raw.started~=nil and type(raw.started)~="boolean" then fail("Invalid encounter state.") end
        p.started=raw.started==true
        p.activeScene=identifier(raw.activeScene,"Active scene",true)
        p.activeModule=identifier(raw.activeModule,"Active module",true); p.activeRuleset=identifier(raw.activeRuleset,"Active ruleset",true)
        checkRef("modules",p.activeModule); checkRef("rulesets",p.activeRuleset)
        p.turn=identifier(raw.turn,"Current turn",true)
        checkRef("scenes",p.activeScene); checkRef("actors",p.turn)
        if p.started~=(p.turn~="") then fail("Invalid active encounter turn.") end
        for _,list in ipairs({p.recap,p.timeline}) do for _,r in ipairs(list) do if r.session>p.session then fail("History session is newer than the campaign.") end end end
        if raw.format=="STK4" then
            local function state(v,allowed,label)
                for _,x in ipairs(allowed) do if v==x then return v end end
                fail("Invalid "..label..".")
            end
            p.playthroughName=text(raw.playthroughName,100,"Playthrough name",true)
            p.playthroughStatus=state(raw.playthroughStatus,ST.playthroughStates,"playthrough status")
            p.lastPlayed=integer(raw.lastPlayed,0,99999999999,"Last played",0)
            p.activeChapter=identifier(raw.activeChapter,"Active chapter")
            p.chapters=ST.jsonArray()
            local assigned,active={},nil
            for _,r in ipairs(array(raw.chapters,ST.limits.chapters,"chapters")) do
                obj(r,"Chapter")
                local ch={id=identifier(r.id,"chapter"),title=text(r.title,100,"Chapter title",true),
                    status=state(r.status,ST.chapterStates,"chapter status"),scenes=refs(r,"scenes"),bookmark=identifier(r.bookmark,"Chapter bookmark",true)}
                if ids[ch.id] then fail("Duplicate chapter ID.") end
                ids[ch.id]=true
                local found=ch.bookmark==""
                for _,id in ipairs(ch.scenes) do
                    checkRef("scenes",id)
                    if assigned[id] then fail("Scene assigned to multiple chapters.") end
                    assigned[id]=ch.id
                    if id==ch.bookmark then found=true end
                end
                if not found then fail("Chapter bookmark is outside its chapter.") end
                if ch.id==p.activeChapter then active=ch end
                p.chapters[#p.chapters+1]=ch
            end
            for _,r in ipairs(p.scenes) do if not assigned[r.id] then fail("Scene is missing a chapter assignment.") end end
            if not active then fail("Missing active chapter.") end
            if p.activeScene~="" and (assigned[p.activeScene]~=active.id or active.bookmark~=p.activeScene) then fail("Active scene and chapter bookmark disagree.") end
        end
    else
        if #p.actors>0 or #p.recap>0 or #p.timeline>0 or raw.started or raw.turn or raw.activeScene or (raw.activeModule and raw.activeModule~="") or (raw.activeRuleset and raw.activeRuleset~="") then fail("Reusable packages cannot contain live roster, turn or recap history.") end
        local root
        if kind=="Module" then
            if #p.modules~=1 then fail("Module package must contain exactly one module.") end
            root=by.modules[p.entry]
        else
            if #p.modules~=0 or #p.encounters<1 or (p.format=="STK2" and #p.encounters~=1) then fail("Encounter package requires a root encounter and no modules.") end
            root=by.encounters[p.entry]
        end
        if not root then fail("Package entry does not match its root record.") end
        if root.title~=p.title then fail("Package title must match the root record title.") end
        local closure=ST.closure(p,root,kind)
        p.activeModule=nil; p.activeRuleset=nil
        for _,key in ipairs(ST.refKinds) do
            if #closure[key]~=#p[key] then fail("Unattached "..key.." content. Link every included record to the root or a dependency.") end
        end
    end
    return p
end
-- Projection contains only declared fields; package arrays remain explicit JSON arrays.
local function arr(list,fn)
    local out=ST.jsonArray()
    for _,v in ipairs(list or {}) do out[#out+1]=fn and fn(v) or v end
    return out
end
local function projectActor(a,portable)
    local v={}
    for k in pairs(ST.fieldSpec.actor) do v[k]=a[k] or "" end
    v.maxHP=a.maxHP; v.hp=a.hp; v.initiative=a.initiative
    if not portable then v.id=a.id else v.gameName="" end
    return v
end
local function project(key,r)
    if key=="actors" then return projectActor(r,false) end
    local v={id=r.id}
    for k in pairs(specs[key]) do v[k]=r[k] or "" end
    if key=="recap" or key=="timeline" then v.visibility=r.visibility; v.session=r.session; v.created=r.created
    elseif key=="scenes" then for _,k in ipairs(ST.sceneRefs) do v[k]=arr(r[k]) end
    elseif key=="npcs" then v.cues=arr(r.cues,function(cue) local x={} for k in pairs(ST.cueFields) do x[k]=cue[k] or "" end return x end)
    elseif key=="encounters" or key=="modules" then
        for _,k in ipairs(ST.refKinds) do v[k]=arr(r[k]) end
        if key=="encounters" then v.actors=arr(r.actors,function(a) return projectActor(a,true) end) end
    end
    return v
end
local function exportPackage(c,kind,id,freshName)
    if not c or not kinds[kind] then return nil,"Choose a campaign and package type." end
    ST.migrateContent(c)
    local p={format=kind=="Campaign" and ST.reconcileChapters and "STK4" or "STK3",kind=kind,title=c.title,description="",entry=""}
    local source=c
    if kind=="Campaign" then
        for k in pairs(ST.fieldSpec.campaign) do p[k]=c[k] end
        for _,k in ipairs({"created","session","round","started","activeScene","turn","activeModule","activeRuleset"}) do p[k]=c[k] end
        if p.format=="STK4" then
            for _,k in ipairs({"playthroughName","playthroughStatus","lastPlayed","activeChapter"}) do p[k]=c[k] end
            p.chapters=arr(c.chapters,function(ch) return {id=ch.id,title=ch.title,status=ch.status,scenes=arr(ch.scenes),bookmark=ch.bookmark} end)
        end
    else
        local root=ST.asset(c,kind=="Module" and "module" or "encounter",id)
        if not root then return nil,"Choose a saved "..kind:lower().."." end
        source=ST.closure(c,root,kind); source.modules=kind=="Module" and {root} or {}
        p.title=root.title; p.description=kind=="Module" and root.description or ""; p.entry=root.id
    end
    for _,k in ipairs(keys) do p[k]=arr(source[k],function(r) return project(k,r) end) end
    if freshName and p.format=="STK4" then
        p.playthroughName=freshName; p.playthroughStatus="Not started"; p.lastPlayed=0
        p.created=ST.now(); p.session=1; p.round=1; p.started=false; p.turn=""; p.activeModule=""
        p.actors=ST.jsonArray(); p.recap=ST.jsonArray(); p.timeline=ST.jsonArray()
        for _,r in ipairs(p.objectives) do r.status=r.initial end
        for _,r in ipairs(p.clues) do r.status=r.initial end
        for _,r in ipairs(p.flags) do r.value=r.initial end
        for _,ch in ipairs(p.chapters) do ch.bookmark=""; ch.status="Not started" end
        local first=p.chapters[1]; p.activeChapter=first.id; p.activeScene=first.scenes[1] or ""; first.bookmark=p.activeScene
    end
    local ok,out=pcall(function() return ST.jsonEncode(validate(p)) end)
    if not ok then return nil,"Cannot export: "..tostring(out) end
    local result=p.format..":"..out
    if #result>ST.backupLimit then return nil,"Package exceeds the 200,000-byte limit. Export smaller modules or back up SavedVariables while WoW is closed." end
    return result
end
function ST.exportPackage(c,kind,id) return exportPackage(c,kind,id) end
-- Community adventure templates contain authored GM material, but no live roster,
-- progress, recap or timeline. Ordinary full backups remain separate.
function ST.exportAdventureDesign(c)
    if not c or ST.campaign(c.id)~=c then return nil,"Choose a saved adventure." end
    return exportPackage(c,"Campaign",nil,"New playthrough")
end
function ST.inspectPackage(input)
    if type(input)~="string" or #input>ST.backupLimit then return nil,"Package exceeds the 200,000-byte limit." end
    local s=ST.trim(input)
    if s:sub(1,5)=="STK1:" then
        local c,err=ST.inspectLegacy(s)
        if not c then return nil,err end
        return {format="STK1",kind="Campaign",title=c.title,scenes=c.scenes,npcs=c.npcs,actors=c.actors,recap=c.recap,checks={},encounters={},modules={}}
    end
    if s:sub(1,5)=="STK2:" or s:sub(1,5)=="STK3:" or s:sub(1,5)=="STK4:" then s=s:sub(6) end
    local ok,p=pcall(function() return validate(ST.jsonDecode(s)) end)
    if not ok then return nil,"Package rejected: "..tostring(p):gsub("^.-:%d+: ","") end
    return p
end
function ST.summaryPackage(p)
    return p.kind..": "..p.title.." | "..#p.scenes.." scenes, "..#p.npcs.." cast, "..#p.checks.." checks, "..#p.encounters.." encounters, "..#p.modules.." modules"..(p.handouts and (", "..#p.handouts.." handouts, "..#p.objectives.." objectives") or "")
end
function ST.importPackage(input,c,onlyCampaign)
    local p,err=ST.inspectPackage(input)
    if not p then return nil,err end
    if onlyCampaign and p.kind~="Campaign" then return nil,"Use Library > Import package for a module or encounter." end
    if p.kind=="Campaign" then
        if #ST.db.campaigns>=ST.limits.campaigns then return nil,"Campaign limit reached." end
        if p.format=="STK1" then
            local copy,e=legacyRestore(ST.trim(input))
            if not copy then return nil,e end
            ST.migrateContent(copy)
            return copy,"Campaign"
        end
    else
        if not c or ST.campaign(c.id)~=c then return nil,"Select the destination campaign first." end
        ST.migrateContent(c)
        for _,k in ipairs(ST.refKinds) do
            if #c[k]+#p[k]>ST.limits[k] then return nil,"Destination "..k.." limit would be exceeded. Nothing imported." end
        end
        if #c.modules+#p.modules>ST.limits.modules then return nil,"Destination module limit would be exceeded. Nothing imported." end
    end
    -- All validation and capacity checks precede ID allocation or list mutations.
    local remap={}
    for _,k in ipairs(keys) do
        for _,r in ipairs(p[k]) do local old=r.id; r.id=ST.id(); remap[old]=r.id end
    end
    for _,ch in ipairs(p.chapters or {}) do local old=ch.id; ch.id=ST.id(); remap[old]=ch.id end
    local function ref(id) return remap[id] or "" end
    for _,ch in ipairs(p.chapters or {}) do
        for i,id in ipairs(ch.scenes) do ch.scenes[i]=ref(id) end
        ch.bookmark=ref(ch.bookmark)
    end
    for _,s in ipairs(p.scenes) do
        s.nextA=ref(s.nextA); s.nextB=ref(s.nextB); s.flagA=ref(s.flagA); s.flagB=ref(s.flagB)
        for _,k in ipairs(ST.sceneRefs) do for i,id in ipairs(s[k]) do s[k][i]=ref(id) end end
    end
    for _,n in ipairs(p.npcs) do for _,cue in ipairs(n.cues) do cue.flag=ref(cue.flag) end end
    for _,r in ipairs(p.checks) do r.ruleset=ref(r.ruleset) end
    for _,list in ipairs({p.modules,p.encounters}) do
        for _,r in ipairs(list) do for _,k in ipairs(ST.refKinds) do for i,id in ipairs(r[k]) do r[k][i]=ref(id) end end end
    end
    -- Private character-card notes for manual encounter actors use local IDs.
    -- Remap those prefixes together with the actor, retaining the rest verbatim.
    local actorIDs={}
    for _,r in ipairs(p.actors) do actorIDs[r.id]=true end
    for _,r in ipairs(p.recap) do
        if r.visibility=="Private" then
            local old,note=r.text:match("^%[Character card: actor:([^%]]+)%] (.*)$")
            local new=old and remap[old]
            if new and actorIDs[new] then r.text=ST.clean("[Character card: actor:"..new.."] "..note,12000) end
        end
    end
    -- Strip JSON metatables before touching SavedVariables.
    local function plain(t) return ST.deepCopy(t) end
    if p.kind=="Campaign" then
        local copy={id=ST.id(),title=ST.clean(p.title,87).." (Restored)",setting=p.setting,premise=p.premise,notes=p.notes,created=p.created,session=p.session,round=p.round,started=p.started,activeScene=ref(p.activeScene),turn=ref(p.turn),activeModule=ref(p.activeModule),activeRuleset=ref(p.activeRuleset)}
        for _,k in ipairs(keys) do copy[k]=plain(p[k]) end
        if p.format=="STK4" then
            copy.chapters=plain(p.chapters); copy.activeChapter=ref(p.activeChapter)
            copy.playthroughName=p.playthroughName; copy.playthroughStatus=p.playthroughStatus; copy.lastPlayed=p.lastPlayed
        end
        table.insert(ST.db.campaigns,copy)
        ST.migrateContent(copy)
        return copy,"Campaign"
    end
    for _,k in ipairs(ST.refKinds) do for _,r in ipairs(p[k]) do c[k][#c[k]+1]=plain(r) end end
    for _,r in ipairs(p.modules) do c.modules[#c.modules+1]=plain(r) end
    -- Import never replaces a live roster, turn, session, recap or active scene.
    if ST.reconcileChapters then ST.reconcileChapters(c) end
    return c,p.kind,ref(p.entry)
end
function ST.export(c) return ST.exportPackage(c,"Campaign") end
function ST.restore(text)
    local c,kind=ST.importPackage(text,nil,true)
    if not c then return nil,kind end
    return c
end

-- Make a clean local playthrough from the source's authored content.
-- Restore is separately exposed and retains live state.
function ST.newPlaythrough(source,name)
    name=ST.clean(name,100)
    if not source or ST.campaign(source.id)~=source then return nil,"Choose a saved adventure." end
    if name=="" then return nil,"Enter a group / playthrough name." end
    if #ST.db.campaigns>=ST.limits.campaigns then return nil,"Campaign limit reached." end
    local encoded,e=exportPackage(source,"Campaign",nil,name)
    if not encoded then return nil,e end
    local copy,err=ST.importPackage(encoded,nil,true)
    if not copy then return nil,err end
    copy.title=source.title
    return copy
end
