local _,ST=...
-- The hub is GM-only. The standalone player bookmark tool never reads GM
-- records, even when the same account also happens to be a storyteller.
function ST.buildCampaignUI(U)
    local a,lab,button,notice=U.action,U.label,U.button,U.inform
    local function plain(v) return ST.plain(v or "") end
    local function short(v,n) return ST.clean(v,n) end
    local function modal(w,h,title)
        local m=U.modal(w,h,title); U.registerModal(m); return m
    end
    local function text(m,x,y,w,h)
        return U.scrollBox(m,x,y,w,h,12000,true,false)
    end
    local function pageRows(m,x,y,w,n,callback)
        local rows={}
        for i=1,n do
            local b=button(m,"",x,y-(i-1)*34,w,function(self) if self.entry then callback(self.entry) end end)
            b:SetHeight(30); rows[i]=b
        end
        return rows
    end
    local function paintRows(rows,list,offset,id,format)
        for i,b in ipairs(rows) do
            local r=list[offset+i]; b.entry=r
            if r then b:SetText(plain(format(r,offset+i))); b:Show()
                if r.id==id then b:LockHighlight() else b:UnlockHighlight() end
            else b:Hide(); b:UnlockHighlight() end
        end
    end
    local function pageCount(list,offset,n)
        return #list==0 and "No records" or ((offset+1).." - "..math.min(#list,offset+n).." of "..#list)
    end
    local function lookup(id) return ST.campaign(id) end
    local function resumable(c)
        if not c or c.playthroughStatus=="Completed" or c.playthroughStatus=="Archived" then return false end
        local ch=ST.chapter(c,c.activeChapter)
        return ST.record(c,"scene",c.activeScene)~=nil or (ch and #ch.scenes>0)
    end
    local function activeDetails(c)
        local ch,i=ST.chapter(c,c.activeChapter); local s=ST.record(c,"scene",c.activeScene)
        return (ch and ("Chapter "..i.." / "..#c.chapters..": "..ch.title) or "No active chapter").."\n"..
            (s and ("Checkpoint: "..s.title) or "No scene checkpoint").."\nSession "..c.session
    end

    local hub=modal(886,540,"Adventure hub")
    lab(hub,"Search title or group",16,-47,"GameFontHighlightSmall")
    local query=U.box(hub,15,-65,265,25,100,false)
    local filter
    local hubRows,hubOffset,hubID,hubList={},0,nil,{}
    local hInfo=lab(hub,"",16,-99,"GameFontHighlightSmall")
    local hDetail=text(hub,412,-123,458,211)
    local hTitle=lab(hub,"",412,-91,"GameFontNormalLarge"); hTitle:SetWidth(448)
    local refreshHub,openChapters
    local prev,next,hswitch,hresume,hfresh,hrename,hstatus,hchap
    local function selectedCampaign() return lookup(hubID) end
    local function drawHub()
        local search=ST.trim(query:GetText()):lower(); hubList={}
        for _,c in ipairs(ST.db.campaigns) do
            if (filter.value=="All" or c.playthroughStatus==filter.value) and
                (search=="" or (c.title.." "..c.playthroughName):lower():find(search,1,true)) then hubList[#hubList+1]=c end
        end
        table.sort(hubList,function(x,y)
            if x.lastPlayed~=y.lastPlayed then return x.lastPlayed>y.lastPlayed end
            return x.id<y.id
        end)
        hubOffset=math.min(hubOffset,math.max(0,math.floor((#hubList-1)/9)*9))
        if not ST.find(hubList,hubID) then hubID=hubList[1] and hubList[1].id end
        local c=selectedCampaign()
        hInfo:SetText(pageCount(hubList,hubOffset,9))
        paintRows(hubRows,hubList,hubOffset,hubID,function(r)
            return short(r.title,31).." | "..short(r.playthroughName,18)
        end)
        hTitle:SetText(c and plain(short(c.title,50)) or "No adventure selected")
        local done=0; if c then for _,ch in ipairs(c.chapters) do if ch.status=="Completed" then done=done+1 end end end
        U.setBox(hDetail,c and ("Group: "..c.playthroughName.."\nStatus: "..c.playthroughStatus.."\n"..activeDetails(c).."\nCompleted chapters: "..done.." / "..#c.chapters.."\n\n"..c.setting) or "Create a campaign or load the tutorial to get started.")
        U.enable(prev,hubOffset>0); U.enable(next,hubOffset+9<#hubList)
        for _,b in ipairs({hswitch,hfresh,hrename,hstatus,hchap}) do U.enable(b,c~=nil) end
        U.enable(hresume,resumable(c))
    end
    filter=U.cycle(hub,{"All","In progress","Paused","Not started","Completed","Archived"},290,-65,108,function() hubOffset=0; drawHub() end)
    query:HookScript("OnTextChanged",function(_,user) if user and hub:IsShown() then hubOffset=0; drawHub() end end)
    hubRows=pageRows(hub,15,-123,383,9,function(r) hubID=r.id; drawHub() end)
    prev=a(hub,"<",15,-436,70,function() hubOffset=math.max(0,hubOffset-9); drawHub() end)
    next=a(hub,">",328,-436,70,function() hubOffset=hubOffset+9; drawHub() end)

    local groupEditor=modal(580,244,"Playthrough details")
    local editContext=lab(groupEditor,"",16,-47,"GameFontHighlightSmall"); editContext:SetWidth(548)
    lab(groupEditor,"Group / playthrough name",16,-77)
    local groupName=U.box(groupEditor,21,-94,543,25,100,false)
    local editorID,editorMode
    a(groupEditor,"Save",16,-199,266,function()
        local c=lookup(editorID); if not c then notice("Adventure no longer exists."); return end
        local r,e
        if editorMode=="fresh" then r,e=ST.newPlaythrough(c,groupName:GetText()) else r,e=ST.renamePlaythrough(c,groupName:GetText()) end
        if not r then editContext:SetText(plain(e)); return end
        groupEditor:Hide(); U.switchCampaign(r.id,false); notice(editorMode=="fresh" and "Created a fresh independent playthrough." or "Group name saved.")
        refreshHub(r.id)
    end)
    a(groupEditor,"Cancel",298,-199,266,function() groupEditor:Hide(); refreshHub(editorID) end)
    groupEditor:HookScript("OnHide",function() groupName:ClearFocus() end)
    local function editGroup(mode)
        local c=selectedCampaign(); if not c then return end
        editorID,editorMode=c.id,mode
        editContext:SetText(mode=="fresh" and "Fresh copy: reset progress, roster and history. Keep authored content." or "Rename this group's playthrough.")
        U.showModal(groupEditor); U.setBox(groupName,mode=="fresh" and "" or c.playthroughName)
    end
    hswitch=a(hub,"Switch adventure",412,-348,224,function()
        local c=selectedCampaign(); if c then hub:Hide(); U.switchCampaign(c.id,false) end
    end)
    hresume=a(hub,"Resume adventure",646,-348,224,function()
        local c=selectedCampaign(); if c then hub:Hide(); U.switchCampaign(c.id,true) end
    end)
    hfresh=a(hub,"Fresh playthrough",412,-381,224,function() editGroup("fresh") end)
    hrename=a(hub,"Rename group",646,-381,224,function() editGroup("rename") end)
    hstatus=a(hub,"Change status",412,-414,224,function()
        local c=selectedCampaign(); if not c then return end
        local opts={} for _,v in ipairs(ST.playthroughStates) do opts[#opts+1]={id=v,title=v} end
        U.choose(opts,nil,function(r) if r and lookup(c.id)==c then ST.setPlaythroughStatus(c,r.id); U.draw(); refreshHub(c.id) end end)
    end)
    hchap=a(hub,"Manage chapters",646,-414,224,function()
        local c=selectedCampaign()
        if c then hub:Hide(); if U.switchCampaign(c.id,false) then openChapters() end end
    end)
    a(hub,"New campaign",15,-478,185,function()
        hub:Hide(); ST.navigate("Campaigns",nil,true)
    end)
    a(hub,"Import / restore",213,-478,185,function()
        hub:Hide(); ST.navigate("Campaigns"); U.showText("","Paste a complete campaign, module or encounter package. GM content may contain spoilers.","package")
    end)
    a(hub,"Close",646,-478,224,function() hub:Hide() end)
    hub:HookScript("OnHide",function() query:ClearFocus(); hDetail:ClearFocus() end)
    refreshHub=function(id)
        if U.view()=="Player" then return end
        hubID=id or (U.camp() and U.camp().id); hubOffset=0
        filter:SetValue("All"); U.setBox(query,"")
        U.showModal(hub); drawHub()
        for i,r in ipairs(hubList) do if r.id==hubID then hubOffset=math.floor((i-1)/9)*9; break end end
        drawHub()
    end

    -- Chapter organizer. Selecting a chapter simply previews its contents.
    local cm=modal(886,540,"Chapters and checkpoints")
    local chapterCampaign,chapterID,chapterOffset
    local chTitle=lab(cm,"",16,-43,"GameFontHighlightSmall"); chTitle:SetWidth(800)
    local chInfo=lab(cm,"",16,-69,"GameFontHighlightSmall")
    local chDetail=text(cm,412,-94,458,235)
    local chRows,cp,cn,cr,cu,cd,ce,cs,ca,cz
    local redrawChapters
    local function chapterSelected()
        local c=lookup(chapterCampaign); return c,c and ST.chapter(c,chapterID)
    end
    local function chapterDetail(c,ch)
        local s=ST.record(c,"scene",ch.bookmark)
        local out={ch.title,"Status: "..ch.status,(ch.id==c.activeChapter and "ACTIVE CHAPTER" or "Preview only"),s and ("Checkpoint: "..s.title) or "No saved scene checkpoint","", "Scenes:"}
        for i,id in ipairs(ch.scenes) do local r=ST.record(c,"scene",id); if r then out[#out+1]=i..". "..r.title end end
        if #ch.scenes==0 then out[#out+1]="No scenes yet. Use New scene here or move prepared scenes into this chapter." end
        return table.concat(out,"\n")
    end
    redrawChapters=function()
        local c=lookup(chapterCampaign); if not c then cm:Hide(); return end
        ST.reconcileChapters(c)
        local ch,i=ST.chapter(c,chapterID)
        if not ch then ch,i=ST.chapter(c,c.activeChapter); chapterID=ch.id end
        chapterOffset=math.min(chapterOffset,math.max(0,math.floor((#c.chapters-1)/10)*10))
        chTitle:SetText(plain(short(c.title,64).." | "..short(c.playthroughName,40).." | Browsing does not advance the story"))
        chInfo:SetText(pageCount(c.chapters,chapterOffset,10))
        paintRows(chRows,c.chapters,chapterOffset,chapterID,function(r,n)
            return (r.id==c.activeChapter and "> " or "")..n..". "..short(r.title,37).." ["..r.status.."]"
        end)
        U.setBox(chDetail,chapterDetail(c,ch))
        U.enable(cp,chapterOffset>0); U.enable(cn,chapterOffset+10<#c.chapters)
        U.enable(cu,i>1); U.enable(cd,i<#c.chapters); U.enable(cz,#c.chapters>1)
        U.enable(cr,(c.playthroughStatus~="Archived" and c.playthroughStatus~="Completed") and #ch.scenes>0)
        U.enable(ca,#c.scenes>0); U.enable(ce,true); U.enable(cs,true)
    end
    chRows=pageRows(cm,15,-94,383,10,function(r) chapterID=r.id; redrawChapters() end)
    cp=a(cm,"<",15,-439,70,function() chapterOffset=math.max(0,chapterOffset-10); redrawChapters() end)
    cn=a(cm,">",328,-439,70,function() chapterOffset=chapterOffset+10; redrawChapters() end)
    local titleEditor=modal(580,210,"Chapter name")
    local titleBox=U.box(titleEditor,21,-76,543,25,100,false)
    lab(titleEditor,"Name",16,-59)
    local teID
    local teError=lab(titleEditor,"",16,-121,"GameFontHighlightSmall"); teError:SetWidth(548)
    local chapterHorizon
    local function showChapters()
        U.showModal(cm); redrawChapters()
        local b=QuietHorizonRPBridge
        if chapterHorizon then if type(b)=="table" and b.version==1 and b.edition==ST.edition and type(b.open)=="function" then chapterHorizon:Show() else chapterHorizon:Hide() end end
    end
    a(titleEditor,"Save chapter",16,-167,265,function()
        local c=lookup(chapterCampaign); if not c then titleEditor:Hide(); return end
        local ch,e=ST.saveChapter(c,titleBox:GetText(),teID)
        if not ch then teError:SetText(plain(e)); return end
        chapterID=ch.id
        local _,i=ST.chapter(c,ch.id); chapterOffset=math.floor((i-1)/10)*10
        titleEditor:Hide(); U.draw(); showChapters()
    end)
    a(titleEditor,"Cancel",299,-167,265,function() titleEditor:Hide(); showChapters() end)
    titleEditor:HookScript("OnHide",function() titleBox:ClearFocus() end)
    local function editChapter(id)
        local c=lookup(chapterCampaign); if not c then return end
        teID=id; local ch=ST.chapter(c,id)
        teError:SetText(""); U.showModal(titleEditor); U.setBox(titleBox,ch and ch.title or "")
    end
    cr=a(cm,"Resume chapter",412,-344,224,function()
        local c,ch=chapterSelected(); if not ch then return end
        local function resume()
            local r,e=ST.resumeChapter(c,ch.id)
            if not r then notice(e); return end
            U.switchCampaign(c.id,true)
        end
        cm:Hide()
        if c.activeChapter~=ch.id then U.ask("Switch active chapter to "..short(ch.title,65).."? Resume its saved scene (or first scene). Other progress and any running encounter are retained.",resume) else resume() end
    end)
    ce=a(cm,"Rename chapter",646,-344,224,function() editChapter(chapterID) end)
    cu=a(cm,"Move earlier",412,-377,224,function()
        local c,ch=chapterSelected(); if ch then ST.moveChapter(c,ch.id,-1); U.draw(); local _,i=ST.chapter(c,ch.id); chapterOffset=math.floor((i-1)/10)*10; redrawChapters() end
    end)
    cd=a(cm,"Move later",646,-377,224,function()
        local c,ch=chapterSelected(); if ch then ST.moveChapter(c,ch.id,1); U.draw(); local _,i=ST.chapter(c,ch.id); chapterOffset=math.floor((i-1)/10)*10; redrawChapters() end
    end)
    cs=a(cm,"Chapter status",412,-410,224,function()
        local c,ch=chapterSelected(); if not ch then return end
        local opts={} for _,v in ipairs(ST.chapterStates) do opts[#opts+1]={id=v,title=v} end
        U.choose(opts,nil,function(r) if r and lookup(c.id)==c then ST.setChapterStatus(c,ch.id,r.id); U.draw(); showChapters() end end)
    end)
    cz=a(cm,"Remove chapter",646,-410,224,function()
        local c,ch=chapterSelected(); if not ch then return end
        U.ask("Remove this chapter heading? Its scenes will move to the neighboring chapter. No scenes or story records are deleted.",function()
            local ok,e=ST.removeChapter(c,ch.id); if not ok then notice(e); return end
            chapterID=c.activeChapter; U.draw(); showChapters()
        end)
    end)
    local assign=modal(745,515,"Move scenes to chapter")
    local assignRows,assignOffset,assignIDs,assignList={},0,{},{}
    local assignInfo=lab(assign,"",16,-43,"GameFontHighlightSmall"); assignInfo:SetWidth(708)
    local ap,an,apply
    local function redrawAssign()
        local c,ch=chapterSelected(); if not ch then assign:Hide(); return end
        local count=0; for _ in pairs(assignIDs) do count=count+1 end
        assignInfo:SetText(plain("Destination: "..short(ch.title,45).." | "..count.." selected | "..pageCount(assignList,assignOffset,10)))
        paintRows(assignRows,assignList,assignOffset,nil,function(r)
            local owner=ST.chapterFor(c,r.id)
            return (assignIDs[r.id] and "[x] " or "[ ] ")..short(r.title,52).." | "..short(owner and owner.title,24)
        end)
        U.enable(ap,assignOffset>0); U.enable(an,assignOffset+10<#assignList); U.enable(apply,count>0)
    end
    assignRows=pageRows(assign,16,-68,713,10,function(r) assignIDs[r.id]=not assignIDs[r.id] and true or nil; redrawAssign() end)
    ap=a(assign,"<",16,-414,66,function() assignOffset=math.max(0,assignOffset-10); redrawAssign() end)
    an=a(assign,">",663,-414,66,function() assignOffset=assignOffset+10; redrawAssign() end)
    a(assign,"Select all",92,-414,200,function() for _,r in ipairs(assignList) do assignIDs[r.id]=true end; redrawAssign() end)
    a(assign,"Clear all",302,-414,200,function() assignIDs={}; redrawAssign() end)
    apply=a(assign,"Move selected scenes",16,-468,350,function()
        local c,ch=chapterSelected(); if not ch then return end
        local ids={} for _,r in ipairs(assignList) do if assignIDs[r.id] then ids[#ids+1]=r.id end end
        local ok,e=ST.moveScenesToChapter(c,ch.id,ids)
        if not ok then notice(e); return end
        assign:Hide(); U.draw(); showChapters()
    end)
    a(assign,"Cancel",379,-468,350,function() assign:Hide(); showChapters() end)
    ca=a(cm,"Move scenes here",412,-443,224,function()
        local c,ch=chapterSelected(); if not ch then return end
        assignList={}; assignIDs={}; assignOffset=0
        for _,r in ipairs(c.scenes) do if ST.chapterFor(c,r.id)~=ch then assignList[#assignList+1]=r end end
        U.showModal(assign); redrawAssign()
    end)
    a(cm,"New scene here",646,-443,224,function()
        local c,ch=chapterSelected(); if not ch then return end
        cm:Hide(); ST.newChapterScene(ch.id)
    end)
    a(cm,"New chapter",15,-478,185,function() editChapter(nil) end)
    a(cm,"Adventure hub",213,-478,185,function() cm:Hide(); refreshHub(chapterCampaign) end)
    chapterHorizon=a(cm,"Chapter illustrations",412,-478,224,function()
        local c,ch=chapterSelected()
        local b=QuietHorizonRPBridge
        if not c or not ch or type(b)~="table" or b.version~=1 or b.edition~=ST.edition then return end
        local ok,e=ST.call(b.open,"Chapter",ch.id,c.id)
        if ok then cm:Hide();U.frame:Hide() else notice(e or "Quiet Horizon unavailable.") end
    end)
    chapterHorizon:Hide()
    a(cm,"Close",646,-478,224,function() cm:Hide() end)
    cm:HookScript("OnHide",function() chDetail:ClearFocus() end)
    openChapters=function(id)
        local c=U.camp(); if U.view()=="Player" or not c then return end
        chapterCampaign=c.id; chapterID=ST.chapter(c,id) and id or c.activeChapter
        local _,i=ST.chapter(c,chapterID); chapterOffset=math.floor(((i or 1)-1)/10)*10
        showChapters(); return true
    end

    -- Compact Player-only local bookmarks. Shared invite/progress comes later.
    local pm=modal(706,518,"My adventures | Personal bookmarks")
    local personalID,personalOffset= nil,0
    local pdetail=text(pm,300,-94,390,225)
    local pinfo=lab(pm,"Track your group's chapter manually. No GM records or automatic sync.",16,-43,"GameFontHighlightSmall"); pinfo:SetWidth(670)
    local pcount=lab(pm,"",16,-69,"GameFontHighlightSmall")
    local pRows,pp,pn,pedit,premove
    local pe=modal(706,460,"Personal adventure bookmark")
    local fields={}
    for i,v in ipairs({{"title","Adventure name"},{"group","Group (optional)"},{"chapter","Current chapter / scene"}}) do
        lab(pe,v[2],16,-43-(i-1)*52); fields[v[1]]=U.box(pe,21,-60-(i-1)*52,669,25,100,false)
    end
    local pstate=U.cycle(pe,ST.playthroughStates,16,-222,250)
    lab(pe,"Personal notes (not shared)",16,-258); fields.notes=U.scrollBox(pe,16,-276,674,116,12000,false,true)
    local pError=lab(pe,"",16,-405,"GameFontHighlightSmall"); pError:SetWidth(674)
    local editPersonalID
    local function drawPersonal()
        local list=ST.personalAdventures()
        personalOffset=math.min(personalOffset,math.max(0,math.floor((#list-1)/10)*10))
        local r=ST.find(list,personalID) or list[1]; personalID=r and r.id
        pcount:SetText(pageCount(list,personalOffset,10))
        paintRows(pRows,list,personalOffset,personalID,function(v) return short(v.title,28) end)
        U.setBox(pdetail,r and (r.title.."\nGroup: "..(r.group~="" and r.group or "(none)").."\nStatus: "..r.status.."\nChapter: "..(r.chapter~="" and r.chapter or "(not set)").."\n\n"..r.notes) or "No personal adventure bookmarks yet. Add one to remember where your group left off.")
        U.enable(pp,personalOffset>0); U.enable(pn,personalOffset+10<#list); U.enable(pedit,r~=nil); U.enable(premove,r~=nil)
    end
    local function showPersonal() U.showModal(pm); drawPersonal() end
    local function openPersonalEdit(id)
        editPersonalID=id
        local r=ST.find(ST.personalAdventures(),id)
        U.showModal(pe)
        for k,f in pairs(fields) do U.setBox(f,r and r[k] or "") end
        pstate:SetValue(r and r.status or "Not started"); pError:SetText("")
    end
    a(pe,"Save bookmark",16,-428,330,function()
        local raw={status=pstate.value}; for k,f in pairs(fields) do raw[k]=f:GetText() end
        local r,e=ST.savePersonalAdventure(raw,editPersonalID)
        if not r then pError:SetText(plain(e)); return end
        personalID=r.id
        local _,i=ST.find(ST.personalAdventures(),r.id); personalOffset=math.floor((i-1)/10)*10
        pe:Hide(); showPersonal()
    end)
    a(pe,"Cancel",360,-428,330,function() pe:Hide(); showPersonal() end)
    pe:HookScript("OnHide",function() for _,f in pairs(fields) do f:ClearFocus() end end)
    pRows=pageRows(pm,16,-94,273,10,function(r) personalID=r.id; drawPersonal() end)
    pp=a(pm,"<",16,-439,64,function() personalOffset=math.max(0,personalOffset-10); drawPersonal() end)
    pn=a(pm,">",225,-439,64,function() personalOffset=personalOffset+10; drawPersonal() end)
    a(pm,"New bookmark",300,-336,390,function() openPersonalEdit(nil) end)
    pedit=a(pm,"Edit / update chapter",300,-369,390,function() openPersonalEdit(personalID) end)
    premove=a(pm,"Remove bookmark",300,-402,390,function()
        local id=personalID
        U.ask("Remove this personal bookmark? Journal entries remain in All adventures. No GM records are affected.",function() ST.deletePersonalAdventure(id); personalID=nil; showPersonal() end)
    end)
    a(pm,"Open adventure journal",300,-435,390,function() ST.journalUI.open(personalID) end)
    a(pm,"Close",300,-474,390,function() pm:Hide() end)
    pm:HookScript("OnHide",function() pdetail:ClearFocus() end)

    local gmButtons={}
    gmButtons[1]=a(U.frame,"Adventures",350,-12,140,function() if U.allow() then refreshHub() end end)
    gmButtons[2]=a(U.frame,"Chapters",497,-12,90,function() if U.allow() then openChapters() end end)
    gmButtons[3]=a(U.frame,"Resume",594,-12,91,function() local c=U.camp(); if U.allow() and c then U.switchCampaign(c.id,true) end end)
    for _,b in ipairs(gmButtons) do b:SetFrameLevel(U.frame:GetFrameLevel()+12); b:Hide() end
    local personal=a(U.playerNav,"My adventures",0,-128,126,function() if U.allow() and U.view()=="Player" then showPersonal() end end)
    ST.bookmark(personal)
    return {
        layout=function(c,isPlayer)
            for _,b in ipairs(gmButtons) do if isPlayer then b:Hide() else b:Show() end end
            U.enable(gmButtons[2],c~=nil)
            U.enable(gmButtons[3],resumable(c))
        end,
        openChapter=function(id) if U.allow() and U.camp() and ST.chapter(U.camp(),id) then return openChapters(id) end return false,"Chapter unavailable." end,
        open=function() if U.view()~="Player" and U.allow() then refreshHub() end end,
        personal=function() if U.view()=="Player" and U.allow() then showPersonal() end end,
    }
end
