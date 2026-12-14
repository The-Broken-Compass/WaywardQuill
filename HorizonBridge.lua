local _,ST=...
local B=BrokenCompassQuillBridge
if type(B)~="table" or B.version~=1 then return end
function B.horizonSources(kind)
    local out={}
    local function add(k,r,parent,group)
        if type(r)=="table" and type(r.id)=="string" and type(r.title)=="string" then
            out[#out+1]={kind=k,id=r.id,parent=parent,title=r.title,group=group}
        end
    end
    if not ST.db then return out end
    if kind=="Quest" then for _,r in ipairs(ST.questList()) do add(kind,r,nil,"Quest design") end
    elseif kind=="Recap" then for _,r in ipairs(ST.questRecaps()) do add(kind,r,nil,"Public recap") end
    else
        local fields={Chapter="chapters",Scene="scenes",Encounter="encounters",Module="modules"}
        for _,c in ipairs(ST.db.campaigns) do
            if kind=="Campaign" then add(kind,c,nil,c.playthroughName)
            elseif fields[kind] then for _,r in ipairs(c[fields[kind]] or {}) do add(kind,r,c.id,c.title) end end
        end
    end
    return out
end
function B.openHorizonSource(kind,id,parent)
    if not ST.db or not ST.openHorizonRecord then return false,"Quill is not ready." end
    for _,r in ipairs(B.horizonSources(kind)) do
        if r.id==id and r.parent==parent then return ST.openHorizonRecord(kind,id,parent) end
    end
    return false,"This source no longer exists."
end

-- Local-only metadata for explicitly rostered actors; no private recap text.
function B.characterReferences(name)
 local P=ST.ProfileReader;local key=P and P.key(name);local out={}
 if not key or not ST.db or ST.messagingRestricted() then return out end
 for _,c in ipairs(ST.db.campaigns or {}) do
  for _,r in ipairs(c.actors or {}) do if r.kind=='Player' and P.key(r.gameName)==key then out[#out+1]=ST.clean(c.title,140);break end end
  if #out>=12 then break end
 end
 return out
end
