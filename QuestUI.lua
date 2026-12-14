local _,ST=...
-- Quest-first GM authoring. The overview is intentionally small; the
-- objective editor and optional details are separate reusable dialogs.
function ST.buildQuestUI(U)
    local page=U.page
    local a,lab=U.action,U.label
    local function modal(w,h,title) local m=U.modal(w,h,title); U.registerModal(m); return m end
    local function current() return not U.isNew() and ST.quest(U.selected()) or nil end
    local function select(q) U.select(q and q.id or nil,q==nil); U.dirty(false); U.draw() end
    local function status(s) U.inform(s) end
    local overview=U.form(page,{
        {"title","Quest name",15,-42,322,nil,100},
        {"location","Location / setting (optional)",350,-42,323,nil,150},
        {"hook","PUBLIC quest hook | Why should the party act?",15,-96,658,136,12000}
    })
    local help=lab(page.right,"1. Write the hook   2. Add objectives   3. Write endings and review",15,-12,"GameFontHighlightSmall")
    help:SetWidth(658)
    local function saveOverview()
        local old=current()
        local q,e
        if old then q,e=ST.patchQuest(old.id,U.raw(page)) else q,e=ST.saveQuest(U.raw(page)) end
        if not q then status(e); return end
        select(q); status("Quest saved. Add objectives and endings when ready.")
        return q
    end
    local function savedOnly()
        if not U.allow() then return end
        local q=current()
        if not q then status("Save a quest first."); return end
        return q
    end
    local summary=lab(page.right,"",15,-299,"GameFontHighlightSmall")
    summary:SetWidth(658)
    local summaryBody=U.scrollBox(page.right,15,-322,658,112,16000,true,false)
    page.fields[#page.fields+1]=summaryBody
    local function description(q)
        if not q then return "Start with a hook. Try the guided tutorial or turn a permitted Campfire Tales entry into a quest." end
        local lines={}
        local credit=ST.questCredit(q); if credit~="" then lines[#lines+1]=credit end
        for i,o in ipairs(q.objectives) do
            lines[#lines+1]=i..". "..o.title.." ["..o.kind..(o.optional and ", optional" or "").."]"
                .."  |  Complete: "..ST.questRouteName(q,o.complete).."  |  Alternate: "..ST.questRouteName(q,o.alternate)
        end
        local issues=ST.questIssues(q)
        if #issues>0 then lines[#lines+1]="\nNEXT STEPS"
            for _,e in ipairs(issues) do lines[#lines+1]="- "..e end
        else lines[#lines+1]="\nReady to playtest or build into an adventure." end
        return table.concat(lines,"\n")
    end

    -- Modal editors never create a global draft lock. They keep their own
    -- unsaved inputs until Save, or an explicit Cancel/Discard.
    local objective=modal(920,574,"Quest objectives")
    local objectiveStatus=lab(objective,"",278,-505,"GameFontHighlightSmall"); objectiveStatus:SetWidth(620)
    local oid,qid,localDirty
    local rows,editors={},{}
    local function mark() localDirty=true end
    local function textBox(p,caption,x,y,w,max,h)
        lab(p,caption,x,y,"GameFontHighlightSmall")
        local e=h and U.scrollBox(p,x,y-18,w,h,max,false,true) or U.box(p,x+5,y-17,w-5,25,max,false)
        return e
    end
    local function tracked(e)
        editors[#editors+1]=e
        e:HookScript("OnTextChanged",function(_,user) if user==true and objective:IsShown() then mark() end end)
        return e
    end
    local title=tracked(textBox(objective,"Objective name",278,-44,626,100))
    local task=tracked(textBox(objective,"PUBLIC task / scene prompt",278,-97,626,4000,105))
    local notes=tracked(textBox(objective,"GM notes / secrets (optional)",278,-230,626,4000,72))
    lab(objective,"Objective type",278,-331,"GameFontHighlightSmall")
    lab(objective,"Resolution (optional)",468,-331,"GameFontHighlightSmall")
    lab(objective,"Requirement",692,-331,"GameFontHighlightSmall")
    local kind=U.cycle(objective,ST.questTypes,278,-346,180,mark)
    local dieLabel,dcLabel,dice,dc,method
    local function diceVisibility()
        local localDice=method.value=="Local dice"
        for _,w in ipairs({dieLabel,dcLabel,dice,dc}) do if localDice then w:Show() else w:Hide() end end
    end
    method=U.cycle(objective,ST.questMethods,468,-346,214,function() mark(); diceVisibility() end)
    local alt,complete,optional
    local routes={}
    local function showRoute(b,value)
        b.value=value
        local q=ST.quest(qid)
        b:SetText(ST.plain(ST.clean(ST.questRouteName(q,value),38)).."  >")
    end
    local function cycleRoute(b)
        local i=1; for k,v in ipairs(routes) do if v==b.value then i=k; break end end
        showRoute(b,routes[i%#routes+1]); mark()
    end
    optional=U.cycle(objective,{"Required","Optional"},692,-346,212,function(v)
        mark(); if v=="Optional" and alt.value=="failure" then showRoute(alt,"next") end
    end)
    dieLabel=lab(objective,"Optional local dice",278,-380,"GameFontHighlightSmall")
    dcLabel=lab(objective,"DC (optional; at least)",590,-380,"GameFontHighlightSmall")
    dice=tracked(U.box(objective,283,-397,288,25,100,false))
    dc=tracked(U.box(objective,595,-397,309,25,10,false))
    lab(objective,"On complete",278,-430,"GameFontHighlightSmall")
    lab(objective,"On alternate / skip",599,-430,"GameFontHighlightSmall")
    complete=U.button(objective,"Next objective",278,-449,306,function(self) cycleRoute(self) end)
    alt=U.button(objective,"Alternate ending",599,-449,305,function(self) cycleRoute(self) end)
    lab(objective,"Freeform is the default. Routes go forward; an optional skip follows Alternate.",278,-480,"GameFontHighlightSmall")
    local function objNotice(s) objectiveStatus:SetText(ST.plain(s or "")) end
    local function maySwitch()
        if localDirty then objNotice("Save or discard this objective before switching."); return false end
        return true
    end
    local loadObjective
    local function refreshRows()
        local q=ST.quest(qid)
        for i,b in ipairs(rows) do
            local o=q.objectives[i]; b.entry=o
            if o then
                b:SetText(ST.plain(i..". "..ST.clean(o.title,26))); b:Show()
                if o.id==oid then b:LockHighlight() else b:UnlockHighlight() end
            else b:Hide() end
        end
    end
    loadObjective=function(id)
        local q=ST.quest(qid); if not q then objective:Hide(); return end
        local o,index=ST.find(q.objectives,id); oid=o and o.id or nil
        local r=o or {kind="Investigate",method="Freeform",complete="next",alternate="failure"}
        for k,e in pairs({title=title,task=task,notes=notes,dice=dice,dc=dc}) do U.setBox(e,r[k] or "") end
        kind:SetValue(r.kind); method:SetValue(r.method); optional:SetValue(r.optional and "Optional" or "Required")
        routes={"next","success","failure"}
        if index then for i=index+1,#q.objectives do routes[#routes+1]=q.objectives[i].id end end
        showRoute(complete,r.complete); showRoute(alt,r.alternate); diceVisibility()
        localDirty=false
        refreshRows()
        objNotice(o and ("Editing objective "..index.." of "..#q.objectives..".") or "New objective. Name and task are the essentials.")
    end
    for i=1,ST.questObjectiveLimit do
        rows[i]=U.button(objective,"",16,-82-(i-1)*28,245,function(self)
            if self.entry and maySwitch() then loadObjective(self.entry.id) end
        end)
    end
    a(objective,"+ Objective",16,-43,245,function()
        if not maySwitch() then return end
        if #ST.quest(qid).objectives>=ST.questObjectiveLimit then objNotice("12-objective limit reached."); return end
        loadObjective(nil)
    end)
    local function move(delta)
        if not oid or not maySwitch() then return end
        local q,e=ST.moveQuestObjective(qid,oid,delta); if not q then objNotice(e); return end
        loadObjective(oid); U.draw()
    end
    a(objective,"Move up",16,-430,119,function() move(-1) end)
    a(objective,"Move down",142,-430,119,function() move(1) end)
    a(objective,"Remove objective",16,-465,245,function()
        if not oid or not maySwitch() then return end
        local questID,stepID=qid,oid
        U.ask("Remove this objective? Existing route links must be changed first.",function()
            local q,e=ST.deleteQuestObjective(questID,stepID)
            if not q then status(e); return end
            qid=questID; U.draw(); U.showModal(objective); loadObjective(q.objectives[1] and q.objectives[1].id)
        end)
    end)
    a(objective,"Save objective",278,-533,242,function()
        local r={title=title:GetText(),task=task:GetText(),notes=notes:GetText(),kind=kind.value,method=method.value,
            dice=dice:GetText(),dc=dc:GetText(),optional=optional.value=="Optional",complete=complete.value,alternate=alt.value}
        local q,e=ST.saveQuestObjective(qid,r,oid)
        if not q then objNotice(e); return end
        loadObjective(e); U.draw(); objNotice("Objective saved. Add another or return to the quest.")
    end)
    a(objective,"Discard changes",530,-533,177,function() loadObjective(oid) end)
    a(objective,"Done / close",717,-533,187,function()
        if maySwitch() then objective:Hide(); U.draw() end
    end)
    objective:HookScript("OnHide",function()
        for _,e in ipairs(editors) do e:ClearFocus() end
        localDirty=false
    end)
    local function openObjectives(q)
        qid=q.id; U.showModal(objective); loadObjective(q.objectives[1] and q.objectives[1].id)
    end

    -- Ending is the only required detail for a complete quest. Everything
    -- else is optional, including an NPC, prerequisite, handout and GM notes.
    local details=modal(700,620,"Quest details and endings")
    local detailStatus=lab(details,"",16,-549,"GameFontHighlightSmall")
    detailStatus:SetWidth(668)
    local detailID
    local detailFields={
        author=textBox(details,"Quest creator credit (optional)",16,-43,325,100),
        giver=textBox(details,"Quest giver / NPC name (optional)",359,-43,325,100),
        prerequisites=textBox(details,"Prerequisites (optional; rules, setting, group)",16,-101,668,2000),
        success=textBox(details,"PUBLIC success ending (required to play)",16,-157,325,4000,100),
        failure=textBox(details,"PUBLIC alternate ending (optional)",359,-157,325,4000,100),
        dialogue=textBox(details,"NPC opening dialogue (optional)",16,-288,325,3000,100),
        handout=textBox(details,"PUBLIC handout / clue text (optional)",359,-288,325,6000,100),
        notes=textBox(details,"PRIVATE GM notes (optional)",16,-418,325,4000,105),
        handoutTitle=textBox(details,"Handout title (optional)",359,-418,325,100)
    }
    local detailsHint=lab(details,"Only the hook, objectives, and success ending are required.",359,-476,"GameFontHighlightSmall"); detailsHint:SetWidth(325); detailsHint:SetWordWrap(true)
    a(details,"Save details",16,-578,325,function()
        local patch={} for k,e in pairs(detailFields) do patch[k]=e:GetText() end
        local q,e=ST.patchQuest(detailID,patch)
        if not q then detailStatus:SetText(ST.plain(e)); return end
        details:Hide(); select(q); status("Details saved.")
    end)
    a(details,"Cancel",359,-578,325,function() details:Hide() end)
    details:HookScript("OnHide",function() for _,e in pairs(detailFields) do e:ClearFocus() end end)
    local function openDetails(q)
        detailID=q.id
        U.showModal(details)
        for k,e in pairs(detailFields) do U.setBox(e,q[k] or "") end
        detailStatus:SetText("Save to keep changes. Cancel leaves your saved quest unchanged.")
    end

    -- Completed quest recap: author explicitly reviews only public text.
    local recap=modal(730,550,"Write public quest recap")
    local recapNotice=lab(recap,"",16,-42,"GameFontHighlightSmall")
    recapNotice:SetWidth(698); recapNotice:SetWordWrap(true)
    local recapTitle=textBox(recap,"Story title",16,-92,698,100)
    local recapAuthor=textBox(recap,"Retold by (optional)",16,-147,342,100)
    local recapPlace=textBox(recap,"Location (optional)",372,-147,342,100)
    local recapBody=textBox(recap,"PUBLIC story only | Review, rewrite and remove spoilers",16,-202,698,12000,200)
    local recapCredit=lab(recap,"",16,-432,"GameFontHighlightSmall")
    recapCredit:SetWidth(698); recapCredit:SetWordWrap(true)
    local recapContext,savedRecap
    local openDraft,saveRecapButton,appendSession
    local function openRecap(ctx)
        if not ctx then return end
        U.showModal(recap); recapContext=ctx; savedRecap=nil
        U.setBox(recapTitle,ST.clean(ctx.title,100)); U.setBox(recapAuthor,"")
        U.setBox(recapPlace,ST.clean(ctx.location,100)); U.setBox(recapBody,ctx.body or "")
        recapNotice:SetText(ctx.origin.." | "..ctx.outcome..". Rewrite the ending as an in-character tale. Only the text you explicitly save will be available in CFT.")
        recapCredit:SetText(ST.plain(ctx.credit~="" and ctx.credit or "No source credit recorded."))
        U.enable(openDraft,false); U.enable(saveRecapButton,true)
        if ctx.sessionPublic and ctx.sessionPublic~="" then appendSession:Show() else appendSession:Hide() end
    end
    local function saveRecap()
        local r,e=ST.saveQuestRecap(recapContext,{title=recapTitle:GetText(),body=recapBody:GetText(),
            author=recapAuthor:GetText(),location=recapPlace:GetText()})
        if not r then recapNotice:SetText(ST.plain(e)); return end
        savedRecap=r; U.enable(saveRecapButton,false)
        recapNotice:SetText("Public recap saved locally. Open a CFT draft or find it later with CFT > From Quill. Nothing has been transmitted.")
        U.enable(openDraft,ST.campfireBridge()~=nil)
    end
    appendSession=a(recap,"Add public session recap",489,-195,225,function()
        local body=recapBody:GetText()
        local combined=body.."\n\n"..(recapContext.sessionPublic or "")
        local credit=recapContext.credit or ""
        if #combined+(credit~="" and #credit+4 or 0)>12000 then
            recapNotice:SetText("The session is too long to append. Copy selected public passages from Recap instead."); return
        end
        U.setBox(recapBody,combined)
        savedRecap=nil; U.enable(openDraft,false); U.enable(saveRecapButton,true)
        appendSession:Hide()
        recapNotice:SetText("Saved PUBLIC session text added. Remove unrelated events and spoilers before saving.")
    end)
    appendSession:SetHeight(20)
    saveRecapButton=a(recap,"Save public recap",16,-495,226,saveRecap)
    openDraft=a(recap,"Open CFT draft",254,-495,226,function()
        if not savedRecap then return end
        local b=ST.campfireBridge()
        local ok,e
        if b then ok,e=ST.call(b.openRecap,savedRecap.id) end
        if ok then recap:Hide(); ST.toggle() else recapNotice:SetText(ST.plain(e or "Campfire Tales is unavailable. Your saved recap remains in Quill.")) end
    end)
    a(recap,"Close",492,-495,222,function() recap:Hide() end)
    for _,e in ipairs({recapTitle,recapAuthor,recapPlace,recapBody}) do
        e:HookScript("OnTextChanged",function(_,user)
            if user==true and recap:IsShown() then savedRecap=nil; U.enable(openDraft,false); U.enable(saveRecapButton,true) end
        end)
    end
    recap:HookScript("OnHide",function()
        for _,e in ipairs({recapTitle,recapAuthor,recapPlace,recapBody}) do e:ClearFocus() end
        recapContext=nil; savedRecap=nil
    end)

    -- Standalone local test runner. It snapshots the saved design and never
    -- mutates an authored quest, campaign, or multiplayer state.
    local review=modal(730,588,"Review and playtest quest")
    local reviewStatus=lab(review,"",16,-43,"GameFontHighlightSmall"); reviewStatus:SetWidth(698)
    local reviewBody=U.scrollBox(review,16,-73,698,244,18000,true,false)
    lab(review,"GM reference (not sent)",16,-325,"GameFontHighlightSmall")
    local reviewNotes=U.scrollBox(review,16,-345,698,76,10000,true,false)
    local run,reviewQuest
    local start,advance,alternate,skip,roll,prepare,ext,recapButton
    local publicText
    local function refreshReview()
        local q=reviewQuest
        if not q then return end
        local active=run and run.status=="In progress"
        local o,heading,body,gm
        if run then
            heading,body,gm,o=ST.questRunText(run)
            publicText=body
            U.setBox(reviewBody,heading.."\n\n"..body)
            U.setBox(reviewNotes,gm or "")
            reviewStatus:SetText(run.status.." | "..#run.history.." objective outcome(s) | "..ST.clean(q.title,45))
        else
            local issues=ST.questIssues(q)
            U.setBox(reviewBody,q.title.."\n"..q.hook.."\n\n"..description(q))
            U.setBox(reviewNotes,q.notes)
            publicText=nil
            reviewStatus:SetText(#issues==0 and "Ready to playtest. This local run does not send anything." or "Complete the suggested next steps before playtesting.")
        end
        U.enable(start,#ST.questIssues(q)==0)
        U.enable(advance,active)
        advance:SetText(run and run.current=="intro" and "Begin quest" or "Complete")
        U.enable(alternate,active and o~=nil)
        U.enable(skip,active and o~=nil and o.optional)
        U.enable(roll,active and o~=nil and o.method=="Local dice")
        U.enable(prepare,publicText~=nil and publicText~="")
        U.enable(ext,#ST.questIssues(q)==0)
        U.enable(recapButton,run~=nil and run.status~="In progress")
    end
    start=a(review,"Start / restart",16,-435,170,function()
        local r,e=ST.questRunStart(reviewQuest)
        if not r then reviewStatus:SetText(ST.plain(e)); return end
        run=r; refreshReview()
    end)
    local function step(choice)
        local r,e=ST.questRunStep(run,choice)
        if not r then reviewStatus:SetText(ST.plain(e)); return end
        refreshReview()
    end
    advance=a(review,"Complete",197,-435,170,function() step("complete") end)
    alternate=a(review,"Alternate",377,-435,170,function() step("alternate") end)
    skip=a(review,"Skip optional",557,-435,157,function() step("skip") end)
    roll=a(review,"Roll optional dice",16,-471,170,function()
        if not run then return end
        local _,_,_,o=ST.questRunText(run); if not o or o.method~="Local dice" then return end
        local r,e=ST.roll(o.dice,"Normal",o.dc)
        reviewStatus:SetText(ST.plain(r and r.text.." | Choose an outcome." or e))
    end)
    prepare=a(review,"Prepare passage",197,-471,170,function()
        if publicText then U.prepare(publicText,"Quest public text"); end
    end)
    local extended=modal(730,550,"Review TRP3 Extended quest draft")
    local extendedStatus=lab(extended,"",16,-43,"GameFontHighlightSmall"); extendedStatus:SetWidth(698)
    local extendedBody=U.scrollBox(extended,16,-75,698,378,ST.backupLimit,true,false)
    local spec,plan
    a(extended,"Copy native import",16,-471,225,function()
        if not spec then return end
        local code,e=ST.extendedExport(spec)
        if not code then extendedStatus:SetText(ST.plain(e)); return end
        U.showText(code,"EXTENDED QUICK OBJECT IMPORT | Review in Extended. Draft, not an automatically activated quest.",false)
    end)
    a(extended,"Copy build plan",254,-471,225,function()
        if plan then U.showText(plan,"EXTENDED BUILD PLAN | Plain text; not a native import string.",false) end
    end)
    a(extended,"Close",492,-471,222,function() extended:Hide() end)
    lab(extended,"Configure branches, NPC IDs and progression in Extended. Optional integration.",16,-509,"GameFontHighlightSmall")
    extended:HookScript("OnHide",function() U.setBox(extendedBody,""); spec=nil; plan=nil end)
    ext=a(review,"Extended draft",377,-471,170,function()
        local s,e=ST.questExtendedSpec(reviewQuest)
        if not s then reviewStatus:SetText(ST.plain(e)); return end
        local p,err=ST.extendedPreview(s)
        if not p then reviewStatus:SetText(ST.plain(err)); return end
        U.showModal(extended); spec=s; plan=p; U.setBox(extendedBody,p)
        local _,msg=ST.extendedStatus(); extendedStatus:SetText(ST.plain(msg))
    end)
    a(review,"Close",557,-471,157,function() review:Hide() end)
    recapButton=a(review,"Write public recap",16,-507,342,function()
        local ctx,e=ST.questRecapContext(run)
        if not ctx then reviewStatus:SetText(ST.plain(e)); return end
        openRecap(ctx)
    end)
    a(review,"Optional RP assets",372,-507,342,function()
        if ST.extendedUI then ST.extendedUI.open(reviewQuest) end
    end)
    lab(review,"No automatic rolls, narration, player requirements or live campaign edits.",16,-553,"GameFontHighlightSmall")
    local function openReview(q)
        if reviewQuest~=q then run=nil end
        reviewQuest=q; U.showModal(review); refreshReview()
    end

    local sourceModal=modal(730,540,"Create quest from Campfire Tales")
    local sourceInfo=lab(sourceModal,"",16,-43,"GameFontHighlightSmall"); sourceInfo:SetWidth(698)
    local sourceBody=U.scrollBox(sourceModal,16,-92,698,350,14000,true,false)
    local source
    a(sourceModal,"Create quest draft",16,-462,342,function()
        if not source then return end
        local q,e=ST.questFromCampfire(source)
        if not q then sourceInfo:SetText(ST.plain(e)); return end
        sourceModal:Hide(); select(q); status("Quest draft created. Customize the three suggested objectives and write your ending.")
    end)
    a(sourceModal,"Cancel",372,-462,342,function() sourceModal:Hide() end)
    lab(sourceModal,"Permitted content only; source credit retained. Private notes never copied.",16,-504,"GameFontHighlightSmall")
    sourceModal:HookScript("OnHide",function() source=nil; U.setBox(sourceBody,"") end)
    local sourcePicker=modal(650,506,"Choose a Campfire Tales entry")
    lab(sourcePicker,"Search saved adaptable tales and rumors",16,-42,"GameFontHighlightSmall")
    local search=U.box(sourcePicker,21,-59,395,25,100,false)
    local filter,prev,nextPage
    local sourceRows,sourceList={},{}
    local offset=0
    local sourceCount=lab(sourcePicker,"",16,-429,"GameFontHighlightSmall")
    local function chooseSource(s)
        U.showModal(sourceModal); source=s
        sourceInfo:SetText(ST.plain(s.kind.." | "..s.permission.." | Credit: "..(s.author~="" and s.author or "Uncredited")))
        U.setBox(sourceBody,s.title.."\n"..s.location.."\n\n"..s.body.."\n\nThis creates an editable hook and three suggested objectives. Review the source, then write your own ending.")
    end
    local function drawSources()
        local needle=ST.trim(search:GetText()):lower()
        local matching={}
        for _,r in ipairs(sourceList) do
            if (filter.value=="All" or filter.value==r.kind or (filter.value=="Quest hooks" and r.hook))
                and (needle=="" or (r.title.." "..r.location.." "..r.author):lower():find(needle,1,true)) then matching[#matching+1]=r end
        end
        offset=math.min(offset,math.max(0,math.floor((#matching-1)/10)*10))
        for i,row in ipairs(sourceRows) do
            local r=matching[offset+i]; row.entry=r
            if r then row:SetText(ST.plain((r.hook and "[Hook] " or "")..r.kind.." | "..ST.clean(r.title,58).." | "..r.permission)); row:Show()
            else row:Hide() end
        end
        sourceCount:SetText(#matching==0 and "No matching adaptable entries." or ("Showing "..(offset+1).." - "..math.min(#matching,offset+10).." of "..#matching))
        U.enable(prev,offset>0); U.enable(nextPage,offset+10<#matching)
    end
    filter=U.cycle(sourcePicker,{"All","Tale","Rumor","Quest hooks"},430,-60,204,function() offset=0; drawSources() end)
    for i=1,10 do sourceRows[i]=U.button(sourcePicker,"",16,-98-(i-1)*32,618,function(self)
        if self.entry then chooseSource(self.entry) end
    end) end
    prev=a(sourcePicker,"<",16,-461,110,function() offset=math.max(0,offset-10); drawSources() end)
    nextPage=a(sourcePicker,">",136,-461,110,function() offset=offset+10; drawSources() end)
    a(sourcePicker,"Cancel",466,-461,168,function() sourcePicker:Hide() end)
    search:HookScript("OnTextChanged",function(_,user) if user==true then offset=0; drawSources() end end)
    sourcePicker:HookScript("OnHide",function() search:ClearFocus(); sourceList={} end)
    local function fromCampfire()
        if not U.allow() then return end
        local hooks=ST.campfireHooks()
        if #hooks==0 then status("No adaptable tales or rumors. Learn or save a Public, Retelling or Anonymous entry in Campfire Tales."); return end
        sourceList=hooks; offset=0
        U.showModal(sourcePicker); U.setBox(search,""); filter:SetValue("All"); drawSources()
    end
    local guide=modal(730,550,"Guided quest tutorial")
    local guideText=U.scrollBox(guide,16,-47,698,425,14000,true,false)
    local tutorial=[[
YOUR FIRST QUEST | The Lantern at the Crossroads

A quest is a reason to act, a handful of meaningful tasks, and an ending.
You do not need a campaign, dice, TRP3, or an existing party to begin.
GM means storyteller; NPC means a fictional non-player character.
Public text is for players; GM notes are for you, not encrypted.
Load sample quest below to practice without risking existing designs.

1. STORY
Click + New. Give your quest a short name and an optional setting. In the
hook, explain what is happening and why the players might care. Think:
Who asks for help? What is at stake? Why now? Save the quest.

2. OBJECTIVES
Click Save & objectives. Add one action at a time. Keep tasks flexible:
"Find the missing lantern" is better than dictating exactly how players
must solve it. Try Talk, Investigate, and Choice. Name the action, write
the public prompt, and optionally add GM notes. Save each objective. A saved task should appear in the list; if you cannot
navigate, save or discard your draft first.
Freeform requires no dice. External/manual lets you use any ruleset.
Local dice accepts d20, 2d6+3, or other valid notation and an optional DC (difficulty threshold). d20 means one 20-sided die.
Dice never pick the story outcome for you. Complete goes to the next
objective or success ending. Alternate can fail forward to the next
objective, go to a later objective, or end differently. Optional steps
can be skipped via their Alternate route. Keep the first quest linear.

3. DETAILS & ENDINGS
Save & details. Write what changes when the party succeeds. Give an
alternate ending if they fail, compromise or leave. Neither must stop
future stories. Add an NPC, dialogue, clue/handout or prerequisites only
if they help. Save details.

4. REVIEW & PLAYTEST
Read the readiness checklist. Start a local playtest. Begin the quest,
try both outcomes, optional skips, and rerun. Prepare public passage
only if you want to confirm and narrate in chat. Nothing sends itself. Confirming the channel is not sending; click the
passage button separately only when your audience is ready.
An optional roll can inform your GM decision. Keep secrets in GM notes.

5. SHARE OR BUILD
Export a WQQ1 standalone quest (includes GM instructions; send only to
other storytellers). Import creates a separate copy. Export STK3 via the
build dialog if a group already uses modules. Build into a new adventure
to use the Run dashboard, or append a copy into a chosen campaign chapter.
The original design stays reusable. A local playtest is not a saved group
run. Keep the WQQ1 code private from players because it includes spoilers. Optional Extended draft creates a
creator plan or native import if the supported plugin is installed.

USING CAMPFIRE TALES
Choose From CFT. Pick a saved Public, Retelling or Anonymous tale/rumor;
review its prose and credit, then create the draft. Three editable
objective ideas appear. Change them to fit your group, decide what is
true in this retelling, and write the ending. Personal, Confidential
and Private entries cannot be adapted. Private notes are never read.
With both updated addons, mark a saved entry as a Quest hook in CFT,
or click Create quest to open this review directly. Related quests
lists your local adaptations, with their current names and readiness.
After reaching either ending in a playtest, click Write public recap.
At an ending scene in a locally built quest adventure, use Chronicles >
Recap > Quest recap. Review the story, optionally append saved public
session text, and Save public recap. Open CFT draft (or CFT > From Quill).
The draft starts Private. Review it and explicitly Save before sharing.

TRY IT
Load the sample below. Test it with a friend or by yourself. Then make
your own: a missing heirloom, a rumor of a haunted road, a disputed
letter, or a friendly festival rivalry. Aim for 2-4 objectives and one
interesting choice. Add optional detail after the basic story works.
]]
    U.setBox(guideText,tutorial)
    a(guide,"Load sample quest",16,-487,342,function()
        local q,e=ST.questExample()
        if not q then status(e); return end
        guide:Hide(); select(q); status("Sample loaded. Edit it freely or Review & playtest.")
    end)
    a(guide,"Close",372,-487,342,function() guide:Hide() end)

    local build=modal(690,276,"Use quest in an adventure")
    local buildInfo=lab(build,"",16,-44,"GameFontHighlightSmall"); buildInfo:SetWidth(658)
    local buildID
    a(build,"New adventure",16,-108,320,function()
        local id=buildID; local q=ST.quest(id); if not q then build:Hide(); return end
        U.ask("Create a new independent adventure from "..ST.clean(q.title,80).."? No existing campaign will be changed.",function()
            local fresh,e=ST.buildQuest((ST.quest(id)))
            if not fresh then status(e); return end
            ST.switchCampaign(fresh.id,false); ST.navigate("Run"); status("Quest adventure created. Review the first scene; send passages only when ready.")
        end)
    end)
    a(build,"Add to campaign chapter",352,-108,322,function()
        local id=buildID
        if #ST.db.campaigns==0 then buildInfo:SetText("No campaigns yet. Use New adventure."); return end
        U.choose(ST.db.campaigns,nil,function(c)
            ST.reconcileChapters(c)
            U.choose(c.chapters,nil,function(ch)
                local cid,chapter=c.id,ch.id
                U.ask("Add independent quest scenes, objectives and assets to "..ST.clean(c.title,55).." / "..ST.clean(ch.title,55).."? Existing progress remains.",function()
                    local dest,e=ST.buildQuest(ST.quest(id),ST.campaign(cid),chapter)
                    if not dest then status(e); return end
                    status("Quest added as a reusable module in the chosen chapter. Existing progress preserved.")
                end)
            end)
        end)
    end)
    a(build,"Export STK3 module",16,-148,320,function()
        local p,code=ST.questModule(ST.quest(buildID))
        if not p then buildInfo:SetText(ST.plain(code)); return end
        U.showText(code,"GM MODULE | Includes public text and GM guidance. Import in Library > Packages.",false)
    end)
    a(build,"Close",352,-148,322,function() build:Hide() end)
    lab(build,"A quest design remains independent. No existing scene or record is replaced.",16,-202,"GameFontHighlightSmall")
    local function openBuild(q)
        local v,e=ST.questReady(q); if not v then status(e); return end
        buildID=q.id; U.showModal(build)
        buildInfo:SetText(ST.plain(q.title.." | "..#q.objectives.." objectives | quest becomes scenes, a module, and linked assets."))
    end

    a(page.right,"Save quest",15,-263,205,saveOverview)
    a(page.right,"Save & objectives",236,-263,216,function()
        local q=saveOverview(); if q then openObjectives(q) end
    end)
    a(page.right,"Save & details",466,-263,207,function()
        local q=saveOverview(); if q then openDetails(q) end
    end)
    local reviewButton=a(page.right,"Review & playtest",15,-449,205,function() local q=savedOnly(); if q then openReview(q) end end)
    local exportButton=a(page.right,"Export quest",236,-449,216,function()
        local q=savedOnly(); if not q then return end
        local code,e=ST.exportQuest(q)
        if not code then status(e); return end
        U.showText(code,"WQQ1 | Standalone GM quest, including GM notes. Copy this entire string; share with storytellers only.",false)
    end)
    local buildButton=a(page.right,"Build into campaign",466,-449,207,function() local q=savedOnly(); if q then openBuild(q) end end)
    a(page.right,"From CFT",15,-489,153,fromCampfire)
    a(page.right,"Import quest",176,-489,155,function()
        if U.allow() then U.showText("","Paste a complete WQQ1 standalone quest. Review before creating an independent copy.", "quest") end
    end)
    a(page.right,"Guided tutorial",339,-489,166,function() if U.allow() then U.showModal(guide) end end)
    -- Import review is detached, with a human-readable preview before
    -- creating anything. It does not activate the quest or overwrite a design.
    local importPreview=modal(730,540,"Preview standalone quest import")
    local importStatus=lab(importPreview,"",16,-43,"GameFontHighlightSmall")
    importStatus:SetWidth(698)
    local importBody=U.scrollBox(importPreview,16,-82,698,368,ST.backupLimit,true,false)
    local importInput
    a(importPreview,"Cancel",16,-469,342,function() importPreview:Hide() end)
    a(importPreview,"Confirm",372,-469,342,function()
        if not importInput then return end
        local q,e=ST.importQuest(importInput)
        if not q then importStatus:SetText(ST.plain(e)); return end
        importPreview:Hide(); select(q); status("Quest imported as an independent copy.")
    end)
    lab(importPreview,"GM content, including secrets. Import never starts play or sends anything.",16,-510,"GameFontHighlightSmall")
    importPreview:HookScript("OnHide",function() importInput=nil; U.setBox(importBody,"") end)
    local function previewImport(input)
        local q,e=ST.inspectQuest(input); if not q then return nil,e end
        if #ST.questList()>=ST.questLimit then return nil,"Quest library is full. Nothing imported." end
        local out={q.title..(q.location~="" and (" | "..q.location) or ""),ST.questCredit(q),
            "PUBLIC HOOK\n"..q.hook,"QUEST CREATOR: "..(q.author~="" and q.author or "Uncredited"),
            "PREREQUISITES\n"..q.prerequisites}
        if q.giver~="" then out[#out+1]="QUEST GIVER: "..q.giver.."\n"..q.dialogue end
        for i,o in ipairs(q.objectives) do out[#out+1]=i..". "..o.title.." ["..o.kind.."/"..o.method..(o.optional and ", optional" or "").."]\n"..o.task
            .."\nComplete: "..ST.questRouteName(q,o.complete).." | Alternate: "..ST.questRouteName(q,o.alternate)
            ..(o.method=="Local dice" and ("\nDice: "..o.dice.." | DC: "..o.dc) or "")
            ..(o.notes~="" and ("\nGM notes: "..o.notes) or "") end
        out[#out+1]="SUCCESS ENDING\n"..q.success
        out[#out+1]="ALTERNATE ENDING\n"..q.failure
        if q.handout~="" then out[#out+1]="HANDOUT: "..q.handoutTitle.."\n"..q.handout end
        if q.notes~="" then out[#out+1]="PRIVATE GM NOTES\n"..q.notes end
        local preview=table.concat(out,"\n\n")
        if #preview>ST.backupLimit then preview=input end -- exact input always fits
        U.showModal(importPreview); importInput=input
        importStatus:SetText(#q.objectives.." objectives | "..(#ST.questIssues(q)==0 and "Ready to playtest" or "Draft").." | Import creates a separate copy.")
        U.setBox(importBody,preview)
        return true
    end
    local remove=a(page.right,"Delete quest",513,-489,160,function()
        local q=savedOnly(); if q then U.ask("Delete this quest design? Copies already built into campaigns remain.",function()
            ST.deleteQuest(q.id); select(nil); status("Quest design deleted.")
        end) end
    end)
    return {
        list=function() return ST.questList() end,
        row=function(q) return (#ST.questIssues(q)==0 and "[Ready] " or "[Draft] ")..ST.clean(q.title,27) end,
        fromCampfire=fromCampfire,previewImport=previewImport,openSource=chooseSource,
        openCampaignRecap=function(c)
            if not U.allow() then return end
            local ctx,e=ST.campaignQuestRecapContext(c)
            if not ctx then status(e); return end
            openRecap(ctx)
        end,
        draw=function()
            local q=not U.isNew() and (ST.quest(U.selected()) or ST.questList()[1])
            U.select(q and q.id or nil,not q)
            U.fill(page,q)
            local issues=q and ST.questIssues(q) or {}
            summary:SetText(q and (#q.objectives.." / 12 objectives | "..(#issues==0 and "Ready to playtest" or #issues.." next step(s)")) or "Your reusable quest design")
            U.setBox(summaryBody,description(q))
            U.enable(reviewButton,q~=nil); U.enable(exportButton,q~=nil); U.enable(buildButton,q~=nil and #issues==0); U.enable(remove,q~=nil)
        end
    }
end
