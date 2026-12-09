local _,ST=...
-- Reusable GM-only dialogs, deliberately separates preview and native export.
function ST.buildExtendedUI(U,page)
    local a,lab=U.action,U.label
    local function modal(w,h,name) local m=U.modal(w,h,name); U.registerModal(m); return m end
    local menu=modal(675,462,"Extended quest workshop")
    local status=lab(menu,"",16,-43,"GameFontHighlight"); status:SetWidth(640)
    local preview=modal(730,540,"Review Extended creation")
    local previewText=U.scrollBox(preview,16,-75,698,360,ST.backupLimit,true,true)
    local previewStatus=lab(preview,"",16,-45,"GameFontHighlightSmall"); previewStatus:SetWidth(690)
    local current,plan
    local function review(s,e)
        if not s then U.inform(e); return end
        local p,err=ST.extendedPreview(s)
        if not p then U.inform(err); return end
        U.showModal(preview)
        current,plan=s,p
        U.setBox(previewText,p)
        local _,msg=ST.extendedStatus()
        previewStatus:SetText(ST.plain(msg))
    end
    a(preview,"Copy native import",16,-450,225,function()
        if not current then return end
        local code,id=ST.extendedExport(current)
        if not code then previewStatus:SetText(ST.plain(id)); U.inform(id); return end
        U.showText(code,"TRP3 EXTENDED QUICK OBJECT IMPORT | Review and confirm in Extended. New export = new ID; reimporting the same string may replace that native object.",false)
    end)
    a(preview,"Copy build plan",254,-450,225,function()
        if plan then U.showText(plan,"CREATOR BUILD PLAN | Plain text reference, NOT an import string.",false) end
    end)
    a(preview,"Close",492,-450,220,function() preview:Hide() end)
    lab(preview,"Native imports require your approval in Extended; nothing is created or activated here.",16,-485,"GameFontHighlightSmall")
    preview:HookScript("OnHide",function() U.setBox(previewText,""); current=nil; plan=nil end)

    local edit=modal(700,490,"Create roleplay asset")
    local editType
    local editLabel=lab(edit,"",16,-43,"GameFontHighlight")
    lab(edit,"Item / document name",16,-73)
    local name=U.box(edit,20,-91,660,25,100,false)
    lab(edit,"Icon filename or numeric texture ID (optional)",16,-127)
    local icon=U.box(edit,20,-145,660,25,100,false)
    lab(edit,"Public description / readable text",16,-183)
    local body=U.scrollBox(edit,16,-203,668,206,12000,false,true)
    a(edit,"Preview asset",16,-429,320,function()
        local s,e=ST.extendedAsset(editType,name:GetText(),body:GetText(),icon:GetText())
        if not s then U.inform(e); return end
        review(s)
    end)
    a(edit,"Cancel",350,-429,334,function() edit:Hide() end)
    edit:HookScript("OnHide",function() U.setBox(name,""); U.setBox(icon,""); U.setBox(body,""); editType=nil end)
    local function new(kind)
        U.showModal(edit); editType=kind
        editLabel:SetText(kind=="Document" and "A readable inventory item with a paged document." or "A simple roleplay inventory item with no effects.")
    end
    local npc=modal(730,570,"Prepare NPC customization")
    local npcInfo=lab(npc,"Existing game NPC ID is needed for native export. Leave blank for a manual plan.",16,-43,"GameFontHighlightSmall")
    npcInfo:SetWidth(698)
    local function field(caption,x,y,w,max)
        lab(npc,caption,x,y,"GameFontHighlightSmall"); return U.box(npc,x+5,y-17,w-5,25,max,false)
    end
    local npcName=field("RP name",16,-73,342,100)
    local npcID=field("Game NPC ID (optional)",372,-73,342,12)
    local target=a(npc,"Use target ID",574,-71,140,function()
        local id,e=ST.extendedTargetNPCID()
        if id then U.setBox(npcID,id) else npcInfo:SetText(ST.plain(e)) end
    end)
    target:SetHeight(20)
    local npcRole=field("Title / role",16,-128,342,150)
    local npcIcon=field("Icon filename or texture ID (optional)",372,-128,342,100)
    lab(npc,"PUBLIC description (tooltip)",16,-188,"GameFontHighlightSmall")
    local npcDesc=U.scrollBox(npc,16,-206,698,126,12000,false,true)
    lab(npc,"PUBLIC dialogue (manual cutscene plan only)",16,-346,"GameFontHighlightSmall")
    local npcDialogue=U.scrollBox(npc,16,-364,698,130,12000,false,true)
    a(npc,"Preview NPC",16,-521,342,function()
        local spec,e=ST.extendedNPC(npcName:GetText(),npcRole:GetText(),npcDesc:GetText(),npcDialogue:GetText(),npcID:GetText(),npcIcon:GetText())
        if not spec then npcInfo:SetText(ST.plain(e)); return end
        review(spec)
    end)
    a(npc,"Cancel",372,-521,342,function() npc:Hide() end)
    npc:HookScript("OnHide",function() for _,e in ipairs({npcName,npcID,npcRole,npcIcon,npcDesc,npcDialogue}) do e:ClearFocus() end end)
    local function newNPC(r)
        U.showModal(npc)
        npcInfo:SetText("Existing game NPC ID is needed for native export. Leave blank for a manual plan.")
        U.setBox(npcName,r and r.title or ""); U.setBox(npcRole,r and r.role or "")
        U.setBox(npcDesc,r and r.description or ""); U.setBox(npcDialogue,r and r.dialogue or "")
        U.setBox(npcID,""); U.setBox(npcIcon,"")
    end
    local questAssetContext
    local function quest(module,linear)
        local c=U.camp()
        if not c then U.inform("Select a campaign first."); return end
        if module then
            if #c.modules==0 then U.inform("Save a module first."); return end
            U.choose(c.modules,nil,function(r) review(ST.extendedQuest(c,r.id,linear)) end)
        else review(ST.extendedQuest(c,nil,linear)) end
    end
    a(menu,"New roleplay item",16,-100,310,function() new("Item") end)
    a(menu,"New readable document",348,-100,310,function() new("Document") end)
    a(menu,"Convert saved handout",16,-137,642,function()
        local c=U.camp()
        if not c or #c.handouts==0 then U.inform("Save a handout first."); return end
        U.choose(c.handouts,nil,function(r) review(ST.extendedHandout(c,r.id)) end)
    end)
    a(menu,"New NPC customization",16,-175,310,function()
        local q=questAssetContext
        newNPC(q and q.giver~="" and {title=q.giver,role="Quest giver",dialogue=q.dialogue} or nil)
    end)
    a(menu,"Convert saved cast",348,-175,310,function()
        local c=U.camp()
        if not c or #c.npcs==0 then U.inform("Save a cast member first, or create a new NPC."); return end
        U.choose(c.npcs,nil,function(r)
            newNPC({title=r.title,role=r.role,dialogue=r.dialogue})
            npcInfo:SetText("Saved cast name and public dialogue loaded. Write a new public description; GM reference is excluded.")
        end)
    end)
    a(menu,"Quest handout as item",16,-212,642,function()
        local q=questAssetContext
        if not q or q.handout=="" then U.inform("Choose a quest with a saved handout, or create a new item."); return end
        review(ST.extendedAsset("Document",q.handoutTitle,q.handout,""))
    end)
    lab(menu,"QUEST DRAFTS | Map scenes, objectives and handouts",16,-257,"GameFontNormalLarge")
    a(menu,"Campaign quest draft",16,-282,310,function() quest(false,false) end)
    a(menu,"Module quest draft",348,-282,310,function() quest(true,false) end)
    lab(menu,"LINEAR MANUAL QUEST | Only unbranched scenes, Interact to advance",16,-326,"GameFontHighlightSmall")
    a(menu,"Linear from campaign",16,-348,310,function() quest(false,true) end)
    a(menu,"Linear from module",348,-348,310,function() quest(true,true) end)
    lab(menu,"Review all public content; verify NPC IDs. Branches, dialogue and rewards remain manual.",16,-390,"GameFontHighlightSmall")
    a(menu,"Close",16,-420,642,function() menu:Hide() end)
    local function open(q)
        questAssetContext=q
        local _,msg=ST.extendedStatus(); status:SetText(ST.plain(msg)); U.showModal(menu)
    end
    a(page.right,"Extended quest workshop",15,-456,315,function()
        if U.allow() then open(nil) end
    end)
    lab(page.right,"Optional: build RP items, NPCs, documents and quests.",345,-460,"GameFontHighlightSmall")
    return {open=open,newNPC=newNPC,review=review}
end
