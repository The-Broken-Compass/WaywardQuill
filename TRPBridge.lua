local _,ST=...
-- Read-only optional TRP3 bridge. No profile requests, writes, or additional wire messages.
local function tbl(v) return ST.safe(v) and type(v)=="table" and v or {} end
local function api()
    if not ST.db or not ST.db.settings.trp3 then return {} end
    return tbl(TRP3_API)
end
local function plain(v,max)
    if not ST.safe(v) or type(v)~="string" then return "" end
    return ST.clean(v:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("|H.-|h(.-)|h","%1"):gsub("|",""):gsub("{/?[%w]+:[^}]*}",""):gsub("{/?[%w]+}",""),max)
end
local function idValid(id)
    return ST.safe(id) and type(id)=="string" and #id>0 and #id<=160 and not id:find("[%z\1-\31|]")
end
local function snapshot(raw,localProfile)
    raw=tbl(raw); local p=tbl(raw.player); if not next(p) then p=raw end
    local ch,character=tbl(p.characteristics),tbl(p.character)
    local out={name=ST.clean(plain(ch.FN,100).." "..plain(ch.LN,100),100),title=plain(ch.FT,200),race=plain(ch.RA,100),class=plain(ch.CL,100),occupation=plain(ch.OC,100),currently=plain(character.CU,600),icon=ST.sheetIcon(ch.IC),status="Unknown"}
    if out.title=="" then out.title=plain(ch.TI,200) end
    if ST.safe(character.RP) then
        if character.RP==1 then out.status="IC" elseif character.RP==2 then out.status="OOC" end
    end
    local physical={}
    for _,v in ipairs({{"Age",ch.AG},{"Height",ch.HE},{"Weight",ch.WE},{"Eyes",ch.EC}}) do
        local x=plain(v[2],100); if x~="" then physical[#physical+1]=v[1]..": "..x end
    end
    out.appearance=table.concat(physical,"; ")
    if localProfile then
        local about=tbl(p.about); local t1,t2=tbl(about.T1),tbl(about.T2)
        local function body(v) if not ST.safe(v) then return "" end; return plain(type(v)=="table" and v.TX or v,5000) end
        local text={}
        if ST.safe(about.TE) and about.TE==1 then text[#text+1]=body(t1)
        elseif ST.safe(about.TE) and about.TE==2 then
            local ph,ps=body(t2.PH),body(t2.PS)
            if ph~="" then text[#text+1]="Physical description:\n"..ph end
            if ps~="" then text[#text+1]="Personality:\n"..ps end
        end
        out.description=table.concat(text,"\n\n")
        local traits={}
        for _,trait in ipairs(tbl(tbl(p.misc).PS)) do
            local v=tbl(trait); local l,r=plain(v.LT,80),plain(v.RT,80)
            if l=="" then l=plain(v.L,80) end; if r=="" then r=plain(v.R,80) end
            if l~="" and r~="" then traits[#traits+1]=l.." / "..r end
            if #traits>=16 then break end
        end
        out.traits=table.concat(traits,"; ")
    end
    return out
end
local function nativeCurrent(summaryOnly)
    local ok,out=pcall(function()
        local p=tbl(api().profile)
        local raw=ST.call(p.getPlayerCurrentProfile)
        if type(raw)~="table" then return end
        local r=snapshot(raw,not summaryOnly)
        local id=ST.call(p.getPlayerCurrentProfileID) or tbl(ST.call(p.getPlayerCharacter)).profileID
        r.profileName=plain(raw.profileName,100)
        -- Default profiles have session-specific IDs. Never use them for permanent links.
        if idValid(id) and id:sub(-1)~="*" and ST.call(p.isDefaultProfile,id)~=true then r.id=id end
        return r
    end)
    return ok and out or nil
end
function ST.trpCurrent(summaryOnly)
 local r=nativeCurrent(summaryOnly);if r then r.provider='TRP3';return r end
 if not ST.db or not ST.db.settings.trp3 or (ST.messagingRestricted and ST.messagingRestricted()) or not ST.ProfileReader then return end
 local v=ST.ProfileReader.read(nil,true);if v then v.icon=ST.sheetIcon(v.icon);if summaryOnly then v.description=nil;v.history=nil end;return v end
end
local function add(lines,k,v) if v and v~="" then lines[#lines+1]=k..": "..v end end
function ST.trpIdentity(r)
    local lines={}
    add(lines,"Name",r.name); add(lines,"Title",r.title); add(lines,"Race",r.race); add(lines,"Class",r.class); add(lines,"Occupation",r.occupation); add(lines,"Appearance",r.appearance); add(lines,"Personality traits",r.traits)
    if r.description and r.description~="" then lines[#lines+1]="\nAbout:\n"..r.description end
    return ST.clean(table.concat(lines,"\n"),12000)
end
function ST.trpDraft(r)
    if not r then return nil,"No readable RP profile. You can still create sheets manually." end
    local title=r.name~="" and r.name or r.profileName~="" and r.profileName or "New roleplay character"
    local parts={}; for _,v in ipairs({r.race,r.class,r.occupation}) do if v~="" then parts[#parts+1]=v end end
    return {title=title,concept=ST.clean(table.concat(parts," / "),300),identity=ST.trpIdentity(r),icon=r.icon}
end
function ST.trpLinked(info)
    local id=info and info.id
    if not id then return nil end
    local p=ST.db.player
    return ST.find(p.sheets,p.trpLinks[id])
end
function ST.trpSheetProfile(sheetID)
    local p=ST.db.player
    for id,s in pairs(p.trpLinks) do if s==sheetID then return id end end
end
function ST.trpUnlinkSheet(sheetID)
    local p=ST.db.player
    for id,s in pairs(p.trpLinks) do if s==sheetID then p.trpLinks[id]=nil end end
    if p.readySheet==sheetID and ST.setReadySheet then ST.setReadySheet(nil,false) end
end
function ST.trpLinkSheet(sheetID,profileID)
    local p=ST.db.player; local r=ST.trpCurrent(true)
    if not r or not r.id or r.id~=profileID then return nil,"Select the same named TRP3 profile before linking." end
    if not ST.find(p.sheets,sheetID) then return nil,"Save a sheet first." end
    local old=p.trpLinks[profileID]
    if old and old~=sheetID then ST.trpUnlinkSheet(old) end
    ST.trpUnlinkSheet(sheetID); p.trpLinks[profileID]=sheetID
    return true
end
function ST.trpCreateSheet(info,draft)
    local now=ST.trpCurrent(true)
    if not now or now.id~=info.id or now.name~=info.name or now.profileName~=info.profileName or now.provider~=info.provider then return nil,"TRP3 profile changed. Preview it again." end
    local existing=ST.trpLinked(now); if existing then return nil,"This profile already has a linked sheet." end
    local r,e=ST.saveSheet(draft)
    if r and now.id then ST.trpLinkSheet(r.id,now.id) end
    return r,e
end
function ST.trpCanShareSheet(id)
    local p=ST.db.player; local r=ST.find(p.sheets,id)
    if not r then return nil,"Choose a saved sheet first." end
    local link=ST.trpSheetProfile(r.id)
    local active=(link or p.trpAuto) and ST.trpCurrent(true)
    if link and (not active or active.id~=link) then return nil,"Switch to this sheet's linked TRP3 profile first." end
    if p.trpAuto and active and active.id and ST.trpLinked(active)~=r then return nil,"Auto-follow is on. Link or choose the active profile's sheet, or turn auto-follow off." end
    return true
end
function ST.trpReadySheet()
    local p=ST.db.player; if not p.readyShare or not ST.trpCanShareSheet(p.readySheet) then return nil end
    return ST.find(p.sheets,p.readySheet)
end
function ST.trpHasSheet()
    local p=ST.db.player; local active=p.trpAuto and ST.trpCurrent(true)
    if active and active.id then return ST.trpLinked(active)~=nil end
    return #p.sheets>0
end
local function nativeRemote(name)
    if not ST.safe(name) or type(name)~="string" or name=="" then return nil end
    if ST.messagingRestricted() then return nil end
    local ok,out=pcall(function()
        local r=tbl(api().register)
        if ST.call(r.isIDIgnored,name)==true or ST.call(r.isUnitIDKnown,name)==false then return end
        local data=ST.call(r.getUnitIDCurrentProfile,name)
        local id=tbl(ST.call(r.getUnitIDCharacter,name)).profileID
        if type(data)=="string" then id=data; data=ST.call(r.getProfile,id) end
        if type(data)~="table" and idValid(id) then data=ST.call(r.getProfile,id) end
        if type(data)~="table" then return end
        local v=snapshot(data,false); v.id=idValid(id) and id or nil
        return v
    end)
    return ok and out or nil
end
function ST.trpRemote(name)
 if not ST.db or not ST.db.settings.trp3 or ST.messagingRestricted() then return end
 local P=ST.ProfileReader;if P and P.ignored(name) then return end
 local r=nativeRemote(name);if r and r.name~='' then r.provider='TRP3';return r end
 if ST.edition=='Forever' and P then for _,alias in ipairs(P.keys(name)) do if alias~=name then local v=nativeRemote(alias);if v and v.name~='' then v.provider='TRP3';return v end end end end
 if P then local v=P.read(name,false);if v then v.icon=ST.sheetIcon(v.icon);return v end end
 return r
end
function ST.trpOpenProfile(name)
    local r=ST.trpRemote(name); local a=api()
    if not r or not r.id or type(tbl(a.register).openPageByProfileID)~="function" then return nil,"No cached TRP3 profile is available." end
    local ok=pcall(function()
        a.register.openPageByProfileID(r.id)
        if type(tbl(a.navigation).openMainFrame)=="function" then a.navigation.openMainFrame() end
    end)
    return ok or nil,not ok and "TRP3 could not open that profile." or nil
end
function ST.characterCards(c)
    local list,by={},{}
    local function addCard(name,source,actor,ready)
        local key=name and ST.readyNameKey(name) or actor and "actor:"..actor.id
        if not key then return end
        local r=by[key]
        if not r then
            if #list>=100 then return end
            r={id=key,gameName=name,title=name or actor.title,sources={}}
            by[key]=r; list[#list+1]=r
        end
        r.sources[#r.sources+1]=source; r.actor=actor or r.actor; r.ready=ready or r.ready
    end
    for _,n in ipairs(ST.readyGroup()) do addCard(n,"Group") end
    local target=ST.target(); if target then addCard(target.gameName,"Target") end
    for _,r in ipairs(c and c.actors or {}) do if r.kind=="Player" then addCard(r.gameName~="" and r.gameName or nil,"Encounter roster",r) end end
    for _,r in ipairs(ST.ready.rows) do addCard(r.title,"Last ready check",nil,r) end
    for _,r in ipairs(list) do
        r.rp=ST.trpRemote(r.gameName)
        if r.rp and r.rp.name~="" then r.title=r.rp.name elseif r.actor then r.title=r.actor.title end
    end
    return list
end
function ST.cardText(r)
    if not r then return "Target a player, join a group, add a player to the encounter roster, or run Ready Check. TRP3 is optional." end
    local lines={}
    add(lines,"Game character",r.gameName or "(manual encounter actor)")
    add(lines,"Source",table.concat(r.sources,", "))
    if r.rp then
        add(lines,"Profile provider",r.rp.provider); add(lines,"RP name",r.rp.name); add(lines,"Title",r.rp.title); add(lines,"Race",r.rp.race); add(lines,"Class",r.rp.class); add(lines,"Occupation",r.rp.occupation); add(lines,"Appearance",r.rp.appearance); add(lines,"Currently",r.rp.currently); add(lines,"Roleplay status (cached)",r.rp.status)
    else lines[#lines+1]="RP profile unavailable; game identity still works." end
    add(lines,"Last ready response",r.ready and r.ready.status or "Not checked")
    if r.actor then add(lines,"Optional encounter",r.actor.hp.."/"..r.actor.maxHP.." | "..r.actor.status) end
    lines[#lines+1]="\nCached roleplay information may be out of date. Shared sheets require explicit consent."
    return table.concat(lines,"\n")
end
local function notePrefix(r) return "[Character card: "..ST.clean(r.gameName and ST.readyNameKey(r.gameName) or r.id,140).."] " end
function ST.cardNotes(c,r)
    local list={}; local prefix=notePrefix(r)
    local legacy=ST.edition=="Forever" and r.gameName and ST.readyNameKey(r.gameName)
    legacy=legacy and ("[Character card: "..legacy:gsub(" ","-").."] ")
    for _,n in ipairs(c.recap) do if n.visibility=="Private" then
        if n.text:sub(1,#prefix)==prefix then list[#list+1]=n.text:sub(#prefix+1)
        elseif legacy and n.text:sub(1,#legacy)==legacy then list[#list+1]=n.text:sub(#legacy+1) end
    end end
    return ST.clean(table.concat(list,"\n\n"),12000)
end
function ST.cardNote(c,r,text)
    text=ST.clean(text,11700)
    if not c or not r or text=="" then return nil,"Choose a campaign and enter a private note." end
    return ST.addRecap(c,notePrefix(r)..text,"Private")
end
