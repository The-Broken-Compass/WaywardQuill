local _,ST=...
-- Optional read-only TRP3 integration. Never writes or requests profiles.
local function canonical(n,r)
    if type(n)~="string" or n=="" then return nil end
    if type(r)~="string" or r=="" then r=ST.call(GetNormalizedRealmName) end
    return n..(type(r)=="string" and r~="" and "-"..r or "")
end
local function plainName(s)
    if not ST.safe(s) or type(s)~="string" then return "" end
    s=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("|H.-|h(.-)|h","%1"):gsub("|","")
    return ST.clean(s,100)
end
function ST.rpName(gameName)
    if not ST.db.settings.trp3 or type(TRP3_API)~="table" then return gameName end
    local ok,name=pcall(function()
        local r=TRP3_API.register if type(r)~="table" then return end
        if ST.call(r.isIDIgnored,gameName)==true or ST.call(r.isUnitIDKnown,gameName)==false then return end
        local p=ST.call(r.getUnitIDCurrentProfile,gameName)
        if type(p)=="string" then p=ST.call(r.getProfile,p) end
        if type(p)~="table" then
            local c=ST.call(r.getUnitIDCharacter,gameName)
            if type(c)=="table" and ST.safe(c.profileID) and type(c.profileID)=="string" then p=ST.call(r.getProfile,c.profileID) end
        end
        if type(p)~="table" then return end
        local data=type(p.player)=="table" and p.player or p
        local ch=data.characteristics
        if type(ch)~="table" then return end
        local out=ST.clean(plainName(ch.FN).." "..plainName(ch.LN),100)
        return out~="" and out or nil
    end)
    return ok and name or gameName
end
function ST.target()
    if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and ST.call(C_ChatInfo.InChatMessagingLockdown)~=false then return nil,"Player data is unavailable." end
    if ST.call(UnitIsPlayer,"target")~=true then return nil,"Target a player first." end
    local n,r=ST.call(UnitFullName,"target")
    local name=canonical(n,r)
    if not name then return nil,"Target identity is unavailable." end
    return {gameName=name,title=ST.rpName(name),kind="Player",maxHP=10,hp=10,initiative=0,status=""}
end
