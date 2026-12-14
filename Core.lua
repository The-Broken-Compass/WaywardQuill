local addonName,ST=...
-- The packager replaces @project-version@ with the release tag; the UI adds its own "v".
ST.version=("@project-version@"):gsub("^v","")
-- Each edition's TOC names it in ## X-Edition: Retail or Forever.
ST.edition=(C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata)(addonName,"X-Edition") or "Forever"
ST.limits={campaigns=24,scenes=80,npcs=80,actors=40,recap=180,checks=60,encounters=30,modules=24,text=12000}
function ST.safe(v) return not (issecretvalue and issecretvalue(v)) end
function ST.trim(v)
    if not ST.safe(v) or type(v)~="string" then return "" end
    return (v:gsub("^%s+",""):gsub("%s+$",""))
end
function ST.clean(v,max)
    if not ST.safe(v) or type(v)~="string" then return "" end
    v=v:gsub("\r\n","\n"):gsub("\r","\n"):gsub("[%z\1-\8\11\12\14-\31\127]","")
    if #v>max then
        while max>0 and v:byte(max+1)>=128 and v:byte(max+1)<192 do max=max-1 end
        v=v:sub(1,max)
    end
    return ST.trim(v)
end
function ST.plain(v) return ST.safe(v) and type(v)=="string" and v:gsub("|","||") or "" end
function ST.call(fn,...)
    if not ST.safe(fn) or type(fn)~="function" then return nil end
    for i=1,select("#",...) do if not ST.safe(select(i,...)) then return nil end end
    local ok,a,b=pcall(fn,...)
    if ok and ST.safe(a) and ST.safe(b) then return a,b end
end
-- Forever names are first name + surname, never Name-Realm. A hyphenated
-- two-component spelling is accepted as a legacy alias, not a realm guess.
function ST.networkName(name)
    if not ST.safe(name) or type(name)~="string" or #name>100 or name=="" or name:find("[%c|,:;]") then return nil end
    if ST.edition=="Forever" then
        local a,b=name:match("^([^%s%-]+) ([^%s%-]+)$")
        if not a then a,b=name:match("^([^%s%-]+)%-([^%s%-]+)$") end
        if a and b then return a.." "..b end
        return nil
    end
    if name:find("%s") then return nil end
    local realm=ST.call(GetNormalizedRealmName)
    if not name:find("-",1,true) and type(realm)=="string" and realm~="" then name=name.."-"..realm end
    return name
end
function ST.networkKey(name)
    local n=ST.networkName(name); return n and n:lower()
end
function ST.networkUnit(unit)
    local n,r=ST.call(UnitFullName,unit)
    if ST.edition=="Forever" then
        return ST.networkName(ST.call(GetUnitName,unit,true)) or ST.networkName(n) or
            (type(n)=="string" and type(r)=="string" and ST.networkName(n.." "..r)) or nil
    end
    if type(n)~="string" or n=="" then return nil end
    if type(r)=="string" and r~="" and not n:find("-",1,true) then n=n.."-"..r end
    return ST.networkName(n)
end
-- Retail requires a known-unlocked predicate. Forever also supports clients
-- without that predicate; if it exists but fails or reports a lock, refuse.
function ST.messagingRestricted()
    local predicate=C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
    if ST.edition=="Forever" and ST.safe(predicate) and predicate==nil then return false end
    return ST.call(predicate)~=false
end
function ST.now() return time() end
function ST.print(s)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cffd7b986The Wayward Quill:|r "..ST.plain(s)) end
end
local function fields(raw,definition)
    local out={}
    for k,n in pairs(definition) do out[k]=ST.clean(raw[k],n) end
    return out
end
ST.fieldSpec={
    campaign={title=100,setting=150,premise=12000,notes=12000},
    scene={title=100,location=150,narration=12000,notes=12000,labelA=80,labelB=80,nextA=36,nextB=36},
    npc={title=100,role=150,description=12000,dialogue=12000,notes=12000},
    actor={title=100,status=80,gameName=100,kind=16},
    recap={text=12000}
}
local function integer(n,lo,hi)
    n=tonumber(n)
    if not n or n~=math.floor(n) or n<lo or n>hi then return nil end
    return n
end
ST.integer=integer
function ST.init()
    if type(StorytellersToolkitDB)~="table" then StorytellersToolkitDB={} end
    local d=StorytellersToolkitDB
    if type(d.campaigns)~="table" then d.campaigns={} end
    if type(d.settings)~="table" then d.settings={} end
    if d.settings.trp3==nil then d.settings.trp3=true end
    d.serial=integer(d.serial,0,999999999) or 0
    d.schema=3 ST.db=d
    if ST.migrateContent then for _,c in ipairs(d.campaigns) do ST.migrateContent(c) end end
    if ST.initPlayer then ST.initPlayer() end
    if ST.questList then ST.questList() end
end
function ST.find(list,id)
    if type(list)~="table" then return nil end
    for i,e in ipairs(list) do if e.id==id then return e,i end end
end
function ST.campaign(id) return ST.find(ST.db.campaigns,id) end
function ST.id()
    ST.db.serial=ST.db.serial+1
    return "st:"..ST.now()..":"..ST.db.serial
end
function ST.newCampaign(raw)
    if #ST.db.campaigns>=ST.limits.campaigns then return nil,"Campaign limit reached." end
    local c=fields(raw or {},ST.fieldSpec.campaign)
    if c.title=="" then return nil,"Enter a campaign title." end
    c.id=ST.id() c.created=ST.now() c.scenes={} c.npcs={} c.actors={} c.recap={}
    c.activeScene="" c.round=1 c.turn="" c.started=false c.session=1
    if ST.migrateContent then ST.migrateContent(c) end
    table.insert(ST.db.campaigns,c)
    return c
end
function ST.saveCampaign(c,raw)
    if not c or not ST.campaign(c.id) then return nil,"Select a campaign." end
    local v=fields(raw,ST.fieldSpec.campaign)
    if v.title=="" then return nil,"Campaign title required." end
    for k,val in pairs(v) do c[k]=val end
    return c
end
function ST.deleteCampaign(id)
    local _,index=ST.find(ST.db.campaigns,id)
    if not index then return false end
    table.remove(ST.db.campaigns,index) return true
end
local collections={scene="scenes",npc="npcs",actor="actors"}
function ST.record(c,kind,id) return c and collections[kind] and ST.find(c[collections[kind]],id) end
function ST.upsert(c,kind,raw,id)
    if not c or not ST.campaign(c.id) or not collections[kind] then return nil,"Choose a campaign." end
    local list=c[collections[kind]]
    local old=id and ST.find(list,id)
    if id and not old then return nil,"Record no longer exists." end
    if not old and #list>=ST.limits[collections[kind]] then return nil,"Record limit reached." end
    local v=fields(raw,ST.fieldSpec[kind])
    if v.title=="" then return nil,"A name or title is required." end
    if kind=="scene" then
        for _,k in ipairs({"nextA","nextB"}) do
            if v[k]~="" and (v[k]==id or not ST.record(c,"scene",v[k])) then return nil,"Choose an existing different scene for each branch." end
        end
    elseif kind=="actor" then
        v.kind=(v.kind=="NPC" or v.kind=="Player") and v.kind or "Other"
        v.maxHP=integer(raw.maxHP,1,99999)
        v.hp=integer(raw.hp,0,v.maxHP or 0)
        v.initiative=integer(raw.initiative,-999,999)
        if not v.maxHP or not v.hp or not v.initiative then return nil,"Use whole numbers: HP 0 to max (1-99999), initiative -999 to 999." end
    end
    if old then
        for k,val in pairs(v) do old[k]=val end
        return old
    end
    v.id=ST.id()
    table.insert(list,v)
    if kind=="scene" and c.activeScene=="" then c.activeScene=v.id end
    return v
end
function ST.remove(c,kind,id)
    if not c or not collections[kind] then return false end
    local list=c[collections[kind]]
    local _,i=ST.find(list,id)
    if not i then return false end
    if kind=="actor" and c.turn==id then
        -- Move to the next surviving participant, or end if nobody remains.
        local order=ST.order(c) local nextId
        for j,a in ipairs(order) do if a.id==id then nextId=order[j+1] and order[j+1].id; break end end
        if not nextId and #order>1 then nextId=order[1].id; c.round=c.round+1 end
        c.turn=nextId or "" if #order<=1 then c.started=false end
    end
    table.remove(list,i)
    if kind=="scene" then
        for _,s in ipairs(list) do
            if s.nextA==id then s.nextA="" end
            if s.nextB==id then s.nextB="" end
        end
        if c.activeScene==id then c.activeScene=list[1] and list[1].id or "" end
    end
    if ST.unlinkContent then ST.unlinkContent(c,kind,id) end
    return true
end
function ST.activate(c,id)
    if not ST.record(c,"scene",id) then return nil,"Choose an existing scene." end
    c.activeScene=id return ST.record(c,"scene",id)
end
function ST.follow(c,id,branch)
    local scene=ST.record(c,"scene",id)
    if not scene or (branch~="A" and branch~="B") then return nil,"Select a scene and branch." end
    if c.activeScene~=id then return nil,"Set this scene active before following a branch." end
    local nextId=scene["next"..branch]
    if nextId=="" then return nil,"This branch is not linked yet." end
    return ST.activate(c,nextId)
end
function ST.order(c)
    local out={}
    for _,a in ipairs(c.actors) do out[#out+1]=a end
    table.sort(out,function(a,b)
        if a.initiative~=b.initiative then return a.initiative>b.initiative end
        local an,bn=a.title:lower(),b.title:lower()
        if an~=bn then return an<bn end
        return a.id<b.id
    end)
    return out
end
function ST.startEncounter(c)
    local order=ST.order(c)
    if #order==0 then return nil,"Add participants first." end
    if c.started then return nil,"Encounter is already running." end
    c.started=true c.round=1 c.turn=order[1].id return order[1]
end
function ST.endEncounter(c) c.started=false c.turn="" c.round=1 return true end
function ST.nextTurn(c)
    if not c.started then return nil,"Start an encounter first." end
    local order=ST.order(c)
    for i,a in ipairs(order) do
        if a.id==c.turn then
            if i==#order then c.round=c.round+1 i=0 end
            c.turn=order[i+1].id return order[i+1]
        end
    end
    ST.endEncounter(c) return nil,"No active turn. Restart the encounter."
end
function ST.adjustHP(c,id,delta)
    local a=ST.record(c,"actor",id)
    delta=integer(delta,-99999,99999)
    if not a or not delta then return nil,"Select a participant and enter a whole number." end
    a.hp=math.max(0,math.min(a.maxHP,a.hp+delta)) return a
end
function ST.addRecap(c,text,visibility)
    text=ST.clean(text,ST.limits.text)
    if not c or text=="" then return nil,"Enter recap text." end
    if visibility~="Public" and visibility~="Private" then return nil,"Choose recap visibility." end
    if #c.recap>=ST.limits.recap then return nil,"Recap limit reached. Export a backup or remove an older entry." end
    local e={id=ST.id(),text=text,visibility=visibility,session=c.session,created=ST.now()}
    table.insert(c.recap,e) return e
end
function ST.removeRecap(c,id)
    local _,i=ST.find(c.recap,id) if not i then return false end
    table.remove(c.recap,i) return true
end
function ST.newSession(c)
    c.session=c.session+1 return c.session
end
function ST.publicRecap(c,session)
    local out={}
    for _,r in ipairs(c.recap) do
        if r.visibility=="Public" and (not session or r.session==session) then out[#out+1]=r.text end
    end
    -- No campaign title, NPC secrets, notes or private entries are automatically copied.
    return table.concat(out,"\n\n")
end
ST.channels={"SAY","EMOTE","PARTY","RAID","GUILD"}
local valid={SAY=true,EMOTE=true,PARTY=true,RAID=true,GUILD=true}
function ST.channelAllowed(ch)
    if not ST.safe(ch) or type(ch)~="string" or not valid[ch] then return nil,"Choose a channel." end
    if ST.messagingRestricted() then return nil,"Chat is restricted or unavailable right now." end
    if ch=="PARTY" and ST.call(IsInGroup)~=true then return nil,"You are not in a party." end
    if ch=="RAID" and ST.call(IsInRaid)~=true then return nil,"You are not in a raid." end
    if ch=="GUILD" and ST.call(IsInGuild)~=true then return nil,"You are not in a guild." end
    return true
end
function ST.passages(text)
    -- Account for literal pipe escaping before the chat API's byte cap.
    text=ST.clean(text,ST.limits.text+102)
    local out={}
    for line in (text.."\n"):gmatch("(.-)\n") do
        line=ST.trim(line)
        while #ST.plain(line)>240 do
            local n=math.min(#line,240)
            while n>0 and (line:byte(n+1) and line:byte(n+1)>=128 and line:byte(n+1)<192 or #ST.plain(line:sub(1,n))>240) do n=n-1 end
            local space=line:sub(1,n):match("^.*()%s")
            if space and space>math.floor(n/2) then n=space-1 end
            if n<1 then break end
            out[#out+1]=ST.trim(line:sub(1,n)) line=ST.trim(line:sub(n+1))
        end
        if line~="" then out[#out+1]=line end
    end
    return out
end
-- Composer accepts only an explicit public projection. No notes are ever selected.
function ST.publicText(c,kind,id)
    if kind=="scene" then local s=ST.record(c,"scene",id); return s and s.narration or "" end
    if kind=="npc" then
        local n=ST.record(c,"npc",id)
        if not n or n.dialogue=="" then return "" end
        return n.title..": "..n.dialogue
    end
    if kind=="recap" then
        local r=ST.find(c.recap,id)
        return r and r.visibility=="Public" and r.text or ""
    end
    return ""
end
function ST.sendPassage(text,ch)
    local ok,err=ST.channelAllowed(ch)
    if not ok then return nil,err end
    if not ST.safe(text) or type(text)~="string" or text=="" or #ST.plain(text)>240 or text:find("[\r\n]") then return nil,"Invalid or overlong passage." end
    local fn=(C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    if not ST.safe(fn) or type(fn)~="function" then return nil,"Chat API unavailable." end
    local success,result=pcall(fn,ST.plain(text),ch)
    if not success or not ST.safe(result) or result==false or (type(result)=="number" and result~=0) then return nil,"Chat was refused." end
    return true
end
function ST.saveRecap(c,id,text,visibility)
    local r=ST.find(c.recap,id)
    text=ST.clean(text,ST.limits.text)
    if not r or text=="" then return nil,"Enter recap text." end
    if visibility~="Public" and visibility~="Private" then return nil,"Choose recap visibility." end
    r.text=text r.visibility=visibility return r
end


-- Collection-owned button factory: flat surfaces, readable text and native highlight/disabled states.
function ST.styleButton(b)
    if not (b and b.SetNormalTexture and b.SetPushedTexture and b.SetDisabledTexture and b.SetHighlightTexture and b.SetNormalFontObject) then return b end
    local prefix="Interface\\AddOns\\StorytellersToolkit\\Media\\BCButton"
    b:SetNormalTexture(prefix.."Normal");b:SetPushedTexture(prefix.."Pressed");b:SetDisabledTexture(prefix.."Disabled");b:SetHighlightTexture(prefix.."Hover","BLEND")
    b:SetNormalFontObject("GameFontHighlightSmall")
    if b.SetHighlightFontObject then b:SetHighlightFontObject("GameFontHighlightSmall") end
    if b.SetDisabledFontObject then b:SetDisabledFontObject("GameFontDisableSmall") end
    return b
end
function ST.newButton(parent)
    if type(CreateFrame)~="function" then return end
    local b=CreateFrame("Button",nil,parent)
    if not (b.SetNormalFontObject and b.SetNormalTexture and b.SetPushedTexture and b.SetDisabledTexture and b.SetHighlightTexture) then if b.Hide then b:Hide() end;return CreateFrame("Button",nil,parent,"UIPanelButtonTemplate") end
    if not (b.CreateFontString and b.SetFontString) then if b.Hide then b:Hide() end;return CreateFrame("Button",nil,parent,"UIPanelButtonTemplate") end
    local text=b:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    text:SetPoint("LEFT",b,"LEFT",4,0);text:SetPoint("RIGHT",b,"RIGHT",-4,0)
    if text.SetDrawLayer then text:SetDrawLayer("OVERLAY",7) end
    if text.SetJustifyH then text:SetJustifyH("CENTER") end
    if text.SetWordWrap then text:SetWordWrap(false) end
    b:SetFontString(text)
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
    if b.EnableMouse then b:EnableMouse(true) end
    return ST.styleButton(b)
end

-- Decorative book surfaces and bookmark-shaped navigation. Never capture mouse input.
function ST.bookmark(b)
    if not (b and b.SetNormalTexture and b.SetPushedTexture and b.SetDisabledTexture and b.SetHighlightTexture) then return b end
    local p="Interface\\AddOns\\StorytellersToolkit\\Media\\BCBookmark"
    b:SetNormalTexture(p.."Normal");b:SetPushedTexture(p.."Pressed");b:SetDisabledTexture(p.."Disabled");b:SetHighlightTexture(p.."Hover","BLEND")
    return b
end
-- Each independent window must composite as a unit. Without native top-level
-- behavior, children of two DIALOG-strata books can render interleaved.
-- Leave parent alpha, camera state, other addons and saved drafts untouched.
function ST.stackWindow(f)
    if not f or f.bcWindowStack then return end
    f.bcWindowStack=true
    local top=false
    if type(f.SetToplevel)=="function" then
        local ok,result=pcall(f.SetToplevel,f,true);top=ok and result~=false
    end
    if type(f.SetFlattensRenderLayers)=="function" then
        pcall(f.SetFlattensRenderLayers,f,true)
    end
    -- SetToplevel raises on click/show and implicitly flattens on supported
    -- clients. Explicit Raise on opening also covers older implementations.
    local function raise(self)
        if type(self.Raise)=="function" then pcall(self.Raise,self) end
    end
    if type(f.HookScript)=="function" then
        f:HookScript("OnShow",raise)
        if not top then f:HookScript("OnMouseDown",raise) end
    end
end
-- Nine-slice leather cover and leaf edges; never stretch the border into the content.
local function fixedBookTrim(f,path)
    if not f.CreateTexture then return end
    local cut={0,40/512,472/512,1};local slices={}
    for y=1,3 do for x=1,3 do
        local t=f:CreateTexture(nil,"BACKGROUND",nil,1)
        t:SetTexture(path);t:SetTexCoord(cut[x],cut[x+1],cut[y],cut[y+1]);slices[#slices+1]=t
    end end
    local function layout()
        local edge=f:GetHeight()<100 and 8 or 16
        local left={{"TOPLEFT",0},{"TOPLEFT",edge},{"TOPRIGHT",-edge}}
        local right={{"TOPLEFT",edge},{"TOPRIGHT",-edge},{"TOPRIGHT",0}}
        local top={{"TOPLEFT",0},{"TOPLEFT",-edge},{"BOTTOMLEFT",edge}}
        local bottom={{"TOPLEFT",-edge},{"BOTTOMLEFT",edge},{"BOTTOMLEFT",0}}
        for y=1,3 do for x=1,3 do
            local t=slices[(y-1)*3+x];t:ClearAllPoints()
            local function anchor(point,h,v)
                local horizontal=h[1]:find("RIGHT",1,true) and "RIGHT" or "LEFT"
                local vertical=v[1]:find("BOTTOM",1,true) and "BOTTOM" or "TOP"
                t:SetPoint(point,f,vertical..horizontal,h[2],v[2])
            end
            anchor("TOPLEFT",left[x],top[y]);anchor("BOTTOMRIGHT",right[x],bottom[y])
        end end
    end
    f.bcTrimLayout=layout;layout()
    if f.HookScript then f:HookScript("OnSizeChanged",layout) end
end
function ST.bookGutter(f,x,top,bottom,width)
    if not f or not f.CreateTexture then return end
    if not f.bcGutter then
        local t=f:CreateTexture(nil,"BACKGROUND",nil,2)
        t:SetTexture("Interface\\AddOns\\StorytellersToolkit\\Media\\BCBinding.tga")
        t:SetTexCoord(0,1,0,1);f.bcGutter=t
        f:HookScript("OnSizeChanged",function(self,_,h)
            if self.bcGutterConfig and h>self.bcGutterConfig[1]+self.bcGutterConfig[2]+12 then t:Show() else t:Hide() end
        end)
    end
    local t=f.bcGutter
    if not x then f.bcGutterConfig=nil;t:Hide();return end
    f.bcGutterConfig={top,bottom};t:ClearAllPoints();t:SetPoint("TOPLEFT",f,"TOPLEFT",x-width/2,-top)
    t:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",x+width/2,bottom)
    if f:GetHeight()>top+bottom+12 then t:Show() else t:Hide() end
end
-- A dedicated facing leaf for bookmarks, fixed to the real navigation column.
function ST.bookLeaf(f,x,top,bottom,width)
    if not f or not f.CreateTexture then return end
    if not f.bcLeaf then
        local t=f:CreateTexture(nil,"BACKGROUND",nil,2)
        t:SetTexture("Interface\\AddOns\\StorytellersToolkit\\Media\\BCLeaf.tga");f.bcLeaf=t
        if f.HookScript then f:HookScript("OnSizeChanged",function(self,_,h)
            local b=self.bcLeafBounds;if b and h>b[1]+b[2]+12 then t:Show() else t:Hide() end
        end) end
    end
    local t=f.bcLeaf
    if not x then f.bcLeafBounds=nil;t:Hide();return end
    f.bcLeafBounds={top,bottom};t:ClearAllPoints();t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-top)
    t:SetPoint("BOTTOMRIGHT",f,"BOTTOMLEFT",x+width,bottom)
    if f:GetHeight()>top+bottom+12 then t:Show() else t:Hide() end
end
-- Colophon occupies unused bookmark-leaf space, not the editable page.
function ST.bookColophon(f,x,y,size)
    if not f or not f.CreateTexture then return end
    if not f.bcColophon then
        local t=f:CreateTexture(nil,"BACKGROUND",nil,3)
        t:SetTexture("Interface\\AddOns\\StorytellersToolkit\\Media\\BCColophon.tga");f.bcColophon=t
        if f.HookScript then f:HookScript("OnSizeChanged",function(self,_,h) if h<100 then t:Hide() elseif self.bcColophonEnabled then t:Show() end end) end
    end
    local t=f.bcColophon;f.bcColophonEnabled=x~=nil
    if not x then t:Hide();return end
    t:ClearAllPoints();t:SetPoint("TOPLEFT",f,"TOPLEFT",x,y);t:SetSize(size,size);t:Show()
end
function ST.bookWindow(f,kind)
    if not f or f.bcBook then return end
    f.bcBook=true
    ST.stackWindow(f)
    local path="Interface\\AddOns\\StorytellersToolkit\\Media\\".."BookPage.tga"
    if f.SetBackdrop and f.SetBackdropColor then
        f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",tile=false});f:SetBackdropColor(.045,.065,.075,1)
    end
    -- A solid backdrop avoids a second stretched border beneath the fixed trim.
    pcall(fixedBookTrim,f,path)
    -- On clients exposing animations, a fading page-edge accent suggests turning a page.
    -- No layout or content is animated; no per-frame Lua work or capture interference.
    if not (f.CreateTexture and f.CreateAnimationGroup) then return end
    local ok=pcall(function()
        local t=f:CreateTexture(nil,"BACKGROUND",nil,4)
        t:SetPoint("TOPLEFT",f,"TOPLEFT",17,-17);t:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-17,17)
        t:SetColorTexture(0.859,0.733,0.455,0.12);t:Hide()
        local g=t:CreateAnimationGroup();local a=g:CreateAnimation("Alpha");a:SetFromAlpha(1);a:SetToAlpha(0);a:SetDuration(.18)
        g:SetScript("OnFinished",function() t:Hide();t:SetAlpha(1) end)
        f.bcPageTurn=function()
            if type(GetCVarBool)=="function" then local ok,v=pcall(GetCVarBool,"reducedMotion");if ok and v==true then return end end
            g:Stop();t:SetAlpha(1);t:Show();g:Play()
        end
        f:HookScript("OnShow",function() f.bcPageTurn() end)
        f:HookScript("OnHide",function() g:Stop();t:Hide() end)
    end)
end
