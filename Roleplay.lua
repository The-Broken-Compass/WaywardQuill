local _,ST=...
-- Optional read-only TRP3 integration. Never writes or requests profiles.
local function plainName(s)
    if not ST.safe(s) or type(s)~="string" then return "" end
    s=s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("|A.-|a",""):gsub("|H.-|h(.-)|h","%1"):gsub("|","")
    return ST.clean(s,100)
end
local function tbl(v) return ST.safe(v) and type(v)=="table" and v or {} end
local function nativeRPName(gameName)
    if not ST.safe(gameName) or type(gameName)~="string" then return nil end
    if ST.messagingRestricted() or not ST.db or not ST.db.settings.trp3 or not ST.safe(TRP3_API) or type(TRP3_API)~="table" then return gameName end
    local ok,name=pcall(function()
        local r=tbl(TRP3_API.register)
        if ST.call(r.isIDIgnored,gameName)==true or ST.call(r.isUnitIDKnown,gameName)==false then return end
        local p=ST.call(r.getUnitIDCurrentProfile,gameName)
        if type(p)=="string" then p=ST.call(r.getProfile,p) end
        if type(p)~="table" then
            local c=ST.call(r.getUnitIDCharacter,gameName)
            if type(c)=="table" and ST.safe(c.profileID) and type(c.profileID)=="string" then p=ST.call(r.getProfile,c.profileID) end
        end
        if type(p)~="table" then return end
        local data=tbl(p.player); if not next(data) then data=p end
        local ch=tbl(data.characteristics)
        local out=ST.clean(plainName(ch.FN).." "..plainName(ch.LN),100)
        return out~="" and out or nil
    end)
    return ok and name or gameName
end
function ST.rpName(gameName)
 if not ST.safe(gameName) or type(gameName)~='string' then return end
 if ST.messagingRestricted() or not ST.db or not ST.db.settings.trp3 then return gameName end
 local P=ST.ProfileReader;if P and P.ignored(gameName) then return gameName end
 local n=nativeRPName(gameName);if n and n~=gameName then return n end
 if ST.edition=="Forever" and P then
  for _,alias in ipairs(P.keys(gameName)) do if alias~=gameName then local v=nativeRPName(alias);if v and v~=alias then return v end end end
 end
 local v=P and P.read(gameName,false);return v and v.name or gameName
end
function ST.target()
    if ST.messagingRestricted() then return nil,"Player data is unavailable." end
    if ST.call(UnitIsPlayer,"target")~=true then return nil,"Target a player first." end
    local name=ST.networkUnit("target")
    if not name then return nil,"Target identity is unavailable." end
    return {gameName=name,title=ST.rpName(name),kind="Player",maxHP=10,hp=10,initiative=0,status=""}
end
