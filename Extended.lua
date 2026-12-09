local _,ST=...
-- Optional Retail/Forever TRP3 Extended authoring bridge.
-- Build detached native objects from the installed editor's template API.
-- Never register, import, edit, execute, send or activate Extended objects.
-- Native schema checked against Extended 2.3.6 (1062) and 2.3.7 (1063).
-- 2.3.7 ships a shared Retail/Forever TOC and native import/export codec.
local supported={[1062]=true,[1063]=true}
local function tableOf(v) return ST.safe(v) and type(v)=="table" and v or {} end
local function text(v,max)
    -- Data is literal prose, not TRP3 tags, links, HTML, or scripts.
    return ST.clean(ST.clean(v,max):gsub("|","¦"):gsub("{","｛"):gsub("}","｝"):gsub("<","＜"):gsub(">","＞"),max)
end
local function str(v) return ST.safe(v) and type(v)=="string" and v~="" end
local function api()
    if ST.db and ST.db.settings.trp3==false then return nil,"TRP3 integration is off. Enable it in Player > Readiness." end
    local trp=tableOf(TRP3_API); local ext=tableOf(trp.extended); local tools=tableOf(ext.tools)
    local g=tableOf(trp.globals); local u=tableOf(trp.utils); local serial=tableOf(u.serial); local strings=tableOf(u.str)
    if not ST.safe(g.extended_version) or not supported[g.extended_version] then
        local detected=ST.safe(g.extended_version) and type(g.extended_version)=="number" and (" Detected schema "..g.extended_version..".") or ""
        return nil,"Extended unavailable or unsupported (expected schema 1062/1063)."..detected
    end
    local isLoaded=C_AddOns and C_AddOns.IsAddOnLoaded
    if not ST.safe(isLoaded) then return nil,"Extended creation tools status unavailable." end
    if isLoaded==nil and ST.edition=="Forever" then isLoaded=IsAddOnLoaded end
    if not ST.safe(isLoaded) then return nil,"Extended creation tools status unavailable." end
    if isLoaded~=nil then
        local loaded=ST.call(isLoaded,"totalRP3_Extended_Tools")
        if loaded~=true and not (ST.edition=="Forever" and loaded==1) then return nil,"Enable Total RP 3: Extended and its creation tools, then reload." end
    end
    for _,name in ipairs({"getBlankItemData","getDocumentItemData","getCampaignData","getQuestData","getQuestStepData"}) do
        if not ST.safe(tools[name]) or type(tools[name])~="function" then return nil,"Extended creation templates unavailable." end
    end
    if not str(g.player_id) or not str(g.extended_display_version) or type(serial.serialize)~="function" or type(strings.id)~="function" or type(strings.sanitizeVersion)~="function" or type(ext.classExists)~="function" or ext.ID_SEPARATOR~=" " then return nil,"Extended export API is not ready." end
    local stub=tableOf(LibStub); local lib=ST.call(stub.GetLibrary,stub,"LibDeflate",true)
    local compress=tableOf(tableOf(AddOn_TotalRP3).Compression).compress
    if type(lib)~="table" or type(lib.EncodeForPrint)~="function" or type(compress)~="function" then return nil,"TRP3 export codec unavailable." end
    return {tools=tools,g=g,serial=serial.serialize,id=strings.id,sanitize=strings.sanitizeVersion,exists=ext.classExists,compress=compress,deflate=lib}
end
function ST.extendedStatus()
    local ok,a,e=pcall(api)
    if not ok then return false,"Extended export API unavailable." end
    return a~=nil,a and ("Extended "..text(a.g.extended_display_version,40).." detected. Native export available.") or e
end
local function icon(v,default)
    v=ST.clean(v,100)
    if v=="" then return default end
    if v:match("^%d+$") then local n=tonumber(v); if n and n>=1 and n<1000000000 then return n end end
    if v:match("^[%a][%w_%-]+$") then return v end
    return nil
end
function ST.extendedAsset(kind,title,body,texture)
    if kind~="Item" and kind~="Document" then return nil,"Choose an item or a readable document." end
    local name=text(title,100); local prose=text(body,12000)
    local ic=icon(texture,kind=="Document" and "inv_misc_book_16" or "inv_misc_bag_36")
    if name=="" or prose=="" then return nil,"Enter a name and description or document text." end
    if not ic then return nil,"Use an icon filename (no path), or a numeric texture ID." end
    return {kind=kind,title=name,body=prose,icon=ic}
end
-- Extended customizes an existing game NPC via its campaign ND map.
-- 2.3.7 Campaign/Editor/Normal.lua:onNPCSaved uses string creature IDs and NA/FT/DE/IC.
function ST.extendedNPC(title,role,description,dialogue,npcID,texture)
    local name=text(title,100); local id=ST.clean(npcID,12)
    local ic=icon(texture,"inv_misc_questionmark")
    if name=="" then return nil,"Enter the NPC's roleplay name." end
    if id~="" and (not id:match("^%d+$") or not ST.integer(id,1,999999999)) then return nil,"Use a positive numeric game NPC ID, or leave it blank for a manual plan." end
    if not ic then return nil,"Use an icon filename or numeric texture ID." end
    return {kind="NPC",title=name,role=text(role,150),body=text(description,12000),dialogue=text(dialogue,12000),
        npcID=id~="" and tostring(tonumber(id)) or "",icon=ic}
end
function ST.extendedTargetNPCID()
    local guid=ST.call(UnitGUID,"target")
    if type(guid)~="string" then return nil,"Target a game NPC first." end
    local id=guid:match("^Creature%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-(%d+)%-")
    if not id or not ST.integer(id,1,999999999) then return nil,"Target an existing game creature, or enter its NPC ID manually." end
    return id
end
function ST.extendedCast(c,id,npcID,texture)
    local n=c and ST.record(c,"npc",id)
    if not n then return nil,"Choose a saved cast member." end
    -- Cast description is GM reference, not public. Require a fresh public description.
    return ST.extendedNPC(n.title,n.role,"",n.dialogue,npcID or "",texture or "")
end
function ST.extendedHandout(c,id)
    local h=c and ST.find(c.handouts,id)
    if not h then return nil,"Choose a saved handout." end
    return ST.extendedAsset("Document",h.title,h.body,"")
end
local function block(list,s)
    list[#list+1]=s
end
local function buildQuestScope(scope,c,title,linear)
    if #scope.scenes==0 then return nil,"Save at least one scene first." end
    if #scope.scenes>80 or #scope.handouts>60 then return nil,"Split this into smaller modules." end
    local q={kind="Quest",title=text(title,100),linear=linear==true,steps={},documents={},objectives={},map={}}
    if q.title=="" then return nil,"Enter a title." end
    local by={}
    for i,s in ipairs(scope.scenes) do by[s.id]=string.format("scene_%03d",i) end
    for i,s in ipairs(scope.scenes) do
        local a,b=s.nextA or "",s.nextB or ""
        if q.linear and (a~="" or b~="" or (s.flagA or "")~="" or (s.flagB or "")~="") then
            return nil,"Linear mode requires scenes without branch links or branch conditions. Use Quest draft instead."
        end
        local step={id=by[s.id],title=text(s.title,100),body=text(s.narration,12000),location=text(s.location,150)}
        q.steps[#q.steps+1]=step
        for _,branch in ipairs({"A","B"}) do
            local nextID=s["next"..branch] or ""
            if nextID~="" then
                local flag=ST.find(c.flags,s["flag"..branch])
                local condition=flag and (" [requires "..text(flag.title,100).." = "..text(s["expected"..branch],150).."]") or ""
                block(q.map,step.id.." / "..branch.." ("..text(s["label"..branch],80)..") -> "..(by[nextID] or "unmapped")..condition)
            end
        end
        for _,id in ipairs(s.handouts or {}) do
            local h=ST.find(scope.handouts,id); if h then block(q.map,step.id.." / handout: "..text(h.title,100)) end
        end
    end
    for _,h in ipairs(scope.handouts) do
        local asset,e=ST.extendedAsset("Document",h.title,h.body,"")
        if not asset then return nil,"Handout "..text(h.title,100)..": "..e end
        q.documents[#q.documents+1]=asset
    end
    for _,o in ipairs(scope.objectives or {}) do q.objectives[#q.objectives+1]=text(o.title,100) end
    for _,n in ipairs(scope.npcs or {}) do
        block(q.map,"NPC to bind manually: "..text(n.title,100).." ("..text(n.role,150)..")")
        if n.dialogue and n.dialogue~="" then block(q.map,"Public dialogue: "..text(n.dialogue,12000)) end
        for _,cue in ipairs(n.cues or {}) do
            local flag=ST.find(c.flags,cue.flag)
            local condition=flag and (" [requires "..text(flag.title,100).." = "..text(cue.expected,150).."]") or ""
            block(q.map,"Dialogue cue: "..text(cue.title,100)..condition.."\n"..text(cue.dialogue,12000))
        end
    end
    for _,clue in ipairs(scope.clues or {}) do block(q.map,"Clue to implement manually: "..text(clue.title,100)) end
    for _,check in ipairs(scope.checks or {}) do block(q.map,"Check to adjudicate manually: "..text(check.title,100)) end
    for _,encounter in ipairs(scope.encounters or {}) do block(q.map,"Encounter to stage manually: "..text(encounter.title,100)) end
    return q
end
function ST.extendedQuest(c,moduleID,linear)
    if not c or ST.campaign(c.id)~=c then return nil,"Choose a saved campaign." end
    local scope,title=c,c.title
    if moduleID then
        local m=ST.asset(c,"module",moduleID)
        if not m then return nil,"Choose a saved module." end
        scope=ST.closure(c,m,"Module"); title=m.title
    end
    return buildQuestScope(scope,c,title,linear)
end
function ST.questExtendedSpec(q)
    local scope,e=ST.questModule(q); if not scope then return nil,e end
    local spec,err=buildQuestScope(scope,scope,scope.title,false)
    if spec and ST.questCredit(q)~="" then spec.credit=text(ST.questCredit(q),400); table.insert(spec.map,1,spec.credit) end
    return spec,err
end
function ST.extendedPreview(spec)
    local out={"CREATOR REVIEW ONLY. Do not distribute until all content has been reviewed.","Name: "..spec.title}
    if spec.kind=="NPC" then
        block(out,"Type: Campaign NPC customization | Icon: "..tostring(spec.icon))
        block(out,"Game NPC ID: "..(spec.npcID~="" and spec.npcID or "Not bound; select an existing game NPC in Extended."))
        block(out,"Title / role: "..spec.role.."\nPublic description: "..spec.body)
        block(out,"PUBLIC DIALOGUE PLAN (manual cutscene / dialogue setup)\n"..spec.dialogue)
        block(out,"Native import is a new campaign shell with this NPC customization, not a spawned creature. Review the ID and copy the customization into your intended Extended campaign. No quest, chat, dialogue trigger or reward is activated.")
    elseif spec.kind~="Quest" then
        block(out,"Type: "..spec.kind.." | Icon: "..tostring(spec.icon))
        block(out,spec.body)
    else
        block(out,spec.linear and "LINEAR MANUAL QUEST: Interact advances each step in saved scene order. No branch, objective automation or reward effects." or "QUEST DRAFT: Start, scene steps and final step are created. Configure step progression in Extended before play.")
        for i,s in ipairs(spec.steps) do
            block(out,s.id..(i==1 and " (initial)" or "").." | "..s.title..(s.location~="" and (" | "..s.location) or "").."\n"..s.body)
        end
        block(out,"finish (final) | Quest complete")
        for i,h in ipairs(spec.documents) do block(out,string.format("handout_%03d | READABLE ITEM | %s\n%s",i,h.title,h.body)) end
        if #spec.objectives>0 then block(out,"OBJECTIVES (unrevealed; configure reveal and completion)\n"..table.concat(spec.objectives,"\n")) end
        if #spec.map>0 then block(out,"GM BUILD PLAN (not included in native import)\n"..table.concat(spec.map,"\n")) end
        block(out,"Use Extended to bind NPC IDs, dialogue, conditions, item distribution, reward effects and objective tracking. Quill's dice and encounters remain GM-driven.")
    end
    block(out,"Private notes, campaign premise, GM synopsis, hidden clue body, live roster, player records and session history excluded. Literal formatting control characters are neutralized.")
    local result=table.concat(out,"\n\n")
    if #result>ST.backupLimit then return nil,"Preview too large. Export smaller modules." end
    return result
end
local function need(v)
    if not v then error("Unexpected Extended template or API result",0) end
    return v
end
local function template(fn,...)
    local t=ST.call(fn,...)
    need(ST.safe(t) and type(t)=="table")
    need(ST.safe(t.BA) and type(t.BA)=="table" and ST.safe(t.MD) and type(t.MD)=="table")
    need(ST.safe(t.TY) and (type(t.TY)=="string" or type(t.TY)=="number"))
    return t
end
local function pages(body)
    local out={}
    while #body>0 do
        local n=math.min(2000,#body)
        while n<#body and body:byte(n+1)>=128 and body:byte(n+1)<192 do n=n-1 end
        if n<#body then local br=body:sub(1,n):match(".*()\n"); if br and br>1000 then n=br end end
        out[#out+1]={TX=body:sub(1,n)}
        body=body:sub(n+1)
    end
    return out
end
local function item(a,id,s)
    local obj
    if s.kind=="Document" then obj=template(a.tools.getDocumentItemData,id) else obj=template(a.tools.getBlankItemData) end
    obj.BA.NA=s.title; obj.BA.IC=s.icon
    obj.BA.DE=s.kind=="Document" and "A readable roleplay document." or s.body
    if s.kind=="Document" then
        local doc=need(type(obj.IN)=="table" and type(obj.IN.doc)=="table" and obj.IN.doc)
        need(type(doc.BA)=="table")
        doc.BA.NA=s.title; doc.PA=pages(s.body)
    end
    return obj
end
local issued={}
local function newID(a)
    for _=1,12 do
        local id=ST.call(a.id)
        if str(id) and #id<=180 and not id:find("[%s|%z\1-\31]") and not issued[id] and ST.call(a.exists,id)==false then return id end
    end
    error("Failed to reserve a fresh native ID",0)
end
local function build(a,id,s)
    if s.kind=="NPC" then
        local root=template(a.tools.getCampaignData)
        root.BA.NA=ST.clean("NPC draft: "..s.title,100)
        root.BA.DE="Creator draft. Bind this existing NPC and configure dialogue in Extended."
        root.QE={}; root.IN={}
        root.ND={[s.npcID]={NA=s.title,FT=s.role,DE=s.body,IC=s.icon}}
        return root
    end
    if s.kind~="Quest" then return item(a,id,s) end
    local root=template(a.tools.getCampaignData)
    root.BA.NA=s.title; root.BA.DE=s.linear and "Roleplay adventure prepared with The Wayward Quill. Review with your storyteller." or "CREATOR DRAFT: configure quest progression before play."
    if s.credit and s.credit~="" then root.BA.DE=root.BA.DE.."\n"..s.credit end
    root.QE={}; root.IN={}
    local q=template(a.tools.getQuestData)
    q.BA.NA=s.title; q.BA.DE=s.linear and "Use Interact after completing each scene to continue." or "Creator draft. Storyteller must configure progression before play."
    q.BA.IN=true; q.BA.PR=true; q.ST={}; q.OB={}
    root.QE.quill_quest=q
    for i,step in ipairs(s.steps) do
        local d=template(a.tools.getQuestStepData); d.BA.NA=step.id
        d.BA.TX=step.title..(step.location~="" and "\n"..step.location or "").."\n\n"..step.body
        d.BA.IN=i==1; d.BA.FI=false; q.ST[step.id]=d
        if s.linear then
            local nextID=s.steps[i+1] and s.steps[i+1].id or "finish"
            -- Native built-in effect only, triggered by the player's explicit Interact.
            -- Extended treats quest_goToStep as HIGH security; never bypass its consent.
            d.AC={{TY="ACTION",SC="quill_continue"}}
            d.SC={quill_continue={ST={["1"]={t="list",e={{id="quest_goToStep",args={id.." quill_quest "..nextID}}}}}}}
        end
    end
    local finish=template(a.tools.getQuestStepData)
    finish.BA.NA="finish"; finish.BA.TX="The adventure is complete."; finish.BA.DX="The adventure is complete."; finish.BA.IN=false; finish.BA.FI=true
    q.ST.finish=finish
    for i,objective in ipairs(s.objectives) do q.OB[string.format("objective_%03d",i)]={TX=objective,AA=false} end
    for i,doc in ipairs(s.documents) do
        local key=string.format("handout_%03d",i); root.IN[key]=item(a,id.." "..key,doc)
    end
    return root
end
function ST.extendedExport(spec)
    if type(spec)~="table" then return nil,"Choose a reviewed asset." end
    if spec.kind=="NPC" and (type(spec.npcID)~="string" or not spec.npcID:match("^%d+$") or not ST.integer(spec.npcID,1,999999999)) then
        return nil,"A valid game NPC ID is required for a native NPC draft; copy the manual build plan instead."
    end
    local ok,code,id=pcall(function()
        local a,e=api(); if not a then return nil,e end
        local preview,err=ST.extendedPreview(spec); if not preview then return nil,err end
        local rootID=newID(a); local obj=build(a,rootID,spec)
        need(str(obj.MD.CB) and obj.MD.CB==a.g.player_id)
        local display=ST.call(a.sanitize,a.g.extended_display_version); need(str(display))
        local serial=ST.call(a.serial,{a.g.extended_version,rootID,obj,display}); need(str(serial) and #serial<=400000)
        local compressed=ST.call(a.compress,(serial:gsub("|","||")),false); need(str(compressed))
        local printable=ST.call(a.deflate.EncodeForPrint,a.deflate,compressed); need(str(printable) and printable:match("^[%w%(%)]+$"))
        local result="!"..printable
        if #result>ST.backupLimit then return nil,"Native export too large. Export smaller modules." end
        issued[rootID]=true
        return result,rootID
    end)
    if not ok then return nil,"Extended export failed safely. Check the installed Extended version and creation tools; no objects were imported." end
    return code,id
end
