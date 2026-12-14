local _,ST=...
function ST.buildBlueprintUI(U)
    local a,lab=U.action,U.label
    local function modal(w,h,title) local m=U.modal(w,h,title); U.registerModal(m); return m end
    local function label(m,t,x,y,w)
        local l=lab(m,t,x,y,"GameFontHighlightSmall"); l:SetWidth(w); l:SetWordWrap(true); return l
    end
    local function notify(s) U.inform(s or "") end
    local function field(m,caption,x,y,w,max,h)
        label(m,caption,x,y,w)
        return h and U.scrollBox(m,x,y-18,w,h,max,false,true) or U.box(m,x+5,y-17,w-5,25,max,false)
    end
    local function title(n) local q=ST.blueprintQuest(n); return q and q.title or "Invalid quest" end
    local function rows(m,x,y,w,n,step,fn)
        local t={}
        for i=1,n do t[i]=U.button(m,"",x,y-(i-1)*step,w,function(self) if self.entry then fn(self.entry) end end); t[i]:SetHeight(step-3) end
        return t
    end
    local function paint(w,r,caption,id)
        w.entry=r
        if r then w:SetText(ST.plain(caption)); w:Show(); if r.id==id then w:LockHighlight() else w:UnlockHighlight() end
        else w:Hide(); w:UnlockHighlight() end
    end
    local builder=modal(934,590,"Campaign Builder | reusable campaign designs")
    local bid,chid,nid
    local function design() return ST.blueprint(bid) end
    local function chapter() return ST.blueprintChapter(design(),chid) end
    local function node() return ST.blueprintNode(design(),nid) end
    local banner=label(builder,"",16,-87,902)
    label(builder,"CHAPTERS",16,-111,230); label(builder,"QUESTS IN SELECTED CHAPTER",260,-111,310); label(builder,"DESIGN / QUEST REVIEW",585,-111,333)
    local detail=U.scrollBox(builder,585,-128,333,285,20000,true,false)
    local draw,open,openRuns,openRun
    local controls,chapterControls,nodeControls,designControls={},{},{},{}
    local chRows=rows(builder,16,-128,230,8,28,function(ch) chid=ch.id; nid=nil; draw() end)
    local qRows=rows(builder,260,-128,310,12,26,function(n) nid=n.id; draw() end)
    local function setStatus(msg) banner:SetText(ST.plain(msg or "")) end
    local function action(id,caption,x,y,w,fn,group)
        local b=a(builder,caption,x,y,w,fn)
        controls[id]=b; if group then group[#group+1]=b end
        return b
    end
    draw=function(msg)
        local b=design()
        if b then
            if not chapter() then chid=b.chapters[1].id end
            local ns=ST.blueprintChapterNodes(b,chid)
            if not node() or node().chapter~=chid then nid=ns[1] and ns[1].id end
            local n=node()
            setStatus(msg or (b.title.." | "..#b.chapters.." chapter(s) | "..#b.nodes.." / 12 quests"))
            for i,w in ipairs(chRows) do local ch=b.chapters[i]; paint(w,ch,ch and (i..". "..ST.clean(ch.title,32)) or "",chid) end
            for i,w in ipairs(qRows) do local r=ns[i]; paint(w,r,r and (i..". "..ST.clean(title(r),35)..(r.optional and " [Side]" or r.finale and " [End]" or "")) or "",nid) end
            local text=ST.blueprintSummary(b)
            if n then
                local q=ST.blueprintQuest(n)
                local prerequisites={}
                for _,g in ipairs(n.gates) do prerequisites[#prerequisites+1]=title(ST.blueprintNode(b,g.id)).." ("..g.outcome..")" end
                text=q.title..(n.optional and " | Optional side quest" or n.finale and " | Campaign finale" or "")..
                    "\n"..(#prerequisites>0 and ("Unlock: "..n.mode.." of "..table.concat(prerequisites,"; ")) or "Unlock: available at start")..
                    "\n\n"..q.hook.."\n\n"..#q.objectives.." objectives | "..(#ST.questIssues(q)==0 and "Ready" or "Quest draft needs review")..
                    "\n\nCAMPAIGN MAP\n"..text
            end
            U.setBox(detail,ST.clean(text,20000))
        else
            setStatus(msg or "Start with a new design or load the guided sample. No live adventure is required.")
            for _,w in ipairs(chRows) do paint(w,nil,"") end
            for _,w in ipairs(qRows) do paint(w,nil,"") end
            U.setBox(detail,"1. Name your design.\n2. Arrange chapters and saved quest designs.\n3. Set unlock rules and one or more finales.\n4. Validate, then start a named group playthrough.\n\nOptional: prepare Extended RP assets.")
        end
        for _,w in ipairs(designControls) do U.enable(w,b~=nil) end
        for _,w in ipairs(chapterControls) do U.enable(w,chapter()~=nil) end
        for _,w in ipairs(nodeControls) do U.enable(w,node()~=nil) end
    end
    open=function(id,msg)
        if id then bid=id; chid=nil; nid=nil end
        if not design() then bid=ST.blueprints()[1] and ST.blueprints()[1].id end
        U.showModal(builder); draw(msg)
    end
    local ov=modal(700,510,"Campaign design details")
    local fields={
        title=field(ov,"Design name",16,-47,668,100),
        setting=field(ov,"Setting",16,-103,668,150),
        themes=field(ov,"Themes / tone (optional)",16,-159,328,200),
        group=field(ov,"Recommended group (optional)",356,-159,328,80),
        synopsis=field(ov,"Synopsis / premise (GM reference)",16,-217,668,4000,197)
    }
    local editID
    local ovStatus=label(ov,"",16,-443,668)
    a(ov,"Save design",16,-466,326,function()
        local raw={} for k,e in pairs(fields) do raw[k]=e:GetText() end
        local b,e=ST.saveBlueprint(raw,editID); if not b then ovStatus:SetText(ST.plain(e)); return end
        open(b.id,"Saved design. Add chapters and reusable quest snapshots.")
    end)
    a(ov,"Cancel",356,-466,328,function() open() end)
    ov:HookScript("OnHide",function() for _,e in pairs(fields) do e:ClearFocus() end end)
    local function editOverview(b)
        editID=b and b.id
        U.showModal(ov)
        for k,e in pairs(fields) do U.setBox(e,b and b[k] or "") end
        ovStatus:SetText("Only the design is edited. Existing group playthroughs are independent.")
    end
    action("new","New design",16,-48,170,function() editOverview(nil) end)
    action("open","Open design",195,-48,170,function()
        if #ST.blueprints()==0 then draw("No designs saved. Create one or load the tutorial."); return end
        U.choose(ST.blueprints(),nil,function(b) open(b.id) end)
    end)
    action("details","Edit details",374,-48,170,function() editOverview(design()) end,designControls)
    local nameModal=modal(610,220,"Name chapter or playthrough")
    local nameField=field(nameModal,"Name",16,-68,578,100)
    local nameStatus=label(nameModal,"",16,-124,578)
    local nameSave,nameReturn
    a(nameModal,"Save",16,-174,280,function()
        local ok,e=nameSave(nameField:GetText())
        if not ok then nameStatus:SetText(ST.plain(e or "Enter a valid name.")) end
    end)
    a(nameModal,"Cancel",308,-174,286,function() if nameReturn then nameReturn() else open() end end)
    local function promptName(initial,hint,callback,back)
        nameSave=callback; nameReturn=back
        U.showModal(nameModal); U.setBox(nameField,initial or ""); nameStatus:SetText(hint)
    end
    local function chapterEdit(rename)
        local b=design(); if not b then return end
        local ch=rename and chapter()
        promptName(ch and ch.title or "","Name your chapter or act.",function(v)
            local r,e=ST.saveBlueprintChapter(b,v,ch and ch.id); if not r then return nil,e end
            chid=r.id; nid=nil; open(); return true
        end)
    end
    local function result(ok,e,msg) draw(ok and msg or e) end
    action("addCh","+ Chapter",16,-363,113,function() chapterEdit(false) end,designControls)
    action("renameCh","Rename",137,-363,109,function() chapterEdit(true) end,chapterControls)
    action("upCh","Chapter up",16,-396,113,function() result(ST.moveBlueprintChapter(design(),chid,-1)) end,chapterControls)
    action("downCh","Chapter down",137,-396,109,function() result(ST.moveBlueprintChapter(design(),chid,1)) end,chapterControls)
    action("deleteCh","Remove chapter",16,-429,230,function()
        local b,id=design(),chid
        U.ask("Remove this empty chapter?",function() local ok,e=ST.removeBlueprintChapter(b,id); open(nil,ok and "Chapter removed." or e) end)
    end,chapterControls)
    local function pickQuest(replace)
        local b=design(); local ch=chapter(); local existing=replace and node()
        if #ST.questList()==0 then draw("Create a quest in Quest Designer first (or load the guided sample)."); return end
        U.choose(ST.questList(),nil,function(q)
            local r,e
            if existing then r,e=ST.replaceBlueprintQuest(b,existing.id,q) else r,e=ST.addBlueprintQuest(b,ch.id,q) end
            if r then nid=r.id end
            open(nil,r and "Quest snapshot saved. Optional: prepare RP assets for deeper immersion." or e)
        end)
    end
    action("addQ","+ Saved quest",260,-447,150,function() pickQuest(false) end,chapterControls)
    action("upQ","Quest up",260,-480,150,function() result(ST.moveBlueprintQuest(design(),nid,-1)) end,nodeControls)
    action("downQ","Quest down",420,-480,150,function() result(ST.moveBlueprintQuest(design(),nid,1)) end,nodeControls)
    action("moveQ","Move to chapter",260,-513,150,function()
        local b,id=design(),nid
        U.choose(b.chapters,nil,function(ch) local ok,e=ST.moveBlueprintQuestTo(b,id,ch.id); if ok then chid=ch.id end; open(nil,ok and "Quest moved." or e) end)
    end,nodeControls)
    action("removeQ","Remove quest",420,-513,150,function()
        local b,id=design(),nid
        U.ask("Remove this snapshot? The Quest Designer and existing group runs remain unchanged.",function()
            local ok,e=ST.removeBlueprintQuest(b,id); open(nil,ok and "Snapshot removed." or e)
        end)
    end,nodeControls)
    action("editQ","Edit quest copy",585,-424,160,function()
        local n=node()
        U.ask("Open an independent editor copy of this quest? After saving it, use Replace snapshot to update the campaign design.",function()
            local q,e=ST.importQuest(n.code)
            if not q then notify(e); open(); return end
            ST.navigate("Quests",q.id)
            notify("Edit and save this copy, then replace the campaign's snapshot deliberately.")
        end)
    end,nodeControls)
    action("replace","Replace snapshot",753,-424,165,function() pickQuest(true) end,nodeControls)
    action("assets","Optional RP assets",585,-457,333,function()
        local q=ST.blueprintQuest(node())
        if ST.extendedUI then ST.extendedUI.open(q) end
    end,nodeControls)
    action("validate","Validate campaign",585,-490,333,function()
        local b=design(); local issues=ST.blueprintIssues(b)
        U.setBox(detail,#issues==0 and "READY | All authored quests fit the campaign and each tested outcome has an ending path.\n\n"..ST.blueprintSummary(b) or ("NEEDS REVIEW\n- "..table.concat(issues,"\n- ").."\n\n"..ST.blueprintSummary(b)))
        setStatus(#issues==0 and "Ready to launch a fresh playthrough." or (#issues.." issue(s) to review."))
    end,designControls)
    local settings=modal(720,408,"Quest unlock rules")
    local ruleTitle=label(settings,"",16,-44,688)
    local role=U.cycle(settings,{"Main quest","Side quest","Campaign finale"},16,-77,322)
    local mode=U.cycle(settings,{"All","Any"},356,-77,348)
    label(settings,"Choose up to two earlier quests. No prerequisite = available at start.",16,-118,688)
    local opts,gates={},{}
    local prevButtons,outcomeButtons={},{}
    local editableID
    local function refreshRules()
        for i=1,2 do
            local g=gates[i]; local item=g and ST.blueprintNode(design(),g.id)
            prevButtons[i]:SetText(item and ST.plain(ST.clean(title(item),46)) or "None")
            outcomeButtons[i]:SetValue(g and g.outcome or "Any ending")
            U.enable(outcomeButtons[i],item~=nil)
        end
    end
    for i=1,2 do
        local j=i
        prevButtons[i]=a(settings,"None",16,-157-(i-1)*55,425,function()
            local choice=1
            for k,o in ipairs(opts) do if gates[j] and o.id==gates[j].id then choice=k; break end end
            local o=opts[choice%#opts+1]
            gates[j]=o.id~="" and {id=o.id,outcome="Any ending"} or nil
            refreshRules()
        end)
        outcomeButtons[i]=U.cycle(settings,{"Any ending","Success","Alternate"},455,-157-(i-1)*55,249,function(v) if gates[j] then gates[j].outcome=v end end)
    end
    local ruleMsg=label(settings,"",16,-283,688)
    a(settings,"Save rules",16,-363,335,function()
        local gs={} for i=1,2 do if gates[i] then gs[#gs+1]=gates[i] end end
        local n,e=ST.configureBlueprintQuest(design(),editableID,role.value=="Side quest",role.value=="Campaign finale",mode.value,gs)
        if not n then ruleMsg:SetText(ST.plain(e)); return end
        open(nil,"Unlock rules saved.")
    end)
    a(settings,"Cancel",367,-363,337,function() open() end)
    action("rules","Quest rules",420,-447,150,function()
        local n=node(); editableID=n.id; opts={{id="",title="None"}}
        for _,p in ipairs(ST.blueprintOrdered(design())) do if p.id==n.id then break end; opts[#opts+1]={id=p.id,title=title(p)} end
        gates=ST.deepCopy(n.gates); U.showModal(settings)
        ruleTitle:SetText(ST.plain(title(n))); role:SetValue(n.optional and "Side quest" or n.finale and "Campaign finale" or "Main quest")
        mode:SetValue(n.mode); ruleMsg:SetText("Success and Alternate refer to the earlier quest's GM-recorded ending. Any ending accepts either.")
        refreshRules()
    end,nodeControls)
    local runModal=modal(900,540,"Campaign playthrough | GM progression")
    local rid,runNode
    local runBanner=label(runModal,"",16,-45,868)
    local runDetail=U.scrollBox(runModal,456,-82,428,256,16000,true,false)
    local drawRun
    local runRows=rows(runModal,16,-82,424,12,32,function(n) runNode=n.id; drawRun() end)
    local function runRecord() return ST.blueprintRun(rid) end
    local start,resume,success,alternate,asset
    drawRun=function(msg)
        local r=runRecord(); if not r then open(nil,"Playthrough no longer exists."); return end
        local ordered=ST.blueprintOrdered(r.design)
        if not ST.blueprintNode(r.design,runNode) then
            runNode=r.active~="" and r.active or nil
            if not runNode then for _,n in ipairs(ordered) do if ST.blueprintQuestState(r,n)=="Available" then runNode=n.id; break end end end
            runNode=runNode or (ordered[1] and ordered[1].id)
        end
        local n=ST.blueprintNode(r.design,runNode)
        local state=n and ST.blueprintQuestState(r,n)
        local c=ST.campaign(r.campaign)
        runBanner:SetText(ST.plain(msg or (r.design.title.." | "..c.playthroughName.." | "..(r.finished and "Completed" or "Choose an available quest"))))
        for i,w in ipairs(runRows) do
            local row=ordered[i]
            paint(w,row,row and ("["..ST.blueprintQuestState(r,row).."] "..ST.clean(title(row),40)) or "",runNode)
        end
        local q=ST.blueprintQuest(n)
        U.setBox(runDetail,q and ((ST.blueprintChapter(r.design,n.chapter).title).." | "..state.."\n"..q.title.."\n\n"..q.hook..
            "\n\n"..(n.finale and "Finishing this quest closes this group playthrough. " or "")..
            "Launch uses the existing Run dashboard. Record the outcome here when the group reaches an ending. Nothing is sent automatically.") or "No quest selected.")
        U.enable(start,state=="Available" and r.active=="" and not r.finished)
        U.enable(resume,state=="Active"); U.enable(success,state=="Active"); U.enable(alternate,state=="Active"); U.enable(asset,n~=nil)
    end
    openRun=function(r)
        rid=r.id; runNode=nil; U.showModal(runModal); drawRun()
    end
    local function launch(resuming)
        local r=runRecord(); local c,e
        if resuming then c,e=ST.resumeBlueprintQuest(r) else c,e=ST.startBlueprintQuest(r,runNode) end
        if not c then drawRun(e); return end
        runModal:Hide()
        if U.switchCampaign(c.id,false) then ST.navigate("Run"); notify("Quest ready. Use Campaign progress to record its ending or resume later.") end
    end
    start=a(runModal,"Start selected quest",456,-352,210,function() launch(false) end)
    resume=a(runModal,"Resume active quest",676,-352,208,function() launch(true) end)
    local function finish(outcome)
        local r=runRecord()
        U.ask("Record "..outcome.." for the active quest? This unlocks matching routes for this group.",function()
            local ok,e=ST.finishBlueprintQuest(r,outcome)
            openRun(r); if not ok then drawRun(e) end
            U.draw()
        end)
    end
    success=a(runModal,"Record success",456,-388,210,function() finish("Success") end)
    alternate=a(runModal,"Record alternate",676,-388,208,function() finish("Alternate") end)
    asset=a(runModal,"Optional RP assets",456,-424,428,function()
        if ST.extendedUI then ST.extendedUI.open(ST.blueprintQuest(ST.blueprintNode(runRecord().design,runNode))) end
    end)
    a(runModal,"Design library",456,-485,210,function() open() end)
    a(runModal,"Close",676,-485,208,function() runModal:Hide() end)
    openRuns=function()
        local list={}
        for _,r in ipairs(ST.blueprintRuns()) do local c=ST.campaign(r.campaign); list[#list+1]={id=r.id,title=ST.clean(r.design.title,32).." | "..ST.clean(c.playthroughName,27)..(r.finished and " [Done]" or "")} end
        if #list==0 then draw("No group playthroughs. Validate a design and start one."); return end
        U.choose(list,nil,function(o) local r=ST.blueprintRun(o.id); if r then openRun(r) end end)
    end
    action("runs","Playthroughs",732,-48,186,openRuns)
    action("start","Start playthrough",16,-548,178,function()
        local b=design(); local issues=ST.blueprintIssues(b)
        if #issues>0 then draw("Resolve validation issues before launch: "..issues[1]); return end
        promptName("","A fresh independent run; existing groups are unchanged.",function(v)
            local r,e=ST.startBlueprintRun(b,v); if not r then return nil,e end
            U.draw(); openRun(r); return true
        end)
    end,designControls)
    action("export","Export WQC1",203,-548,166,function()
        local code,e=ST.exportBlueprint(design()); if not code then draw(e); return end
        U.showText(code,"WQC1 GM CAMPAIGN DESIGN | Includes quest GM notes and endings, not group progress. Share only with storytellers.",false)
    end,designControls)
    action("import","Import WQC1",378,-548,166,function() U.showText("","Paste a complete WQC1 campaign design. Preview before importing a separate copy.", "blueprint") end)
    action("delete","Delete design",553,-548,166,function()
        local id=bid; U.ask("Delete this reusable design? Existing playthroughs retain their independent snapshots.",function() ST.deleteBlueprint(id); bid=nil; open() end)
    end,designControls)
    action("close","Close",728,-548,190,function() builder:Hide() end)
    local guide=modal(730,550,"Guided campaign tutorial")
    local story=U.scrollBox(guide,16,-48,698,420,14000,true,false)
    U.setBox(story,[[THE COMPASS BENEATH THE TIDE

A campaign is a sequence of quests with meaningful choices. Start by creating
two or three small quests in Quest Designer. Each should have a hook,
objectives, and a success ending. Alternate endings may fail forward (the story continues despite a setback).
A chapter organizes quests. A playthrough is one group's progress, separate
from the reusable campaign design. Use the sample below before your own.

1. Create a design, name it and give it a short premise and setting.
2. Add chapters. Select one and attach saved quests. This takes a snapshot;
   later edits to the quest library don't unexpectedly change your design.
   Replace a snapshot to deliberately update it.
3. Quest rules: Main quest, Side quest, or Campaign finale. Choose up to two
   earlier prerequisites and select Any ending, Success, or Alternate.
   All requires both; Any allows either route. No prerequisite means the
   quest is unlocked from the start. Chapter order organizes the story;
   unlock rules control access. Make your finale reachable on either path.
A finale is an ending that closes a group run; side quests are optional.
4. Validate. Fix broken dependencies or incomplete quests. Try the sample:
   The Missing Compass opens either a rescue or a reconciliation ending.
   A small optional clue can be explored before the finale.
5. Start playthrough and name your group. Choose an available quest, then run
   it with the normal Run dashboard. Narrate and roll only if you choose.
   Use Campaign progress to resume or record Success / Alternate after the
   group reaches an ending. A finale closes that run. Start another group
   from the same design to explore the other branch. Check that Group A's
rescue remains unchanged when Group B chooses the alternate route.
6. Optional RP assets: prepare an item or document or customize an existing
   game NPC. Quill makes a reviewed native import if Extended is supported;
   otherwise copy a manual plan. An NPC customization uses an existing game
creature, not a new spawned NPC. No addon or dice are required of players.
7. Export WQC1 to give a storyteller the design and embedded quest snapshots.
   Import creates a separate design. Group progress stays local. STK4 still
   backs up the materialized adventure, not the blueprint progression ledger.
]])
    a(guide,"Load sample design",16,-487,342,function()
        local b,e=ST.sampleBlueprint()
        if not b then notify(e); return end
        open(b.id,"Sample loaded. Validate and start a new group, or edit it.")
    end)
    a(guide,"Back to builder",372,-487,342,function() open() end)
    action("guide","Guided tutorial",553,-48,170,function() U.showModal(guide) end)
    local preview=modal(730,550,"Preview WQC1 campaign design")
    local importInfo=label(preview,"",16,-45,698)
    local previewBody=U.scrollBox(preview,16,-84,698,370,ST.backupLimit,true,false)
    local input
    a(preview,"Cancel",16,-488,342,function() open() end)
    a(preview,"Import design copy",372,-488,342,function()
        if not input then return end
        local b,e=ST.importBlueprint(input)
        if not b then importInfo:SetText(ST.plain(e)); return end
        open(b.id,"Imported independent campaign design.")
    end)
    preview:HookScript("OnHide",function() input=nil; U.setBox(previewBody,"") end)
    local function previewImport(code)
        local b,e=ST.inspectBlueprint(code); if not b then return nil,e end
        local issues=ST.blueprintIssues(b)
        U.showModal(preview); input=code
        importInfo:SetText(#b.chapters.." chapters | "..#b.nodes.." quests | "..(#issues==0 and "Ready" or "Needs review").." | GM content")
        local content={ST.blueprintSummary(b),#issues>0 and table.concat(issues,"\n") or "No validation issues."}
        for _,n in ipairs(ST.blueprintOrdered(b)) do
            local q=ST.blueprintQuest(n)
            local lines={"QUEST: "..q.title,q.hook,ST.questCredit(q),"Success: "..q.success,"Alternate: "..q.failure,"GM notes: "..q.notes}
            for _,o in ipairs(q.objectives) do lines[#lines+1]=o.title.." | "..o.task.."\nGM: "..o.notes end
            content[#content+1]=table.concat(lines,"\n")
        end
        local display=table.concat(content,"\n\n")
        U.setBox(previewBody,#display<=ST.backupLimit and display or code)
        return true
    end
    return {open=open,openRun=openRun,previewImport=previewImport,openCurrent=function(c)
        if not U.allow() then return end
        local r=c and ST.blueprintRunFor(c)
        if r then openRun(r) else open() end
    end}
end
