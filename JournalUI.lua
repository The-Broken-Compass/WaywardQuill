local _,ST=...
function ST.buildJournalUI(U)
    local a=U.action
    local function modal(w,h,t) local m=U.modal(w,h,t); U.registerModal(m); return m end
    local function label(m,t,x,y,w) local l=U.label(m,t,x,y,"GameFontHighlightSmall"); l:SetWidth(w); l:SetWordWrap(true); return l end
    local function field(m,t,x,y,w,max,h)
        label(m,t,x,y,w)
        return h and U.scrollBox(m,x,y-18,w,h,max,false,true) or U.box(m,x+5,y-17,w-5,25,max,false)
    end
    local m=modal(706,570,"Adventure Journal | My adventures")
    local selected,bookmark,offset=nil,nil,0
    local filtered={}
    local heading=label(m,"",16,-43,674)
    local status=label(m,"",16,-511,674)
    local detail=U.scrollBox(m,279,-112,411,278,12000,true,false)
    local rows,prev,nxt,new,edit,remove,add={},nil,nil,nil,nil,nil,nil
    local open,draw,editEntry,chooseSheet,previewImport,openGM
    local function selectedEntry() return ST.adventureEntry(selected) end
    local function summary(r)
        return ST.journalSheetText(r).."\n\nSource: "..r.source..
            (r.group~="" and (" | Group: "..r.group) or "")..
            "\n\nSHEET ADDITIONS\n"..(ST.journalSheetHistory(r)~="" and ST.journalSheetHistory(r) or "None. Adding to a sheet is optional.")
    end
    draw=function(msg)
        local b=ST.find(ST.personalAdventures(),bookmark)
        if not b then bookmark=nil end
        filtered={}
        local list=ST.adventureEntries()
        for i=#list,1,-1 do local r=list[i]; if not bookmark or r.adventure==bookmark then filtered[#filtered+1]=r end end
        offset=math.min(offset,math.max(0,math.floor((#filtered-1)/10)*10))
        local r=ST.find(filtered,selected) or filtered[offset+1]; selected=r and r.id
        heading:SetText(ST.plain((b and b.title or "All adventures").." | "..#filtered.." entries"))
        for i,w in ipairs(rows) do
            local v=filtered[offset+i]; w.entry=v
            if v then w:SetText(ST.plain(ST.clean(v.kind..": "..v.title,34))); w:Show(); if v.id==selected then w:LockHighlight() else w:UnlockHighlight() end
            else w:Hide(); w:UnlockHighlight() end
        end
        U.setBox(detail,r and summary(r) or "Record a discovery, objective, decision or reward. You can also import a GM's public update.\n\nNo character sheet is required.")
        U.enable(prev,offset>0); U.enable(nxt,offset+10<#filtered)
        U.enable(edit,r and r.source=="Personal"); U.enable(remove,r~=nil); U.enable(add,r~=nil)
        status:SetText(ST.plain(msg or "Optional: add this entry to a character sheet. Nothing is added automatically."))
    end
    open=function(id,msg)
        if id~=bookmark then offset=0; selected=nil end
        bookmark=id
        U.showModal(m); draw(msg)
    end
    a(m,"Choose adventure",16,-70,245,function()
        local list={{id="all",title="All adventures"}}
        for _,b in ipairs(ST.personalAdventures()) do list[#list+1]=b end
        U.choose(list,nil,function(b) open(b.id~="all" and b.id or nil) end)
    end)
    a(m,"Import public update",279,-70,198,function()
        U.showText("","Paste a WQJ1 public journal update from your storyteller. Review and accept it yourself. Nothing goes to a sheet automatically.","journal")
    end)
    a(m,"New bookmark",488,-70,202,function() m:Hide(); ST.campaignUI.personal() end)
    for i=1,10 do rows[i]=U.button(m,"",16,-112-(i-1)*31,245,function(self) if self.entry then selected=self.entry.id; draw() end end); rows[i]:SetHeight(28) end
    prev=a(m,"<",16,-430,65,function() offset=offset-10; selected=nil; draw() end)
    nxt=a(m,">",196,-430,65,function() offset=offset+10; selected=nil; draw() end)
    new=a(m,"New personal entry",16,-465,245,function() editEntry(nil) end)
    edit=a(m,"Edit personal entry",279,-400,198,function() editEntry(selectedEntry()) end)
    remove=a(m,"Remove entry",488,-400,202,function()
        local id=selected
        U.ask("Remove this journal entry? Text already added to sheets stays there.",function() ST.removeAdventureEntry(id); selected=nil; open(bookmark,"Entry removed. Sheets unchanged.") end)
    end)
    add=a(m,"Add to character sheet (optional)",279,-435,411,function() chooseSheet(selectedEntry()) end)
    a(m,"Back to My adventures",279,-470,244,function() m:Hide(); ST.campaignUI.personal() end)
    a(m,"Close",534,-470,156,function() m:Hide() end)
    m:HookScript("OnHide",function() detail:ClearFocus() end)

    -- Shared purpose-built editor: local personal entry or explicit public GM text.
    local ed=modal(706,553,"Write a journal entry")
    local hint=label(ed,"",16,-43,674)
    local inputs={
        campaign=field(ed,"Adventure name",16,-83,330,100),
        group=field(ed,"Group (optional)",360,-83,330,100),
        chapter=field(ed,"Chapter (optional)",16,-138,330,100),
        quest=field(ed,"Quest (optional)",360,-138,330,100),
        title=field(ed,"Entry title",16,-240,674,100),
        body=field(ed,"Words to record",16,-294,674,4000,164)
    }
    label(ed,"Entry type",16,-193,330); label(ed,"Status",360,-193,330)
    local kind=U.cycle(ed,ST.journalKinds,16,-210,330)
    local state=U.cycle(ed,ST.journalStates,360,-210,330)
    local message=label(ed,"",16,-485,674)
    local eid,gm
    local function editor(r,public)
        gm=public; eid=r and r.id or nil
        U.showModal(ed)
        for k,box in pairs(inputs) do U.setBox(box,r and r[k] or "") end
        kind:SetValue(r and r.kind or "Discovery"); state:SetValue(r and r.status or "Recorded")
        local linked=not public and ST.find(ST.personalAdventures(),bookmark)
        hint:SetText(public and "PUBLIC update only. Enter only information players may know; no hidden GM data is copied." or linked and "Linked to the selected adventure. Your sheet stays unchanged unless you choose Add to character sheet." or "Private journal entry. Your sheet stays unchanged unless you choose Add to character sheet.")
        for _,key in ipairs({"campaign","group"}) do
            if linked then U.setBox(inputs[key],key=="campaign" and linked.title or linked.group) end
            U.enable(inputs[key],not linked)
        end
        message:SetText("")
    end
    a(ed,"Save / preview entry",16,-516,326,function()
        local raw={kind=kind.value,status=state.value}
        for k,box in pairs(inputs) do raw[k]=box:GetText() end
        if gm then
            local code,e=ST.exportJournalUpdate(raw)
            if not code then message:SetText(ST.plain(e)); return end
            U.showText(code,"PUBLIC WQJ1 update. Review the complete text, then copy it to your players. They can accept it in their own journal.",false); return
        end
        local r,e=ST.saveAdventureEntry(raw,bookmark,eid)
        if not r then message:SetText(ST.plain(e)); return end
        selected=r.id; offset=0; open(bookmark,"Journal saved. Choose Add to character sheet if you want to record it there too.")
    end)
    a(ed,"Cancel",360,-516,330,function() if gm then ed:Hide() else open(bookmark) end end)
    ed:HookScript("OnHide",function() for _,box in pairs(inputs) do box:ClearFocus() end end)
    editEntry=function(r)
        local b=ST.find(ST.personalAdventures(),bookmark)
        if r then
            bookmark=ST.find(ST.personalAdventures(),r.adventure) and r.adventure or nil
            editor(r,false)
        else editor(b and {campaign=b.title,group=b.group,chapter=b.chapter} or nil,false) end
    end
    openGM=function(c)
        if not U.allow() then return end
        local ch=c and ST.chapter(c,c.activeChapter)
        editor({campaign=c and c.title,group=c and c.playthroughName,chapter=ch and ch.title},true)
    end

    -- A player can accept into an existing adventure or explicitly start one.
    local imp=modal(706,477,"Review public journal update")
    local ip=label(imp,"Public text only. Sender is not authenticated; accept updates only from a trusted storyteller.",16,-43,674)
    local ib=U.scrollBox(imp,16,-81,674,287,12000,true,false)
    local ie=label(imp,"",16,-377,674)
    local input
    local function accept(id,create)
        if not input then return end
        local r,e=ST.acceptJournalUpdate(input,id,create)
        if not r then ie:SetText(ST.plain(e)); U.showModal(imp); return end
        input=nil; bookmark=r.adventure; selected=r.id; offset=0; open(bookmark,"Accepted. You may add it to your character sheet, or keep it only in your journal.")
    end
    a(imp,"Accept into an adventure",16,-411,325,function()
        local list=ST.personalAdventures()
        if #list==0 then ie:SetText("No bookmarks yet. Choose Create adventure & accept."); return end
        U.choose(list,nil,function(b) accept(b.id,false) end)
    end)
    a(imp,"Create adventure & accept",354,-411,336,function() accept(nil,true) end)
    a(imp,"Decline / back",16,-443,674,function() input=nil; open(bookmark) end)
    imp:HookScript("OnHide",function() ib:ClearFocus() end)
    previewImport=function(code)
        local r,e=ST.inspectJournalUpdate(code); if not r then return nil,e end
        input=code; U.showModal(imp); U.setBox(ib,ST.journalSheetText(r).."\n\nGroup: "..r.group); ie:SetText("Nothing will be added to your sheet."); return true
    end

    -- Explicit append workflow, including players without any optional sheets.
    local none=modal(606,220,"Character sheets are optional")
    label(none,"You can keep every journal entry without a sheet. If you want to track rewards, skills or discoveries on a character sheet, create one first.",16,-48,574)
    a(none,"Create optional sheet",16,-145,280,function() none:Hide(); ST.openPlayerTab("Optional sheets") end)
    a(none,"Continue without sheet",306,-145,284,function() open(bookmark) end)
    local sm=modal(706,440,"Add journal entry to a character sheet")
    local sh=label(sm,"",16,-43,674)
    label(sm,"Choose destination section (click to change)",16,-75,674)
    local dest=U.cycle(sm,{"Personal notes","Inventory / belongings","Attributes / abilities","Conditions / clocks / resources"},16,-94,674)
    local draft=field(sm,"Text to append (editable)",16,-132,674,12000,204)
    local se=label(sm,"",16,-366,674)
    local entryID,sheetID,plan
    local rm=modal(706,510,"Review sheet addition")
    local rh=label(rm,"",16,-43,674)
    local result=U.scrollBox(rm,16,-94,674,345,12000,true,false)
    local re=label(rm,"",16,-446,674)
    a(rm,"Append to sheet",16,-474,326,function()
        if not plan then return end
        local s,e=ST.applyJournalSheet(plan)
        if not s then re:SetText(ST.plain(e)); return end
        plan=nil; U.draw(); open(bookmark,"Added to "..s.title..". Review Readiness before sharing an updated sheet.")
    end)
    a(rm,"Back / edit text",360,-474,330,function() plan=nil; U.showModal(sm) end)
    rm:HookScript("OnHide",function() result:ClearFocus(); plan=nil end)
    a(sm,"Review addition",16,-402,326,function()
        local key
        for k,v in pairs(ST.journalFieldLabels) do if v==dest.value then key=k end end
        local p,e=ST.planJournalSheet(entryID,sheetID,key,draft:GetText())
        if not p then se:SetText(ST.plain(e)); return end
        U.showModal(rm); plan=p
        rh:SetText(ST.plain(p.title.." / "..dest.value.."\n"..(key=="notes" and "Personal notes stay out of shareable exports." or "This section may be included in shareable exports or approved Ready Checks.").." Existing content is preserved."))
        U.setBox(result,p.after); re:SetText("Append only on confirmation. Any existing Ready Check sheet consent will be cleared.")
    end)
    a(sm,"Cancel / keep journal only",360,-402,330,function() open(bookmark) end)
    sm:HookScript("OnHide",function() draft:ClearFocus() end)
    chooseSheet=function(r)
        if not r then return end
        if #ST.db.player.sheets==0 then U.showModal(none); return end
        U.choose(ST.db.player.sheets,nil,function(s)
            entryID=r.id; sheetID=s.id
            U.showModal(sm); sh:SetText(ST.plain("Entry: "..r.title.." | Sheet: "..s.title))
            dest:SetValue(ST.journalFieldLabels[ST.journalSuggestedField(r.kind)])
            U.setBox(draft,ST.journalSheetText(r)); se:SetText("Change the section or text as needed. No automatic sharing.")
        end)
    end
    return {open=open,openGM=openGM,previewImport=previewImport}
end
