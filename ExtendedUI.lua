local _,ST=...
-- Reusable GM-only dialogs, deliberately separates preview and native export.
function ST.buildExtendedUI(U,page)
    local a,lab=U.action,U.label
    local function modal(w,h,name) local m=U.modal(w,h,name); U.registerModal(m); return m end
    local menu=modal(675,400,"Extended quest workshop")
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
    lab(menu,"QUEST DRAFTS | Map scenes, objectives and handouts",16,-190,"GameFontNormalLarge")
    a(menu,"Campaign quest draft",16,-218,310,function() quest(false,false) end)
    a(menu,"Module quest draft",348,-218,310,function() quest(true,false) end)
    lab(menu,"LINEAR MANUAL QUEST | Only unbranched scenes, Interact to advance",16,-266,"GameFontHighlightSmall")
    a(menu,"Linear from campaign",16,-290,310,function() quest(false,true) end)
    a(menu,"Linear from module",348,-290,310,function() quest(true,true) end)
    lab(menu,"Review all public content. Branches, NPC bindings, rewards and dice remain manual.",16,-333,"GameFontHighlightSmall")
    a(menu,"Close",16,-358,642,function() menu:Hide() end)
    a(page.right,"Extended quest workshop",15,-456,315,function()
        if not U.allow() then return end
        local _,msg=ST.extendedStatus(); status:SetText(ST.plain(msg)); U.showModal(menu)
    end)
    lab(page.right,"Optional: build RP items, documents and quests.",345,-460,"GameFontHighlightSmall")
end
