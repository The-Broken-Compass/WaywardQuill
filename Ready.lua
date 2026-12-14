local _,ST=...
-- Explicit DM checks, group/mutual-target scope, optional player-approved public projection.
-- Responses are transient; neither GM backups nor private player notes contain them.
local PREFIX="WQREADY1"
local R={rows={},requests={},queue={},lastCheck=0,seen={},nonce=0}
ST.ready=R
local function nameKey(s) return ST.networkKey(s) end
ST.readyNameKey=nameKey
local function unitName(unit)
    if ST.messagingRestricted() or ST.call(UnitIsPlayer,unit)~=true then return nil end
    return ST.networkUnit(unit)
end
local function selfName()
    if ST.messagingRestricted() then return nil end
    return nameKey(ST.networkUnit("player"))
end
function ST.readyGroup()
    local list,seen={},{}; local me=selfName()
    if not me then return list end
    local function add(unit)
        local n=unitName(unit); local k=nameKey(n)
        if k and k~=me and not seen[k] then seen[k]=true; list[#list+1]=n end
    end
    if ST.call(IsInRaid)==true then
        for i=1,math.min(40,tonumber(ST.call(GetNumGroupMembers)) or 40) do add("raid"..i) end
    elseif ST.call(IsInGroup)==true then for i=1,4 do add("party"..i) end end
    return list
end
local function permitted(sender)
    local me=selfName(); if not me then return false end
    local k=nameKey(sender); if not k or k==me then return false end
    for _,n in ipairs(ST.readyGroup()) do if nameKey(n)==k then return true end end
    return nameKey(unitName("target"))==k
end
-- Both clients use the same protocol. Forever retains the earlier legacy
-- registration/send API and successful nil-return convention; Retail
-- requires an explicit result and refuses unknown restriction state.
local function messagingAPI(key,legacy)
    local fn=C_ChatInfo and C_ChatInfo[key]
    if ST.edition=="Forever" and ST.safe(fn) and fn==nil then fn=legacy end
    if ST.safe(fn) and type(fn)=="function" then return fn end
end
function ST.readyRegister()
    R.registered=false
    local register=messagingAPI("RegisterAddonMessagePrefix",RegisterAddonMessagePrefix)
    if not register then return false end
    local ok,res=pcall(register,PREFIX)
    if not ok or not ST.safe(res) then return false end
    local verify=messagingAPI("IsAddonMessagePrefixRegistered",IsAddonMessagePrefixRegistered)
    if res~=0 and res~=1 and res~=true then
        if not (ST.edition=="Forever" and res==nil and verify and ST.call(verify,PREFIX)==true) then return false end
    end
    local rawVerify=C_ChatInfo and C_ChatInfo.IsAddonMessagePrefixRegistered
    local hadVerifier=not ST.safe(rawVerify) or rawVerify~=nil
    if (hadVerifier or verify) and ST.call(verify,PREFIX)~=true then return false end
    R.registered=true
    return true
end
local function allowed()
    return R.registered==true and messagingAPI("SendAddonMessage",SendAddonMessage)~=nil and not ST.messagingRestricted()
end
local function send(packet,channel,target)
    if not allowed() or not ST.safe(packet) or type(packet)~="string" or #packet>240 or not ST.safe(channel) or not ST.safe(target) then return false end
    if channel=="WHISPER" then target=ST.networkName(target); if not target then return false end end
    local fn=messagingAPI("SendAddonMessage",SendAddonMessage)
    if not fn then return false end
    local ok,res=pcall(fn,PREFIX,packet,channel,target)
    return ok and ST.safe(res) and (res==0 or res==true or (ST.edition=="Forever" and res==nil))
end
local function changed() if ST.readyChanged then ST.readyChanged() end end
local function token()
    R.nonce=R.nonce+1
    return string.format("%x-%x-%x",ST.now(),R.nonce,math.random(1,1000000000))
end
local function validToken(t) return type(t)=="string" and #t<=36 and t:match("^[%x]+%-[%x]+%-[%x]+$") end
local fields={title=100,concept=200,abilities=350,inventory=350,conditions=350}
function ST.readyProjection(sheet)
    if not sheet then return nil end
    local v={}; local trimmed=false
    for k,max in pairs(fields) do local s=ST.clean(sheet[k],max); if #s<#(sheet[k] or "") then trimmed=true end; v[k]=s end
    v.truncated=trimmed; return v
end
function ST.readyText(v)
    if not v then return "" end
    return v.title.."\n"..v.concept.."\n\nAttributes / abilities:\n"..v.abilities.."\n\nInventory:\n"..v.inventory.."\n\nConditions / resources:\n"..v.conditions..(v.truncated and "\n\n[Long fields shortened for the ready check.]" or "")
end
function ST.setReadySheet(id,enabled)
    local p=ST.db.player
    if enabled and not ST.find(p.sheets,id) then return nil,"Choose an optional sheet first." end
    if enabled and ST.trpCanShareSheet then local ok,e=ST.trpCanShareSheet(id); if not ok then return nil,e end end
    p.readySheet=enabled and id or ""; p.readyShare=enabled==true; R.queue={}; return true
end
local function approved()
    if ST.trpReadySheet then return ST.trpReadySheet() end
    local p=ST.db.player; return p.readyShare and ST.find(p.sheets,p.readySheet) or nil
end
local function hasSheet()
    if ST.trpHasSheet then return ST.trpHasSheet() end
    return #ST.db.player.sheets>0
end
local function projection()
    local p=ST.db.player
    if not p.readyShare then return nil end
    return ST.readyProjection(approved())
end
local function validProjection(s)
    if #s>4000 then return nil end
    local ok,v=pcall(ST.jsonDecode,s)
    if not ok or type(v)~="table" or ST.isJSONArray(v) or type(v.truncated)~="boolean" then return nil end
    for k,max in pairs(fields) do if type(v[k])~="string" or #v[k]>max or ST.clean(v[k],max)~=v[k] then return nil end end
    for k in pairs(v) do if k~="truncated" and not fields[k] then return nil end end
    return v.title~="" and v or nil
end
local function queueSheet(t,sender,v)
    local data=ST.jsonEncode(v)
    local parts={} local i=1
    while i<=#data do
        local e=math.min(#data,i+174)
        while e<#data and data:byte(e+1)>=128 and data:byte(e+1)<192 do e=e-1 end
        parts[#parts+1]=data:sub(i,e); i=e+1
    end
    if #parts>24 or #R.queue+#parts>100 then return false end
    for j,x in ipairs(parts) do R.queue[#R.queue+1]={packet="S "..t.." "..j.."/"..#parts.." "..x,target=sender,sheetID=ST.db.player.readySheet,expires=ST.now()+45} end
    return true
end
function ST.readyCheck(mode)
    if not allowed() then return nil,"Addon messaging unavailable or restricted." end
    if not selfName() then return nil,"Your character identity is unavailable." end
    if R.token and ST.now()-R.lastCheck<10 then return nil,"Wait ten seconds between checks." end
    local list,channel,target
    if mode=="Target" then target=unitName("target"); if not target or nameKey(target)==selfName() then return nil,"Target another player." end list={target}; channel="WHISPER"
    else list=ST.readyGroup(); channel=ST.call(IsInRaid)==true and "RAID" or "PARTY" end
    if #list==0 then return nil,"No other group members are available." end
    local t=token()
    if not send("Q "..t,channel,target) then return nil,"Ready check could not be sent." end
    R.token=t; R.expired=false; R.lastCheck=ST.now(); R.expires=ST.now()+90; R.rows={}; R.by={}
    for _,n in ipairs(list) do local k=nameKey(n); local r={id=k,title=n,status="Waiting / unknown"}; R.rows[#R.rows+1]=r; R.by[k]=r end
    changed(); return true
end
function ST.readyPromptSheet(id)
    if not allowed() then return nil,"Addon messaging unavailable or restricted." end
    local r=R.by and R.by[id]
    if not r or not R.token or ST.now()>R.expires or r.status~="No sheet" or r.prompted or not permitted(r.title) then return nil,"Select a current responder who has no sheet." end
    if not send("M "..R.token,"WHISPER",r.title) then return nil,"Prompt could not be sent." end
    r.prompted=true; r.status="Sheet requested"; changed(); return true
end
function ST.readyPromptReply(sender,t,accepted)
    if not allowed() then return false end
    local k=nameKey(sender); local q=k and R.requests[k]
    if not q or q.token~=t or not q.prompted or q.replied or ST.now()-q.created>90 or not permitted(sender) or ST.db.player.readyStatus==false then return false end
    local sent=send("R "..t.." "..(accepted and "A" or "D"),"WHISPER",sender)
    if sent then q.replied=true end
    return sent
end
function ST.readyReceive(prefix,msg,channel,sender)
    if not allowed() or not ST.safe(prefix) or prefix~=PREFIX or not ST.db or not ST.safe(msg) or type(msg)~="string" or #msg>240 or not ST.safe(channel) then return end
    local me=selfName(); if not me then return end
    local k=nameKey(sender); if not k or k==me then return end
    local cmd,t,rest=msg:match("^(%u) ([%x%-]+) ?(.*)$")
    if not validToken(t) then return end
    local now=ST.now()
    if cmd=="Q" then
        if rest~="" or (channel~="PARTY" and channel~="RAID" and channel~="WHISPER") or not permitted(sender) or ST.db.player.readyStatus==false then return end
        local old=R.requests[k]; if old and now-old.created<10 then return end
        local n=0 for _ in pairs(R.requests) do n=n+1 end; if n>=45 and not old then return end
        R.requests[k]={token=t,created=now,sender=sender}
        local p=ST.db.player; local v=projection()
        local status=not hasSheet() and "N" or v and "S" or "P"
        local start=#R.queue
        if status=="S" and not queueSheet(t,sender,v) then status="P" end
        if not send("R "..t.." "..status,"WHISPER",sender) then
            -- No unsolicited chunks when the initial response failed.
            while #R.queue>start do table.remove(R.queue) end
            R.requests[k]=old
        end
    elseif cmd=="M" then
        local q=R.requests[k]
        if channel~="WHISPER" or rest~="" or not q or q.token~=t or q.prompted or now-q.created>90 or not permitted(sender) or ST.db.player.readyStatus==false or hasSheet() then return end
        q.prompted=true;q.promptAt=now
        if ST.onReadyPrompt then ST.onReadyPrompt(sender,t) else ST.print(sender.." requested an optional sheet. /quill player") end
    elseif channel=="WHISPER" and t==R.token and now<=(R.expires or 0) and R.by and R.by[k] and permitted(sender) then
        local r=R.by[k]
        if cmd=="R" then
            if rest=="N" and not r.responded then r.status="No sheet"; r.responded=true
            elseif rest=="P" and not r.responded then r.status="Sheet private"; r.responded=true
            elseif rest=="S" and not r.responded then r.status="Receiving sheet"; r.responded=true; r.chunks={}; r.count=0
            elseif rest=="A" and r.prompted then r.status="Will prepare sheet"
            elseif rest=="D" and r.prompted then r.status="Declined (optional)"
            else return end
            changed()
        elseif cmd=="S" and r.status=="Receiving sheet" then
            local part,count,data=rest:match("^(%d+)/(%d+) (.*)$"); part=tonumber(part); count=tonumber(count)
            if not part or not count or part<1 or part>count or count>24 or #data>175 or (r.total and r.total~=count) then return end
            r.total=count
            if not r.chunks[part] then r.chunks[part]=data; r.count=r.count+1 end
            if r.count==count then
                local v=validProjection(table.concat(r.chunks)); r.chunks=nil
                if v then r.sheet=v; r.status="Sheet ready" else r.status="Invalid sheet / private" end
                changed()
            end
        end
    end
end
function ST.readyTick()
    if #R.queue==0 and not next(R.requests) and (not R.token or R.expired) then return end
    local now=ST.now()
    for k,q in pairs(R.requests) do if now-q.created>90 then R.requests[k]=nil end end
    if #R.queue>0 then
        if ST.db.player.readyStatus==false or not ST.db.player.readyShare then R.queue={}
        elseif ST.messagingRestricted() then
            -- No unit or profile lookups while restricted; expire queued data.
            for i=#R.queue,1,-1 do if R.queue[i].expires<now then table.remove(R.queue,i) end end
        else
            local x=table.remove(R.queue,1)
            local sheet=approved()
            if not sheet or sheet.id~=x.sheetID then R.queue={}
            elseif x.expires>=now and permitted(x.target) and not send(x.packet,"WHISPER",x.target) then
                R.queue[#R.queue+1]=x
            end
        end
    end
    if R.token and R.expires and now>R.expires and not R.expired then
        R.expired=true
        for _,r in ipairs(R.rows) do
            if r.status=="Waiting / unknown" then r.status="No reply / unknown" elseif r.status=="Receiving sheet" then r.status="Incomplete / unknown"; r.chunks=nil end
        end
        changed()
    end
end
-- Game events; allow pure Lua test runners to load the network model without frames.
if CreateFrame then
    local f=CreateFrame("Frame"); f:RegisterEvent("ADDON_LOADED"); f:RegisterEvent("CHAT_MSG_ADDON")
    f:SetScript("OnEvent",function(_,event,...)
        if event=="ADDON_LOADED" and (...)=="StorytellersToolkit" then ST.readyRegister()
        elseif event=="CHAT_MSG_ADDON" then ST.readyReceive(...) end
    end)
    local elapsed=0
    f:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt; if elapsed>=0.25 then elapsed=0; if ST.db then ST.readyTick() end end end)
end

-- Pending optional sheet review is read-only until the existing prompt is accepted.
function ST.connectedSheetPrompt()
 for _,q in pairs(R.requests) do if q.prompted and not q.replied and ST.now()-(q.promptAt or q.created)<=30 and ST.now()-q.created<=90 and permitted(q.sender) and ST.db and ST.db.player.readyStatus~=false then return q end end
end
function ST.connectedReviewSheetPrompt()
 local q=ST.connectedSheetPrompt();if not q then return false,'Request expired.' end
 if StaticPopup_Visible and StaticPopup_Visible('WQ_OPTIONAL_SHEET') then return true end
 if ST.onReadyPrompt then ST.onReadyPrompt(q.sender,q.token);return true end
 return false,'Use the optional sheet tools.'
end
