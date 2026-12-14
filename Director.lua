local _,ST=...
-- The advanced workspaces reuse the original UI's editor, confirmation and chat boundaries.
function ST.buildAdvancedUI(U)
    local P=U.pages
    local a,lab,field,area,form,fill,raw,choose,ask,notice=U.action,U.label,U.field,U.area,U.form,U.fill,U.raw,U.choose,U.ask,U.inform
    local camp,selected,isNew,select,draw=U.camp,U.selected,U.isNew,U.select,U.draw
    local function plain(s) return ST.plain(s or "") end
    local function saveResult(r,e) if not r then notice(e); return end select(r.id,false); draw(); notice("Saved: "..r.title) end
    local function tracked(p,e) p.fields[#p.fields+1]=e; return e end
    local function read(p,name,x,y,w,h) return tracked(p,U.scrollBox(p.right,x,y,w,h,12000,true,false)) end
    local function txt(e,s) U.setBox(e,s or "") end
    local function saved(list) return not isNew() and (ST.find(list,selected()) or list[1]) or nil end
    local function current(list) return not isNew() and ST.find(list,selected()) or nil end
    local function del(list,r,fn) if r and U.allow() then ask("Delete "..r.title.."? Any linked references or conditions to this record will be removed.",function() fn(r); select(nil,false); draw() end) end end
    local function modal(w,h,title) local m=U.modal(w,h,title); U.registerModal(m); return m end
    local function modeButton(p,opts,x,y,w,cb)
        return U.cycle(p,opts,x,y,w,cb)
    end
    local function pickFlag(c,cb) choose(c.flags,nil,function(r) cb(r and r.id or "") end,true) end
    local function nameOf(c,key,id) local r=ST.find(c[key],id); return r and r.title or "(none)" end
    local function chooseMany(list,ids,cb)
        local m=modal(565,515,"Select connected records")
        local checked={} for _,id in ipairs(ids or {}) do checked[id]=true end
        local offset=0; local rows={}; local status=lab(m,"",15,-42); local prev,next
        local function refresh()
            local n=0 for _,r in ipairs(list) do if checked[r.id] then n=n+1 end end
            status:SetText(n.." selected | "..#list.." available")
            for i,b in ipairs(rows) do local r=list[offset+i]; b.entry=r
                if r then b:SetText((checked[r.id] and "[x] " or "[ ] ")..plain(ST.clean(r.title,75))); b:Show() else b:Hide() end end
            U.enable(prev,offset>0); U.enable(next,offset+10<#list)
        end
        for i=1,10 do rows[i]=U.button(m,"",15,-67-(i-1)*33,535,function(self) if self.entry then checked[self.entry.id]=not checked[self.entry.id]; refresh() end end) end
        prev=a(m,"<",15,-405,70,function() offset=math.max(0,offset-10); refresh() end)
        next=a(m,">",480,-405,70,function() offset=offset+10; refresh() end)
        a(m,"Select all",95,-405,180,function() for _,r in ipairs(list) do checked[r.id]=true end refresh() end)
        a(m,"Clear all",285,-405,180,function() checked={}; refresh() end)
        a(m,"Done",15,-449,535,function() local out={} for _,r in ipairs(list) do if checked[r.id] then out[#out+1]=r.id end end m:Hide(); cb(out) end)
        m:HookScript("OnHide",function() U.unregisterModal(m) end)
        U.showModal(m); refresh()
    end
    -- The resolver is available from the library and the live dashboard.
    local rm=modal(650,520,"Resolve a check (optional dice)")
    local rt=lab(rm,"",15,-44,"GameFontNormalLarge"); rt:SetWidth(610)
    local rp=read({right=rm,fields={}},"",15,-78,620,88)
    local external=U.box(rm,20,-195,610,25,300,false)
    lab(rm,"Optional external result, custom dice, or reason",15,-177)
    local results=U.scrollBox(rm,15,-316,620,122,12000,true,false)
    local rc,check,result
    local localRoll
    local function resolve(style,tier)
        local r,e=ST.resolveCheck(check,style,tier,external:GetText())
        if not r then notice(e); return end
        if style~="Local dice" and result and result.roll then r.roll=result.roll; r.text=result.roll.text.." | "..r.text end
        result=r; txt(results,r.text.."\n\n"..r.outcome)
        notice("Outcome staged. Nothing sent.")
    end
    for i,tier in ipairs(ST.tiers) do local t=tier
        a(rm,t,15+((i-1)%3)*208,-228-math.floor((i-1)/3)*28,200,function() resolve(check.method=="Freeform" and "Freeform" or "External/manual",t) end)
    end
    localRoll=a(rm,"Roll local dice",15,-289,200,function() resolve("Local dice") end)
    a(rm,"Prepare outcome",15,-461,195,function() if result and result.outcome~="" then U.prepare(result.outcome,"Check outcome") else notice("Choose an outcome containing public text.") end end)
    a(rm,"Record privately",220,-461,195,function() if result and rc then ST.timeline(rc,"Check",check.title..": "..result.text); ST.addRecap(rc,check.title..": "..result.text,"Private"); notice("Recorded privately.") end end)
    a(rm,"Close",425,-461,210,function() rm:Hide() end)
    rm:HookScript("OnHide",function() external:ClearFocus() end)
    function ST.openCheck(c,r)
        if not r then return end
        rc,check,result=c,r,nil; rt:SetText(plain(r.title.." | "..r.method))
        txt(rp,(r.notes or "").."\n"..(r.notation or "").." | "..r.comparison.." | DC "..(r.dc or "")); txt(external,""); txt(results,"Choose any outcome or use local dice when enabled.")
        U.enable(localRoll,r.method=="Local dice"); U.showModal(rm)
    end
    -- Scene setup: link records and configure optional conditional branches.
    local setup=P["Scene setup"]; local sd
    form(setup,{{"goal","Scene goal (GM)",15,-12,658,88,12000},{"reward","Possible reward (GM)",15,-126,658,76,12000},{"expectedA","Branch A flag must equal",330,-230,343,nil,150},{"expectedB","Branch B flag must equal",330,-287,343,nil,150}})
    local flagButtons,linkButtons={},{}
    for i,b in ipairs({"A","B"}) do local branch=b
        flagButtons[b]=a(setup.right,"Choose flag "..b,15,-247-(i-1)*57,305,function() if sd then pickFlag(camp(),function(id) sd["flag"..branch]=id; U.dirty(true); flagButtons[branch]:SetText(branch..": "..plain(nameOf(camp(),"flags",id))) end) end end)
    end
    for i,k in ipairs(ST.sceneRefs) do local key=k
        linkButtons[k]=a(setup.right,k,15+((i-1)%3)*221,-350-math.floor((i-1)/3)*32,212,function()
            if sd then chooseMany(camp()[key],sd[key],function(ids) sd[key]=ids; U.dirty(true); linkButtons[key]:SetText(key.." ("..#ids..")") end) end
        end)
    end
    a(setup.right,"Save scene setup",15,-430,216,function() if not sd then notice("Select a saved scene."); return end local v=raw(setup); for _,k in ipairs(ST.sceneRefs) do v[k]=sd[k] end v.flagA=sd.flagA; v.flagB=sd.flagB; saveResult(ST.saveSceneMeta(camp(),selected(),v)) end)
    a(setup.right,"Edit scene",246,-430,180,function() ST.navigate("Scenes",selected()) end)
    lab(setup.right,"Link assets for the live Run dashboard. Blank condition = unrestricted.",15,-478,"GameFontHighlightSmall")
    setup.new:SetText("Scenes"); setup.new:SetScript("OnClick",function() ST.navigate("Scenes") end)
    -- Scene atmosphere is a separate, explicit action, never part of scene activation.
    local atmosphereModal=modal(570,420,"Optional Scene Director")
    local atmosphereText=lab(atmosphereModal,"",15,-48,"GameFontHighlightSmall");atmosphereText:SetWidth(540)
    local ac,aid
    local function refreshAtmosphere()
        local r=ac and ST.record(ac,"scene",aid)
        local name,details="None","Choose an atmosphere below."
        for _,v in ipairs(ST.sceneAtmosphereChoices()) do if r and r.horizonAtmosphere==v.id then name=v.title;details=v.description end end
        atmosphereText:SetText("Scene: "..plain(r and r.title or "(missing)").."\nSaved atmosphere: "..name.."\n"..details.."\nOnly the recipe ID is sent; no story text or GM notes.")
    end
    local function openAtmosphere(c,id)
        if not U.allow() or not c or not ST.record(c,"scene",id) then notice("Save/select a scene first.");return end
        ac,aid=c,id;refreshAtmosphere();U.showModal(atmosphereModal)
    end
    a(atmosphereModal,"Choose atmosphere",15,-143,262,function()
        local rows=ST.sceneAtmosphereChoices();if #rows==0 then notice("Install and enable matching Quiet Horizon.");return end
        atmosphereModal:Hide();choose(rows,nil,function(r) local ok,msg=ST.setSceneAtmosphere(ac,aid,r and r.id);notice(msg);refreshAtmosphere();U.showModal(atmosphereModal) end,true)
    end)
    a(atmosphereModal,"Clear saved atmosphere",293,-143,262,function() local ok,msg=ST.setSceneAtmosphere(ac,aid,nil);notice(msg);refreshAtmosphere() end)
    local explain=lab(atmosphereModal,"Activate this scene in Run, then click Invite group. Recipients must opt in and approve locally. Preview lasts 15 seconds; applied atmosphere expires after five minutes. End invitation or tell players /qh scene restore. Local scene associations are not included in exported packages.",15,-190,"GameFontHighlightSmall");explain:SetWidth(540)
    a(atmosphereModal,"Invite group",15,-290,262,function() local ok,msg=ST.inviteSceneAtmosphere(ac,aid);notice(msg);if ok then atmosphereModal:Hide() end end)
    a(atmosphereModal,"End last invitation",293,-290,262,function() local ok,msg=ST.endSceneAtmosphere();notice(msg) end)
    a(atmosphereModal,"Done",15,-368,540,function() atmosphereModal:Hide() end)
    a(setup.right,"Scene atmosphere",435,-430,238,function() if not isNew() then openAtmosphere(camp(),selected()) end end)
    -- NPC topic cues with optional flags.
    local cues=P.Cues; local cueIndex,cd
    form(cues,{{"title","Conversation topic",15,-55,658,nil,100},{"dialogue","PUBLIC dialogue",15,-108,658,125,12000},{"notes","PRIVATE acting notes",15,-259,658,82,12000},{"expected","Flag must equal",330,-371,343,nil,150}})
    local cflag; cflag=a(cues.right,"Condition: none",15,-388,305,function() if cd then pickFlag(camp(),function(id) cd.flag=id; U.dirty(true); cflag:SetText("Flag: "..plain(nameOf(camp(),"flags",id))) end) end end)
    local function drawCue(n,index)
        cueIndex=index; cd=ST.deepCopy(n and n.cues[index or 0] or {}); fill(cues,cd)
        cflag:SetText("Flag: "..plain(nameOf(camp(),"flags",cd.flag)))
    end
    a(cues.right,"Choose topic",15,-12,210,function()
        if not U.allow() then return end local n=current(camp().npcs); if not n then return end
        local list={} for i,r in ipairs(n.cues) do list[#list+1]={title=r.title,id=i} end
        choose(list,nil,function(r) drawCue(n,r.id); U.dirty(false) end)
    end)
    a(cues.right,"New topic",240,-12,200,function() if U.allow() then drawCue(current(camp().npcs),nil); U.dirty(false) end end)
    a(cues.right,"Save topic",15,-446,200,function()
        local n=current(camp().npcs); if not n then notice("Create an NPC first."); return end
        local v=raw(cues); v.flag=cd.flag or ""; local r,e=ST.saveCue(camp(),n.id,v,cueIndex)
        if not r then notice(e); return end cueIndex=cueIndex or #n.cues; U.dirty(false); notice("Saved topic: "..r.title)
    end)
    a(cues.right,"Delete topic",240,-446,200,function() local n=current(camp().npcs); if n and cueIndex and U.allow() then ask("Delete this cue?",function() table.remove(n.cues,cueIndex); drawCue(n,nil); U.dirty(false) end) end end)
    cues.new:SetText("Cast"); cues.new:SetScript("OnClick",function() ST.navigate("Cast") end)
    -- Progress, handouts, and rulesets use compact, mode-specific forms.
    local progress=P.Progress; local progressKey="objectives"; local forms={}; local initial,status
    local function subform(parent,defs)
        local f=CreateFrame("Frame",nil,parent.right); f:SetPoint("TOPLEFT",0,-46); f:SetSize(689,490)
        local p={right=f,fields={}}; form(p,defs); for _,e in ipairs(p.fields) do parent.fields[#parent.fields+1]=e end; return p
    end
    local pm
    pm=modeButton(progress.right,{"Objectives","Clues","Flags"},15,-10,230,function(v)
        if not U.allow() then pm:SetValue(({objectives="Objectives",clues="Clues",flags="Flags"})[progressKey]); return end
        progressKey=v:lower(); select(nil,false); draw()
    end)
    for _,k in ipairs({"objectives","clues","flags"}) do
        local defs={{"title","Name",15,-7,658,nil,100}}
        if k=="flags" then defs[#defs+1]={"initial","Initial value",15,-61,320,nil,150}; defs[#defs+1]={"value","Current value",350,-61,323,nil,150}
        else defs[#defs+1]={k=="objectives" and "description" or "text","PUBLIC description",15,-61,658,112,12000} end
        defs[#defs+1]={"notes","PRIVATE notes",15,-207,658,105,12000}
        local sp=subform(progress,defs); forms[k]=sp
        if k~="flags" then local opts=k=="objectives" and ST.objectiveStates or ST.clueStates
            lab(sp.right,"Initial state",15,-349); sp.initial=U.choice(sp.right,opts,120,-341,200,true)
            lab(sp.right,"Current state",350,-349); sp.status=U.choice(sp.right,opts,460,-341,210,true)
        end
        local key=k
        a(sp.right,"Save progress",15,-395,210,function()
            local c=camp(); local old=current(c[key]); local v=raw(sp)
            if key~="flags" then v.initial=sp.initial.value; v.status=sp.status.value end
            local oldValue=old and (old.status or old.value)
            local r,e=ST.saveAdvanced(c,key,v,old and old.id)
            if r and old and oldValue~=(r.status or r.value) then ST.timeline(c,key,r.title..": "..(r.status or r.value)) end
            saveResult(r,e)
        end)
        a(sp.right,"Delete",480,-395,193,function() local c=camp(); del(c[key],current(c[key]),function(r) ST.deleteAdvanced(c,key,r.id) end) end)
    end
    local h=P.Handouts
    form(h,{{"title","Handout title",15,-12,465,nil,100},{"kind","Type",495,-12,178,nil,40},{"body","PUBLIC player-facing content",15,-69,658,185,12000},{"notes","PRIVATE GM context (never in player handout)",15,-286,658,105,12000}})
    a(h.right,"Save handout",15,-433,165,function() saveResult(ST.saveAdvanced(camp(),"handouts",raw(h),not isNew() and selected() or nil)) end)
    a(h.right,"Copy for player",190,-433,165,function() if not U.allow() then return end local r=current(camp().handouts); local data,e=ST.exportHandout(r); if data then U.showText(data,"WQH1 PLAYER HANDOUT ONLY. Copy and give to a player privately; no GM notes.",false) else notice(e) end end)
    a(h.right,"Prepare text",365,-433,165,function() if U.allow() then local r=current(camp().handouts); if r then U.prepare(r.body,"Public handout") end end end)
    a(h.right,"Delete",540,-433,133,function() del(camp().handouts,current(camp().handouts),function(r) ST.deleteAdvanced(camp(),"handouts",r.id) end) end)
    if ST.buildWorkshopUI then a(h.right,"Direct handout delivery",15,-473,265,function() return SlashCmdList.STORYTELLERSTOOLKIT("sendhandout") end) end
    -- The same resolution vocabulary applies to rulesets and advanced checks.
    local function ruleForm(p,checkMode)
        form(p,{{"title",checkMode and "Check name (advanced)" or "Ruleset name",15,-12,658,nil,100},{"notation","Dice / external notation (optional)",15,-60,316,nil,100},{"dc","Threshold (optional)",350,-60,156,nil,10},{"criticalSuccess","Critical success",15,-161,200,nil,10},{"criticalFailure","Critical failure",236,-161,200,nil,10},{"partialMargin","Partial margin",457,-161,216,nil,10}})
        p.method=U.choice(p.right,ST.methods,15,-116,212,true); p.compare=U.choice(p.right,ST.comparisons,236,-116,212,true); p.rollMode=U.choice(p.right,{"Normal","Advantage","Disadvantage"},457,-116,216,true)
        local more=checkMode and {{"successText","PUBLIC success",15,-217,322,62,12000},{"failureText","PUBLIC failure",350,-217,323,62,12000},{"partialText","PUBLIC partial",15,-302,212,55,12000},{"criticalSuccessText","PUBLIC critical success",236,-302,212,55,12000},{"criticalFailureText","PUBLIC critical failure",457,-302,216,55,12000},{"notes","PRIVATE check notes",15,-379,658,62,12000}} or {{"healthLabel","Optional health tracker label (reference)",15,-217,658,nil,40},{"description","Rules / narrative conventions (GM reference)",15,-276,658,145,12000}}
        local orig=p.form; form(p,more); for k,e in pairs(orig) do p.form[k]=e end
    end
    local rules,checks=P.Rulesets,P["Check setup"]; ruleForm(rules,false); ruleForm(checks,true)
    local checkRule=""
    local function ruleRaw(p) local v=raw(p); v.method=p.method.value; v.comparison=p.compare.value; v.mode=p.rollMode.value; return v end
    local function fillRule(p,r) fill(p,r); p.method:SetValue(r and r.method or "Freeform"); p.compare:SetValue(r and r.comparison or "Manual"); p.rollMode:SetValue(r and r.mode or "Normal") end
    a(rules.right,"Save ruleset",15,-465,195,function() saveResult(ST.saveAdvanced(camp(),"rulesets",ruleRaw(rules),not isNew() and selected() or nil)) end)
    a(rules.right,"Set as default",220,-465,195,function() if U.allow() then local c=camp(); local r=current(c.rulesets); c.activeRuleset=r and r.id or ""; draw(); notice("Default affects new checks only.") end end)
    a(rules.right,"Delete",480,-465,193,function() del(camp().rulesets,current(camp().rulesets),function(r) ST.deleteAdvanced(camp(),"rulesets",r.id) end) end)
    a(checks.right,"Save check",15,-465,155,function() local v=ruleRaw(checks); v.ruleset=checkRule; saveResult(ST.saveAsset(camp(),"check",v,not isNew() and selected() or nil)) end)
    a(checks.right,"Use ruleset",180,-465,155,function()
        choose(camp().rulesets,nil,function(r) if r then
            local v=ruleRaw(checks); for _,k in ipairs({"method","notation","mode","dc","comparison","criticalSuccess","criticalFailure","partialMargin"}) do v[k]=r[k] end
            fillRule(checks,v); checkRule=r.id
        else checkRule="" end U.dirty(true) end,true)
    end)
    a(checks.right,"Resolve",345,-465,155,function() if U.allow() then ST.openCheck(camp(),current(camp().checks)) end end)
    a(checks.right,"Delete",510,-465,163,function() del(camp().checks,current(camp().checks),function(r) ST.deleteAsset(camp(),"check",r.id) end) end)
    -- Live dashboard all scene-relevant work without repeatedly changing tabs.
    local run=P.Run; run.controls={}; local runTitle=lab(run.right,"",15,-12,"GameFontNormalLarge"); runTitle:SetWidth(390)
    local runPublic=read(run,"",15,-65,382,116)
    local runNotes=read(run,"",15,-209,382,115)
    local goal=lab(run.right,"",15,-335,"GameFontHighlightSmall"); goal:SetWidth(382)
    local moduleLabel=lab(run.right,"",410,-29,"GameFontHighlightSmall"); moduleLabel:SetWidth(263)
    lab(run.right,"PUBLIC narration",15,-48,"GameFontHighlightSmall"); lab(run.right,"PRIVATE GM notes",15,-192,"GameFontHighlightSmall")
    local ba,bb
    local function active() local c=camp(); return c and ST.record(c,"scene",c.activeScene) end
    a(run.right,"Scene atmosphere",410,-3,263,function() local r=active();if r then openAtmosphere(camp(),r.id) else notice("Activate a saved scene first.") end end)
    run.controls.runNarration=a(run.right,"Prepare narration",15,-375,180,function() local r=active(); if r then U.prepare(r.narration,"Scene narration") end end)
    run.controls.runSetup=a(run.right,"Scene setup",205,-375,192,function() if active() then ST.navigate("Scene setup",active().id) end end)
    local function follow(b) local r=active(); if not r then return end local next,e=ST.follow(camp(),r.id,b); if next then select(next.id,false); draw() else notice(e) end end
    ba=a(run.right,"Choice A",15,-406,382,function() follow("A") end)
    bb=a(run.right,"Choice B",15,-437,382,function() follow("B") end)
    a(run.right,"Quick recap",15,-475,189,function() ST.navigate("Recap"); select(nil,true); draw() end)
    a(run.right,"Goal / reward",210,-475,187,function()
        local r=active(); if not r then return end
        U.showText("Goal:\n"..r.goal.."\n\nReward:\n"..r.reward,"GM reference only. Not player-facing.",false)
    end)
    local encounterInfo=lab(run.right,"",410,-329,"GameFontHighlightSmall"); encounterInfo:SetWidth(265)
    local function changeEncounter(fn) local c=camp(); local r,e=fn(c); if not r then notice(e or "No encounter."); return end draw() end
    run.controls.runStart=a(run.right,"Start",410,-375,83,function() changeEncounter(ST.startEncounter) end)
    run.controls.runNext=a(run.right,"Next",500,-375,83,function() changeEncounter(ST.nextTurn) end)
    run.controls.runEnd=a(run.right,"End",590,-375,83,function() changeEncounter(ST.endEncounter) end)
    run.controls.runMinus=a(run.right,"-1 HP",410,-406,83,function() changeEncounter(function(c) return ST.adjustHP(c,c.turn,-1) end) end)
    run.controls.runPlus=a(run.right,"+1 HP",500,-406,83,function() changeEncounter(function(c) return ST.adjustHP(c,c.turn,1) end) end)
    a(run.right,"Roster",590,-406,83,function() ST.navigate("Encounters") end)
    a(run.right,"Campaign progress",410,-447,263,function()
        if ST.blueprintUI then ST.blueprintUI.openCurrent(camp()) end
    end)
    a(run.right,"Journal update",410,-480,263,function() if ST.journalUI then ST.journalUI.openGM(camp()) end end)
    local runKey="npcs"; local keys={Cast="npcs",Checks="checks",Encounters="encounters",Objectives="objectives",Clues="clues",Handouts="handouts",Flags="flags"}
    local runRows={}; local runOffset=0; local runList={}
    local assetKinds={"Cast","Checks","Encounters","Objectives","Clues","Handouts","Flags"}
    local cueModal=modal(650,480,"NPC dialogue cue")
    local cueTitle=lab(cueModal,"",15,-40,"GameFontNormalLarge"); cueTitle:SetWidth(620)
    lab(cueModal,"Public dialogue",15,-71)
    local cuePublic=U.scrollBox(cueModal,15,-91,620,135,12000,true,false)
    lab(cueModal,"Private acting notes",15,-240)
    local cuePrivate=U.scrollBox(cueModal,15,-260,620,140,12000,true,false)
    local cueText
    a(cueModal,"Prepare dialogue",15,-423,310,function() if cueText then U.prepare(cueText,"NPC cue") end end)
    a(cueModal,"Close",335,-423,300,function() cueModal:Hide() end)
    cueModal:HookScript("OnHide",function() cueText=nil; txt(cuePublic,""); txt(cuePrivate,"") end)
    local function showItem(c,r)
        if runKey=="npcs" then
            local options={}
            if r.dialogue~="" then options[#options+1]={id="base",title="Default dialogue",cue={title="Default dialogue",dialogue=r.dialogue,notes=""}} end
            for i,cue in ipairs(ST.availableCues(c,r)) do options[#options+1]={id=i,title=cue.title,cue=cue} end
            if #options==0 then notice("No available dialogue. Edit Cast or add conversation topics under Cues."); return end
            local function openCue(p)
                U.showModal(cueModal)
                cueTitle:SetText(plain(r.title.." | "..p.cue.title)); txt(cuePublic,p.cue.dialogue)
                txt(cuePrivate,(r.notes or "").."\n"..(p.cue.notes or ""))
                cueText=r.title..": "..p.cue.dialogue
            end
            if #options==1 then openCue(options[1]) else choose(options,nil,openCue) end
        elseif runKey=="checks" then ST.openCheck(c,r)
        elseif runKey=="encounters" then
            local opts={{id="brief",title="Prepare public briefing"},{id="load",title="Load saved encounter roster"}}
            choose(opts,nil,function(o) if o.id=="brief" then U.prepare(r.briefing,"Encounter briefing") else ask("Replace idle roster with "..r.title.."? This will not start combat.",function() local ok,e=ST.loadEncounter(c,r.id); if ok then draw() else notice(e) end end) end end)
        elseif runKey=="handouts" then
            choose({{id="chat",title="Prepare public text"},{id="copy",title="Copy WQH1 player handout"}},nil,function(o) if o.id=="chat" then U.prepare(r.body,"Handout") else local data,e=ST.exportHandout(r); if data then U.showText(data,"Player handout only. Share deliberately.",false) else notice(e) end end end)
        else
            local k=runKey
            if k=="flags" then ST.navigate("Progress"); progressKey=k; pm:SetValue("Flags"); select(r.id,false); draw()
            else
                local m=modal(650,470,"Progress record")
                lab(m,plain(r.title.." | "..r.status),15,-40)
                lab(m,"Player-facing description",15,-68)
                U.scrollBox(m,15,-88,620,130,12000,true,false):SetText(r.description or r.text or "")
                lab(m,"Private notes",15,-231)
                U.scrollBox(m,15,-252,620,112,12000,true,false):SetText(r.notes or "")
                a(m,"Change state",15,-385,305,function()
                    local opts={} for _,v in ipairs(k=="objectives" and ST.objectiveStates or ST.clueStates) do opts[#opts+1]={id=v,title=v} end
                    choose(opts,nil,function(o) ST.setProgress(c,k,r.id,o.id); draw() end)
                end)
                a(m,"Prepare public description",330,-385,305,function() U.prepare(r.description or r.text,"Progress description") end)
                m:HookScript("OnHide",function() U.unregisterModal(m) end); U.showModal(m)
            end
        end
    end
    local function refreshRun()
        local c=camp(); if not c then return end
        runList=ST.contextAssets(c,runKey); runOffset=math.max(0,math.min(runOffset,math.floor((#runList-1)/6)*6))
        for i,b in ipairs(runRows) do local r=runList[runOffset+i]; b.entry=r
            if r then b:SetText(plain(ST.clean(r.title,32)..(r.status and " ["..r.status.."]" or ""))); b:Show() else b:Hide() end
        end
        U.enable(run.controls.runPrev,runOffset>0); U.enable(run.controls.runNextPage,runOffset+6<#runList)
        run.controls.runListInfo:SetText(#runList==0 and "No linked records yet" or (runOffset+1).." - "..math.min(runOffset+6,#runList).." of "..#runList)
    end
    local assetChooser
    assetChooser=a(run.right,"Assets: Cast",410,-64,263,function()
        local opts={}; for _,v in ipairs(assetKinds) do opts[#opts+1]={title=v,id=v} end
        choose(opts,nil,function(r) if r then assetChooser:SetText("Assets: "..r.title); runKey=keys[r.id]; runOffset=0; refreshRun() end end)
    end)
    for i=1,6 do runRows[i]=U.button(run.right,"",410,-96-(i-1)*31,263,function(self) if self.entry then showItem(camp(),self.entry) end end) end
    run.controls.runPrev=a(run.right,"<",410,-285,56,function() runOffset=math.max(0,runOffset-6); refreshRun() end)
    run.controls.runNextPage=a(run.right,">",617,-285,56,function() runOffset=runOffset+6; refreshRun() end)
    run.controls.runListInfo=lab(run.right,"",472,-291,"GameFontHighlightSmall"); run.controls.runListInfo:SetWidth(142)
    run.new:SetText("Module"); run.new:SetScript("OnClick",function()
        local c=camp(); if not c or not U.allow() then return end
        local opts={{id="",title="Current chapter"}} for _,r in ipairs(c.modules) do opts[#opts+1]=r end
        choose(opts,nil,function(r) ST.setRunModule(c,r.id); select(c.activeScene,false); draw() end)
    end)
    -- Journal of private state changes and notes.
    local timeline=P.Timeline; local timelineText=read(timeline,"",15,-60,658,355)
    local timelineTitle=lab(timeline.right,"",15,-16,"GameFontNormalLarge")
    timeline.new:SetText("Add note"); timeline.new:SetScript("OnClick",function()
        local m=modal(610,330,"Private timeline note"); local e=U.scrollBox(m,15,-52,580,220,12000,false,true)
        a(m,"Save note",15,-288,580,function() local r=ST.timeline(camp(),"Note",e:GetText()); if r then m:Hide(); select(r.id,false); draw() end end)
        m:HookScript("OnHide",function() e:ClearFocus(); U.unregisterModal(m) end); U.showModal(m)
    end)
    -- Optional standalone Player. No GM records are displayed or required.
    local player=P.Player; local playerMode="Quick play"; local playerForms={}
    local playerTabs={}; local playerSelections={}
    local followKey,readinessKey
    local function setPlayerMode(v,blank)
        if not U.allow() then return false end
        if U.view()~="Player" and not ST.navigate("Player") then return false end
        if playerMode==v and not blank then return true end
        playerMode=v; followKey=nil
        local id=not blank and playerSelections[v] or nil
        if not blank and v=="Optional sheets" and ST.db.player.trpAuto then
            local info=ST.trpCurrent(true); local linked=ST.trpLinked(info)
            if info and info.id then id=linked and linked.id; blank=not linked; followKey=info.id end
        end
        select(id,blank==true); draw()
        return true
    end
    function ST.playerPage() return playerMode end
    function ST.openPlayerTab(v) if playerTabs[v] then return setPlayerMode(v) end return false end
    for i,v in ipairs({"Quick play","Optional sheets","Handout inbox","Readiness"}) do
        local mode=v
        playerTabs[v]=a(U.playerNav,v,0,-(i-1)*32,126,function() ST.lastNavClick=mode; ST.openPlayerTab(mode) end);ST.bookmark(playerTabs[v])
    end
    local playerRecord=lab(player.right,"",15,-13,"GameFontHighlightSmall"); playerRecord:SetWidth(310)
    local playerRecords=a(player.right,"Saved notes",337,-10,205,function()
        if not U.allow() then return end
        local p=ST.db.player
        local list=playerMode=="Quick play" and p.journal or playerMode=="Optional sheets" and p.sheets or p.handouts
        if #list==0 then notice("Nothing saved here yet."); return end
        choose(list,nil,function(r) if r then select(r.id,false); draw() end end)
    end)
    local playerNew=a(player.right,"+ New",552,-10,121,function()
        if U.allow() then select(nil,true); draw(); notice("New blank record. Save whenever you are ready.") end
    end)
    local quick=subform(player,{{"text","Personal notes or manual result (optional)",15,-191,658,170,12000}})
    playerForms["Quick play"]=quick
    local dice=U.box(quick.right,20,-29,205,25,100,false); txt(dice,"1d20")
    local playerRoll=modeButton(quick.right,{"Normal","Advantage","Disadvantage"},240,-29,200)
    lab(quick.right,"Play your way. Dice and character sheets are always optional.",15,-7,"GameFontHighlightSmall")
    local rollBody=read(quick,"",15,-72,658,65); player.fields[#player.fields+1]=rollBody
    local lastPlayerRoll
    local saveRoll,sendRoll
    a(quick.right,"Roll locally",460,-29,213,function()
        local r,e=ST.roll(dice:GetText(),playerRoll.value,""); if not r then notice(e); return end
        lastPlayerRoll=r; txt(rollBody,r.text)
        U.enable(saveRoll,true); U.enable(sendRoll,true)
        notice("Local result only. Your personal note has not changed.")
    end)
    saveRoll=a(quick.right,"Save roll as new note",15,-147,322,function()
        if not lastPlayerRoll or not U.allow() then return end
        local r,e=ST.playerNote(lastPlayerRoll.text); if not r then notice(e); return end
        select(r.id,false); draw(); notice("Roll saved as a new personal note.")
    end)
    sendRoll=a(quick.right,"Prepare roll for chat",350,-147,323,function()
        if lastPlayerRoll then U.prepare(lastPlayerRoll.text,"Local dice result") end
    end)
    if ST.openRPComposer then a(quick.right,"Roleplay composer",15,-468,225,function() return SlashCmdList.STORYTELLERSTOOLKIT("compose") end) end
    a(quick.right,"Save personal note",15,-390,225,function()
        local r,e=ST.playerNote(quick.form.text:GetText(),not isNew() and selected() or nil)
        if r then select(r.id,false); draw(); notice("Personal note saved.") else notice(e) end
    end)
    a(quick.right,"Prepare text for chat",250,-390,225,function()
        U.prepare(quick.form.text:GetText(),"Player-selected text (review before sharing)")
    end)
    local deleteNote=a(quick.right,"Delete note",485,-390,188,function()
        local list=ST.db.player.journal; local r=current(list)
        del(list,r,function(x) local _,i=ST.find(list,x.id); table.remove(list,i) end)
    end)
    lab(quick.right,"Notes stay local unless you deliberately prepare text for chat.",15,-433,"GameFontHighlightSmall")
    lab(quick.right,"New to roleplay? Start with conversation. No setup is required.",15,-454,"GameFontHighlightSmall")
    local sheet=subform(player,{{"title","Character / profile name",15,-9,658,nil,100},{"concept","Concept (optional)",15,-59,658,nil,300},{"notes","Personal notes",15,-112,322,115,12000},{"abilities","Attributes / abilities (free text)",350,-112,323,115,12000},{"inventory","Inventory / belongings",15,-255,322,100,12000},{"conditions","Conditions / clocks / resources",350,-255,323,100,12000}})
    playerForms["Optional sheets"]=sheet
    lab(sheet.right,"My adventures > Open adventure journal: optionally add discoveries, rewards and skills here.",15,-389,"GameFontHighlightSmall")
    a(sheet.right,"Save optional sheet",15,-407,250,function()
        local id=not isNew() and selected() or nil; local wasShared=id and ST.db.player.readyShare and ST.db.player.readySheet==id; local r,e=ST.saveSheet(raw(sheet),id)
        if r and wasShared then saveResult(r,e); notice("Sheet updated; review Readiness to enable sharing again.")
        else saveResult(r,e) end
    end)
    local deleteSheet=a(sheet.right,"Delete",480,-407,193,function() local list=ST.db.player.sheets; del(list,current(list),function(r) ST.trpUnlinkSheet(r.id); local _,i=ST.find(list,r.id); table.remove(list,i) end) end)
    -- Portable sheet tools, deliberately separate from GM campaign backup.
    local sheetTransfer=modal(650,320,"Character sheet transfers")
    local sheetTransferInfo=lab(sheetTransfer,"",15,-42,"GameFontHighlight"); sheetTransferInfo:SetWidth(620)
    local backupModal=modal(730,522,"Private backup: all character sheets")
    local backupInfo=lab(backupModal,"",16,-43,"GameFontHighlight"); backupInfo:SetWidth(698)
    local backupBox=U.scrollBox(backupModal,16,-88,698,352,ST.backupLimit,false,false)
    local backupPages,backupPage
    local previousPage,nextPage
    local function renderBackup()
        if not backupPages then return end
        backupInfo:SetText("PRIVATE | Page "..backupPage.." / "..#backupPages.." | Copy the COMPLETE text. Keep every page separately.")
        txt(backupBox,backupPages[backupPage]); U.enable(previousPage,backupPage>1); U.enable(nextPage,backupPage<#backupPages)
    end
    previousPage=a(backupModal,"Previous page",16,-452,160,function() if backupPages and backupPage>1 then backupPage=backupPage-1; renderBackup() end end)
    nextPage=a(backupModal,"Next page",186,-452,160,function() if backupPages and backupPage<#backupPages then backupPage=backupPage+1; renderBackup() end end)
    a(backupModal,"Select all",356,-452,160,function() backupBox:SetFocus(); backupBox:HighlightText() end)
    a(backupModal,"Close",526,-452,188,function() backupModal:Hide() end)
    lab(backupModal,"Store privately. Contains every saved sheet, including personal notes. No chat is sent.",16,-490,"GameFontHighlightSmall")
    backupModal:HookScript("OnHide",function() backupBox:ClearFocus(); backupBox:SetText(""); backupPages=nil; backupPage=nil end)
    local function exportSelected(private)
        local r=current(ST.db.player.sheets)
        local data,e=ST.exportSheet(r,private)
        if not data then notice(e); return end
        U.showText(data,private and "PRIVATE SHEET | Includes personal notes. Copy all into a private local file." or "SHAREABLE SHEET | Personal notes excluded. Review the other fields before sharing.",false)
    end
    local privateButton=a(sheetTransfer,"Export private sheet",15,-92,305,function() exportSelected(true) end)
    local publicButton=a(sheetTransfer,"Export shareable sheet",330,-92,305,function() exportSelected(false) end)
    local backupButton=a(sheetTransfer,"Backup all sheets",15,-142,620,function()
        local pages,e=ST.backupSheets(); if not pages then notice(e); return end
        U.showModal(backupModal); backupPages=pages; backupPage=1; renderBackup()
    end)
    a(sheetTransfer,"Import / restore sheets",15,-192,620,function()
        U.showText("","Paste one complete WQS1 sheet or WQB1 backup page. Preview before importing. New copies; no overwrites.", "sheet")
    end)
    lab(sheetTransfer,"Shareable copies exclude personal notes. Backups are private, including notes.",15,-234,"GameFontHighlightSmall")
    lab(sheetTransfer,"Imported sheets are NOT automatically shared via Ready Check.",15,-255,"GameFontHighlightSmall")
    a(sheetTransfer,"Close",430,-278,205,function() sheetTransfer:Hide() end)
    a(sheet.right,"Sheet transfers",275,-407,195,function()
        if not U.allow() then return end
        local r=current(ST.db.player.sheets)
        sheetTransferInfo:SetText(r and ("Selected: "..plain(r.title)) or "No selected sheet. You can still import or restore.")
        U.enable(privateButton,r~=nil); U.enable(publicButton,r~=nil); U.enable(backupButton,#ST.db.player.sheets>0)
        U.showModal(sheetTransfer)
    end)
    -- Optional TRP3 import and local profile association.
    local autoButton
    local linkLabel=lab(sheet.right,"",15,-475,"GameFontHighlightSmall"); linkLabel:SetWidth(658)
    local trpPreview=modal(680,495,"Preview a new sheet from RP profile")
    local trpPreviewInfo=lab(trpPreview,"",15,-43,"GameFontHighlightSmall"); trpPreviewInfo:SetWidth(644)
    local trpPreviewContent=U.scrollBox(trpPreview,15,-86,650,329,16000,true,false)
    local draftInfo,draftSheet
    a(trpPreview,"Create sheet",15,-440,320,function()
        if not draftInfo then return end
        local r,e=ST.trpCreateSheet(draftInfo,draftSheet); if not r then notice(e); return end
        trpPreview:Hide(); saveResult(r,e); notice("Sheet created locally. No ready sharing enabled.")
    end)
    a(trpPreview,"Cancel",345,-440,320,function() trpPreview:Hide() end)
    trpPreview:HookScript("OnHide",function() draftInfo=nil; draftSheet=nil; trpPreviewContent:ClearFocus(); txt(trpPreviewContent,"") end)
    local createTRP=a(sheet.right,"Create from RP profile",15,-443,210,function()
        if not U.allow() then return end
        local info=ST.trpCurrent(); local draft,e=ST.trpDraft(info)
        if not draft then notice(e); return end
        local r=ST.trpLinked(info)
        if r then select(r.id,false); draw(); notice("Opened the sheet linked to this TRP3 profile."); return end
        U.showModal(trpPreview); draftInfo=info; draftSheet=draft
        trpPreviewInfo:SetText(info.id and "A named profile will be linked locally. No data will be shared." or ((info.provider or "RP profile")..": local identity snapshot, no permanent provider link."))
        txt(trpPreviewContent,draft.title.."\n"..draft.concept.."\n\n"..draft.identity.."\n\nMechanics, inventory, conditions and personal notes stay blank.")
    end)
    local identityModal=modal(680,500,"Sheet identity and TRP3 profile")
    local identityInfo=lab(identityModal,"",16,-43,"GameFontHighlightSmall"); identityInfo:SetWidth(648)
    lab(identityModal,"Identity (optional, included in portable sheet exports)",16,-86,"GameFontHighlightSmall")
    local identityBox=U.scrollBox(identityModal,16,-105,648,215,12000,false,true)
    lab(identityModal,"Icon name or file ID (optional)",16,-332,"GameFontHighlightSmall")
    local iconBox=U.box(identityModal,16,-352,648,25,128,false)
    local identityID,identityProfile
    local linkButton,unlinkButton
    a(identityModal,"Save identity",16,-395,200,function()
        local r=ST.find(ST.db.player.sheets,identityID); if not r then return end
        local icon=ST.sheetIcon(iconBox:GetText())
        if iconBox:GetText()~="" and icon=="" then notice("Use a WoW icon name or file ID."); return end
        r.identity=ST.clean(identityBox:GetText(),12000); r.icon=icon
        if ST.db.player.readySheet==r.id then ST.setReadySheet(nil,false) end
        identityModal:Hide(); draw(); notice("Identity saved locally. Review Readiness before enabling sharing.")
    end)
    linkButton=a(identityModal,"Link active profile",226,-395,220,function()
        local id,profile=identityID,identityProfile
        if not id or not profile then return end
        ask("Link this sheet to the active TRP3 profile? Existing links to either will be replaced. Unsaved identity edits will be discarded.",function()
            local ok,e=ST.trpLinkSheet(id,profile); draw(); notice(ok and "Profile linked locally. Sharing remains private." or e)
        end)
    end)
    unlinkButton=a(identityModal,"Unlink sheet",456,-395,208,function()
        local id=identityID; if not id then return end
        ask("Remove this local profile link? Unsaved identity edits will be discarded.",function() ST.trpUnlinkSheet(id); draw(); notice("Profile link removed.") end)
    end)
    a(identityModal,"Close without saving",16,-445,648,function() identityModal:Hide() end)
    identityModal:HookScript("OnHide",function() identityBox:ClearFocus(); iconBox:ClearFocus(); identityID=nil; identityProfile=nil end)
    local profileButton=a(sheet.right,"Profile / identity",235,-443,210,function()
        if not U.allow() then return end
        local r=current(ST.db.player.sheets); if not r then notice("Save or select an optional sheet first."); return end
        local info=ST.trpCurrent(true); local link=ST.trpSheetProfile(r.id)
        U.showModal(identityModal); identityID=r.id; identityProfile=info and info.id
        identityInfo:SetText(plain("Active: "..(info and (info.profileName~="" and info.profileName or info.name) or "TRP3 unavailable").." | "..(link and (identityProfile==link and "Linked to active profile" or "Linked to another profile") or "Not linked")))
        txt(identityBox,r.identity); txt(iconBox,r.icon)
        U.enable(linkButton,identityProfile~=nil and link~=identityProfile); U.enable(unlinkButton,link~=nil)
    end)
    autoButton=a(sheet.right,"Auto-follow: Off",455,-443,218,function()
        if not U.allow() then return end
        local p=ST.db.player; p.trpAuto=not p.trpAuto; followKey=nil
        if p.trpAuto then
            local info=ST.trpCurrent(true); local r=ST.trpLinked(info); followKey=info and info.id or false
            if r then select(r.id,false) elseif info and info.id then select(nil,true) end
        end
        draw(); notice(p.trpAuto and "Auto-follow selects linked sheets only. It never grants sharing permission." or "Auto-follow disabled.")
    end)
    -- Poll only while the sheet workspace is visible and safe to repaint; never drop a draft.
    function ST.trpPollUI()
        if not ST.db or U.view()~="Player" or not U.visible() then followKey=nil; readinessKey=nil; return end
        if not U.autoAllowed() then return end
        if playerMode=="Readiness" then
            local shared=ST.trpReadySheet()
            local key=shared and shared.id or (ST.db.player.readyShare and "paused" or "off")
            if readinessKey~=key then readinessKey=key; draw() end
            return
        end
        if playerMode~="Optional sheets" then followKey=nil; return end
        local info=ST.trpCurrent(true); local key=info and (info.id or "default") or false
        if followKey==key then return end
        followKey=key
        if ST.db.player.trpAuto then
            local r=ST.trpLinked(info)
            if r then select(r.id,false)
            elseif info and info.id then select(nil,true); notice("The active TRP3 profile has no linked sheet. Create one or link a saved sheet.") end
        end
        draw()
    end
    local pollFrame=CreateFrame("Frame"); local pollElapsed=0
    pollFrame:SetScript("OnUpdate",function(_,dt) pollElapsed=pollElapsed+dt; if pollElapsed>=1 then pollElapsed=0; ST.trpPollUI(); if ST.readyRefreshUI then ST.readyRefreshUI() end end end)
    local inbox=subform(player,{})
    playerForms["Handout inbox"]=inbox
    local handTitle=lab(inbox.right,"",15,-10,"GameFontNormalLarge"); handTitle:SetWidth(650); local handBody=read(inbox,"",15,-49,658,280)
    player.fields[#player.fields+1]=handBody
    -- Reuse these dialogs: WoW frames cannot be destroyed mid-session.
    local handImport=modal(670,490,"Paste a player handout")
    local handInput=U.scrollBox(handImport,15,-55,640,330,80000,false,true)
    local handPreview=modal(670,490,"Accept or decline handout")
    local handPreviewTitle=lab(handPreview,"",15,-42); handPreviewTitle:SetWidth(640)
    local handPreviewBody=U.scrollBox(handPreview,15,-72,640,315,12000,true,false)
    local pendingHandout
    a(handImport,"Preview",15,-407,310,function()
        local input=handInput:GetText(); local r,err=ST.inspectHandout(input); if not r then notice(err); return end
        U.showModal(handPreview); pendingHandout=input
        handPreviewTitle:SetText(plain(r.title.." ("..r.kind..")")); txt(handPreviewBody,r.body)
    end)
    a(handImport,"Cancel",345,-407,310,function() handImport:Hide() end)
    a(handPreview,"Decline",15,-411,305,function() handPreview:Hide(); notice("Handout declined.") end)
    a(handPreview,"Accept",340,-411,315,function()
        if not pendingHandout then return end
        local saved,e=ST.acceptHandout(pendingHandout); if not saved then notice(e); return end
        handPreview:Hide(); select(saved.id,false); draw(); notice("Handout accepted.")
    end)
    handImport:HookScript("OnHide",function() txt(handInput,"") end)
    handPreview:HookScript("OnHide",function() pendingHandout=nil; txt(handPreviewBody,""); handPreviewTitle:SetText("") end)
    a(inbox.right,"Import handout",15,-354,275,function() if U.allow() then U.showModal(handImport); txt(handInput,"") end end)
    local deleteHandout=a(inbox.right,"Delete handout",355,-354,318,function() local list=ST.db.player.handouts; del(list,current(list),function(r) local _,i=ST.find(list,r.id); table.remove(list,i) end) end)
    if ST.buildWorkshopUI then a(inbox.right,"Review direct offers",15,-392,275,function() return SlashCmdList.STORYTELLERSTOOLKIT("offers") end) end
    local readiness=subform(player,{})
    playerForms.Readiness=readiness
    local statusText=lab(readiness.right,"",15,-12,"GameFontNormalLarge"); statusText:SetWidth(650)
    local readyPreview=read(readiness,"",15,-93,658,233); player.fields[#player.fields+1]=readyPreview
    lab(readiness.right,"Only the selected sheet's bounded public fields. Personal notes are never shared.",15,-70,"GameFontHighlightSmall")
    local approval=modal(660,475,"Approve GM-facing sheet")
    lab(approval,"Preview the data that will be sent to a group member or mutual target on a check.",15,-43,"GameFontHighlightSmall")
    local approvalPreview=U.scrollBox(approval,15,-67,630,318,12000,true,false)
    local approvalID
    a(approval,"Cancel",15,-409,305,function() approval:Hide() end)
    a(approval,"Enable ready sharing",335,-409,310,function()
        if not approvalID then return end
        local ok,e=ST.setReadySheet(approvalID,true); if not ok then notice(e); return end
        approval:Hide(); draw(); notice("Opted in. Only responds to a deliberate ready check.")
    end)
    approval:HookScript("OnHide",function() approvalID=nil; txt(approvalPreview,"") end)
    local enableSharing=a(readiness.right,"Choose and enable sharing",15,-345,315,function()
        local p=ST.db.player
        if #p.sheets==0 then notice("Optional sheets has no saved profile. Share nothing or create one if you want."); return end
        choose(p.sheets,nil,function(r)
            local eligible,e=ST.trpCanShareSheet(r.id); if not eligible then notice(e); return end
            U.showModal(approval); approvalID=r.id; txt(approvalPreview,ST.readyText(ST.readyProjection(r)))
        end)
    end)
    local disableSharing=a(readiness.right,"Disable sheet sharing",345,-345,328,function() ST.setReadySheet(nil,false); draw(); notice("Sheet details are now private.") end)
    local responseButton=a(readiness.right,"Toggle status responses",15,-382,658,function()
        local p=ST.db.player; p.readyStatus=not p.readyStatus
        if not p.readyStatus then ST.ready.queue={} end
        draw()
    end)
    lab(readiness.right,"No sheet is needed. Silence means unknown, not a failed ready check.",15,-420,"GameFontHighlightSmall")
    local readinessTRP=a(readiness.right,"RP profile integration: On",15,-444,322,function()
        ST.db.settings.trp3=not ST.db.settings.trp3; ST.ready.queue={}; followKey=nil; draw()
        notice(ST.db.settings.trp3 and "Optional RP profile integration enabled." or "RP profile integration disabled. Manual sheets still work.")
    end)
    -- Independent popup, separate from the main modal stack so it cannot discard a GM draft.
    if StaticPopupDialogs then
        StaticPopupDialogs.WQ_OPTIONAL_SHEET={
            text="%s asked if you would like to prepare an optional character sheet. You can decline and still roleplay.",
            button1="Open Player",button2="Decline",timeout=30,whileDead=true,hideOnEscape=true,
            OnAccept=function(_,data)
                if not data then return end
                if not ST.readyPromptReply(data.sender,data.token,true) then ST.print("Request expired or unavailable. You can still prepare a sheet privately.") end
                if U.autoAllowed() and setPlayerMode("Optional sheets",true) then if not U.visible() then ST.toggle() end
                else ST.print("Save your current draft first, then /quill player > Optional sheets.") end
            end,
            OnCancel=function(_,data) if data then ST.readyPromptReply(data.sender,data.token,false) end end
        }
    end
    function ST.onReadyPrompt(sender,token)
        local data={sender=sender,token=token}
        if StaticPopup_Show then
            if StaticPopup_Visible and StaticPopup_Visible("WQ_OPTIONAL_SHEET") then ST.readyPromptReply(sender,token,false); return end
            local ok,w=pcall(StaticPopup_Show,"WQ_OPTIONAL_SHEET",plain(sender),nil,data)
            if ok and w then return end
        end
        ST.print(sender.." asked you to prepare an OPTIONAL sheet. /quill player > Optional sheets. You may ignore this.")
    end
    -- DM Ready Check, independent from the active adventure/encounter.
    local ready=P["Ready check"]
    local info=lab(ready.right,"",15,-45,"GameFontNormalLarge"); info:SetWidth(650)
    local readyBody=read(ready,"",15,-87,658,306)
    a(ready.right,"Check target",15,-10,205,function() local ok,e=ST.readyCheck("Target"); if not ok then notice(e) end end)
    a(ready.right,"Check party / raid",230,-10,225,function() local ok,e=ST.readyCheck("Group"); if not ok then notice(e) end end)
    a(ready.right,"Refresh view",465,-10,208,draw)
    local promptButton=a(ready.right,"Request optional sheet",15,-414,320,function()
        local r=current(ST.ready.rows); if not r then return end
        ask("Ask "..r.title.." if they would like to make an OPTIONAL character sheet?",function() local ok,e=ST.readyPromptSheet(r.id); if not ok then notice(e) end end)
    end)
    local readyCard=a(ready.right,"Character card",345,-414,328,function()
        local r=current(ST.ready.rows); if r then ST.navigate("Character cards",r.id) end
    end)
    lab(ready.right,"Group or mutual target. No reply = unknown; sheets are never required.",15,-467,"GameFontHighlightSmall")
    ready.new:Hide()
    -- Character cards combine game identity, cached public TRP3 data, and opted-in ready results.
    local cards=P["Character cards"]; cards.new:Hide()
    local cardIcon=cards.right:CreateTexture(nil,"ARTWORK"); cardIcon:SetSize(40,40); cardIcon:SetPoint("TOPLEFT",15,-15)
    local cardTitle=lab(cards.right,"",66,-20,"GameFontNormalLarge"); cardTitle:SetWidth(428)
    local cardBody=read(cards,"",15,-69,658,342)
    a(cards.right,"Refresh cards",505,-15,168,draw)
    local function chosenCard() return current(ST.characterCards(camp())) end
    local openProfile=a(cards.right,"View TRP3 profile",15,-430,210,function()
        local r=chosenCard(); if not r then return end
        local ok,e=ST.trpOpenProfile(r.gameName); if not ok then notice(e) end
    end)
    local viewSheet=a(cards.right,"View shared sheet",235,-430,210,function()
        local r=chosenCard(); if r and r.ready and r.ready.sheet then U.showText(ST.readyText(r.ready.sheet),"Last explicitly approved ready-check response; may be out of date.",false) end
    end)
    local cardNoteModal=modal(680,510,"Private campaign character notes")
    local noteHeading=lab(cardNoteModal,"",15,-43,"GameFontHighlightSmall"); noteHeading:SetWidth(650)
    local noteHistory=U.scrollBox(cardNoteModal,15,-69,650,170,12000,true,false)
    lab(cardNoteModal,"Add a new private note",15,-254,"GameFontHighlightSmall")
    local noteInput=U.scrollBox(cardNoteModal,15,-276,650,157,11700,false,true)
    local noteCampaign,noteCard
    a(cardNoteModal,"Save private note",15,-455,320,function()
        local r,e=ST.cardNote(noteCampaign,noteCard,noteInput:GetText()); if not r then notice(e); return end
        cardNoteModal:Hide(); draw(); notice("Saved to the private campaign recap.")
    end)
    a(cardNoteModal,"Close",345,-455,320,function() cardNoteModal:Hide() end)
    cardNoteModal:HookScript("OnHide",function() noteInput:ClearFocus(); noteHistory:ClearFocus(); txt(noteInput,""); txt(noteHistory,""); noteCampaign=nil; noteCard=nil end)
    local privateNotes=a(cards.right,"Private notes",455,-430,218,function()
        local c,r=camp(),chosenCard(); if not c or not r then notice("Select a campaign and a character card first."); return end
        U.showModal(cardNoteModal); noteCampaign=c; noteCard=r
        noteHeading:SetText(plain(r.title.." | Only visible in your private campaign recap"))
        txt(noteHistory,ST.cardNotes(c,r)); txt(noteInput,"")
    end)
    lab(cards.right,"Cached details only. No profile requests or automatic sharing.",15,-472,"GameFontHighlightSmall")
    local pendingReadyRefresh=false
    function ST.readyRefreshUI()
        if pendingReadyRefresh and (U.view()=="Ready check" or U.view()=="Character cards") and U.visible() and U.autoAllowed() then
            pendingReadyRefresh=false; draw()
        end
    end
    function ST.readyChanged()
        pendingReadyRefresh=true; ST.readyRefreshUI()
    end
    -- Local improvisation and explicitly permitted Campfire Tales hooks.
    local tools=P.Tools; local generator=modeButton(tools.right,ST.generatorKinds,15,-12,240)
    local generated=U.scrollBox(tools.right,15,-51,658,149,12000,false,true); tools.fields[#tools.fields+1]=generated
    a(tools.right,"Generate",270,-12,190,function() txt(generated,assert(ST.generate(generator.value))) end)
    a(tools.right,"Prepare public text",15,-217,210,function() U.prepare(generated:GetText(),"Improvised text") end)
    a(tools.right,"Save as scene",235,-217,210,function() local c=camp(); local t=ST.clean(generated:GetText(),12000); if t~="" then local r,e=ST.upsert(c,"scene",{title="Improvised "..generator.value,narration=t}); if r then ST.navigate("Scenes",r.id) else notice(e) end end end)
    a(tools.right,"Save as NPC",455,-217,218,function() local c=camp(); local t=ST.clean(generated:GetText(),12000); if t~="" then local r,e=ST.upsert(c,"npc",{title=ST.clean(t,70),description=t}); if r then ST.navigate("Cast",r.id) else notice(e) end end end)
    lab(tools.right,"OPTIONAL CAMPFIRE TALES BRIDGE",15,-279,"GameFontNormalLarge")
    local hookStatus=lab(tools.right,"",15,-310,"GameFontHighlightSmall"); hookStatus:SetWidth(658)
    a(tools.right,"Create quest from CFT",15,-344,315,function()
        if ST.questUI and ST.navigate("Quests") then ST.questUI.fromCampfire() end
    end)
    a(tools.right,"Adapt hook as scene",15,-375,315,function()
        local c=camp(); local hooks=ST.campfireHooks()
        if #hooks==0 then notice("No eligible Campfire Tales entries found."); return end
        choose(hooks,nil,function(r) ask("Create a GM-only adaptation draft from "..r.title.."? Credit: "..r.author,function()
            local s,e=ST.upsert(c,"scene",{title=ST.clean(r.title,100),notes="Adaptation hook (Campfire Tales; credit: "..r.author..", "..r.permission..")\n"..r.body}); if s then ST.navigate("Scenes",s.id) else notice(e) end end) end)
    end)
    a(tools.right,"Export public recap to CFT",345,-344,328,function()
        local c=camp(); local m=modal(610,220,"Campfire Tales public recap")
        lab(m,"Tale title (optional)",15,-45); local title=U.box(m,20,-63,570,25,100,false)
        lab(m,"Author credit (optional)",15,-100); local author=U.box(m,20,-118,570,25,100,false)
        a(m,"Prepare CFT backup",15,-170,580,function() local data,e=ST.campfireRecap(c,title:GetText(),author:GetText()); if data then m:Hide(); U.showText(data,"PUBLIC session recap only. Paste into Campfire Tales backup import; review first.",false) else notice(e) end end)
        m:HookScript("OnHide",function() title:ClearFocus(); author:ClearFocus(); U.unregisterModal(m) end); U.showModal(m)
    end)
    lab(tools.right,"Public, Retelling, Anonymous hooks only. No private notes or source trail.",15,-408,"GameFontHighlightSmall")
    lab(tools.right,"No automatic chat, transfer, or Campfire Tales database changes.",15,-434,"GameFontHighlightSmall")
    ST.extendedUI=ST.buildExtendedUI(U,tools)
    tools.new:Hide()
    local D={}
    function D.list(view,c)
        if view=="Ready check" then return ST.ready.rows end
        if view=="Character cards" then return ST.characterCards(c) end
        if view=="Player" then local p=ST.db.player; return playerMode=="Quick play" and p.journal or playerMode=="Optional sheets" and p.sheets or playerMode=="Handout inbox" and p.handouts or {} end
        if not c then return {} end
        ST.migrateContent(c)
        if view=="Run" then return ST.runScenes(c) elseif view=="Scene setup" then return c.scenes elseif view=="Cues" then return c.npcs elseif view=="Progress" then return c[progressKey] elseif view=="Rulesets" then return c.rulesets elseif view=="Check setup" then return c.checks elseif view=="Handouts" then return c.handouts elseif view=="Timeline" then local out={} for i=#c.timeline,1,-1 do out[#out+1]=c.timeline[i] end return out elseif view=="Tools" then return {} end
    end
    function D.row(view,r)
        if view=="Ready check" then return ST.clean(r.title,20).." ["..r.status.."]" end
        if view=="Character cards" then return ST.clean(r.title,27).." ["..(r.rp and r.rp.status or "?").."]" end
        if view=="Timeline" then return "S"..r.session.." "..ST.clean(r.category..": "..r.text,39) end
        return ST.clean((r.status and "["..r.status.."] " or "")..(r.title or ""),43)
    end
    -- Split the renderers by page to stay below Lua 5.1 closure upvalue limits.
    D.drawers={}
    D.drawers["Scene setup"]=function(c,p,r,list)
        sd=r and ST.deepCopy(r) or nil; fill(setup,sd); for _,b in ipairs({"A","B"}) do flagButtons[b]:SetText(b..": "..plain(nameOf(c,"flags",sd and sd["flag"..b]))) end for _,k in ipairs(ST.sceneRefs) do linkButtons[k]:SetText(k.." ("..#(sd and sd[k] or {})..")") end
    end
    D.drawers["Cues"]=function(c,p,r,list)
        drawCue(r,r and #r.cues>0 and 1 or nil)
    end
    D.drawers["Progress"]=function(c,p,r,list)
        for k,f in pairs(forms) do if k==progressKey then f.right:Show(); fill(f,r); if f.initial then f.initial:SetValue(r and r.initial or (k=="objectives" and "Pending" or "Hidden")); f.status:SetValue(r and r.status or f.initial.value) end else f.right:Hide() end end
    end
    D.drawers["Handouts"]=function(c,p,r,list)
        fill(h,r or {kind="Letter"})
    end
    D.drawers["Rulesets"]=function(c,p,r,list)
        fillRule(rules,r)
    end
    D.drawers["Check setup"]=function(c,p,r,list)
        local default=not r and ST.find(c.rulesets,c.activeRuleset); local v=r or (default and ST.deepCopy(default)); if default then v.title="" end; checkRule=r and r.ruleset or default and default.id or ""; fillRule(checks,v)
    end
    D.drawers["Timeline"]=function(c,p,r,list)
        timelineTitle:SetText(r and ("Session "..r.session.." | "..plain(r.category)) or "Private timeline"); txt(timelineText,r and r.text)
    end
    D.drawers["Run"]=function(c,p,r,list)
        r=ST.find(list,c.activeScene)
            select(r and r.id or nil,false)
            runTitle:SetText(r and plain(r.title) or "No scenes. Prepare one first.")
            moduleLabel:SetText(plain(c.activeModule~="" and ("Module: "..ST.clean(nameOf(c,"modules",c.activeModule),43)) or ("Chapter: "..ST.clean((ST.chapter(c,c.activeChapter) or {}).title,43))))
            txt(runPublic,r and r.narration or "No scenes yet. Prepare > Scenes to add one, or load the tutorial from Campaigns."); txt(runNotes,r and r.notes or "Private notes appear here during the story.")
            goal:SetText(r and plain(ST.clean("Goal: "..r.goal.." | Reward: "..r.reward,145)) or "")
            for _,b in ipairs({"A","B"}) do local btn=b=="A" and ba or bb; local allowed=r and r["next"..b]~="" and ST.branchAllowed(c,r,b); btn:SetText(r and plain(b..": "..(r["label"..b]~="" and r["label"..b] or nameOf(c,"scenes",r["next"..b]))..(allowed and "" or " (locked / none)")) or b); U.enable(btn,allowed) end
            U.enable(run.controls.runNarration,r and r.narration~=""); U.enable(run.controls.runSetup,r~=nil); U.enable(run.controls.runStart,not c.started and #c.actors>0); U.enable(run.controls.runNext,c.started); U.enable(run.controls.runEnd,c.started)
            local turn=ST.record(c,"actor",c.turn); U.enable(run.controls.runMinus,c.started and turn and turn.hp>0); U.enable(run.controls.runPlus,c.started and turn and turn.hp<turn.maxHP); encounterInfo:SetText(c.started and ("Round "..c.round.." | "..plain(turn and turn.title).." "..(turn and turn.hp.."/"..turn.maxHP or "")) or "Optional encounter: idle"); refreshRun()
    end
    D.drawers["Ready check"]=function(c,p,r,list)
        p.heading:SetText("READY RESPONSES")
            info:SetText(r and plain(r.title.." | "..r.status) or "Check a target or your party / raid")
            txt(readyBody,r and r.sheet and ST.readyText(r.sheet) or r and ("Status: "..r.status.."\n\nNo private player notes or campaign data are transferred.") or "A reply confirms a compatible addon. No reply may mean no addon, messaging restrictions, opt-out or an unavailable player.")
            U.enable(promptButton,r and r.status=="No sheet" and not r.prompted and ST.ready.expires and ST.now()<=ST.ready.expires)
            U.enable(readyCard,r~=nil)
    end
    D.drawers["Character cards"]=function(c,p,r,list)
        p.heading:SetText("CHARACTER CARDS")
            cardTitle:SetText(r and plain(r.title) or "No characters yet")
            local icon=r and r.rp and r.rp.icon or ""
            cardIcon:SetTexture(icon~="" and (tonumber(icon) or (icon:find("\\",1,true) and icon or "Interface\\Icons\\"..icon)) or "Interface\\Icons\\INV_Misc_Book_09")
            txt(cardBody,ST.cardText(r)); U.enable(openProfile,r and r.rp and r.rp.id~=nil)
            U.enable(viewSheet,r and r.ready and r.ready.sheet~=nil); U.enable(privateNotes,c~=nil and r~=nil)
    end
    D.drawers["Player"]=function(c,p,r,list)
        playerSelections[playerMode]=r and r.id or nil
            for name,b in pairs(playerTabs) do if name==playerMode then b:LockHighlight() else b:UnlockHighlight() end end
            local item=playerMode=="Quick play" and "notes" or playerMode=="Optional sheets" and "sheets" or "handouts"
            playerRecord:SetText(plain(playerMode=="Readiness" and "Your privacy and sharing preferences" or r and ("Selected: "..ST.clean(r.title,42)) or (playerMode=="Handout inbox" and "No handout selected" or "New unsaved "..(playerMode=="Quick play" and "note" or "sheet"))))
            playerRecords:SetText("Saved "..item.." ("..#list..")")
            U.enable(playerRecords,#list>0)
            if playerMode=="Readiness" then playerRecords:Hide(); playerNew:Hide()
            else playerRecords:Show(); if playerMode=="Handout inbox" then playerNew:Hide() else playerNew:Show() end end
            for k,v in pairs(playerForms) do if k==playerMode then v.right:Show() else v.right:Hide() end end
            if playerMode=="Quick play" then
                fill(quick,r); txt(rollBody,lastPlayerRoll and lastPlayerRoll.text or "No roll yet. You can skip dice entirely.")
                U.enable(saveRoll,lastPlayerRoll~=nil); U.enable(sendRoll,lastPlayerRoll~=nil); U.enable(deleteNote,r~=nil)
            elseif playerMode=="Optional sheets" then
                fill(sheet,r); local info=ST.trpCurrent(true); local link=r and ST.trpSheetProfile(r.id)
                if not ST.db.player.trpAuto then followKey=info and (info.id or "default") or false end
                autoButton:SetText("Auto-follow: "..(ST.db.player.trpAuto and "On" or "Off"))
                U.enable(createTRP,info~=nil); U.enable(autoButton,info~=nil or ST.db.player.trpAuto); U.enable(profileButton,r~=nil); U.enable(deleteSheet,r~=nil)
                linkLabel:SetText(plain(link and (info and info.id==link and "Linked to active TRP3 profile" or "Linked to another TRP3 profile") or (info and "No profile link | Identity is editable" or "TRP3 optional | Manual sheets work normally")))
            elseif playerMode=="Readiness" then
                local pl=ST.db.player; local sh=ST.trpReadySheet(); readinessKey=sh and sh.id or (pl.readyShare and "paused" or "off"); statusText:SetText(sh and ((pl.readyStatus==false and "Approved; responses off: " or "Sharing: ")..plain(sh.title)) or pl.readyShare and "Sharing paused: active profile mismatch" or "Sheet sharing: Off"); txt(readyPreview,sh and ST.readyText(ST.readyProjection(sh)) or "No sheet details are automatically sent. Enable sharing only if you want to share the selected sheet."); responseButton:SetText("Status responses: "..(pl.readyStatus~=false and "On" or "Off").." (click to toggle)")
                U.enable(enableSharing,#pl.sheets>0); U.enable(disableSharing,pl.readyShare); readinessTRP:SetText("RP profile integration: "..(ST.db.settings.trp3 and "On" or "Off"))
            else handTitle:SetText(r and plain(r.title.." | "..r.kind) or "Your handout inbox"); txt(handBody,r and r.body or "Nothing to read yet. Your storyteller may give you a WQH1 handout. Choose Import handout to preview it, then accept or decline. You can also roleplay without any handouts."); U.enable(deleteHandout,r~=nil) end
    end
    D.drawers["Tools"]=function(c,p,r,list)
        hookStatus:SetText(#ST.campfireHooks().." permitted hook(s) available. Campfire Tales is optional.")
    end
    function D.draw(view,c,p,cachedList)
        local list=cachedList or D.list(view,c); if not list then return end
        local r=(view=="Ready check" or view=="Character cards") and (ST.find(list,selected()) or list[1]) or saved(list)
        if view=="Player" and playerMode=="Optional sheets" and ST.db.player.trpAuto and not selected() and not isNew() then
            local info=ST.trpCurrent(true); if info and info.id then r=ST.trpLinked(info); followKey=info.id end
        end
        if view~="Run" then if r then select(r.id,false) elseif view~="Tools" then select(nil,true) end end
        local renderer=D.drawers[view]; if renderer then renderer(c,p,r,list) end
    end
    return D
end
