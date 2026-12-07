local _,ST=...
-- Local reusable content. References are campaign-local, and never executed.
ST.contentFields={
    check={title=100,notation=32,mode=16,dc=10,successText=12000,failureText=12000,notes=12000},
    encounter={title=100,briefing=12000,notes=12000},
    module={title=100,description=12000}
}
ST.refKinds={"scenes","npcs","checks","encounters"}
local collection={check="checks",encounter="encounters",module="modules"}
function ST.migrateContent(c)
    for _,key in ipairs({"checks","encounters","modules"}) do
        if type(c[key])~="table" then c[key]={} end
    end
    for _,kind in ipairs({"encounters","modules"}) do
        for _,r in ipairs(c[kind]) do
            for _,k in ipairs(ST.refKinds) do if type(r[k])~="table" then r[k]={} end end
            if kind=="encounters" and type(r.actors)~="table" then r.actors={} end
        end
    end
end
function ST.deepCopy(v)
    if type(v)~="table" then return v end
    local out={} for k,x in pairs(v) do out[k]=ST.deepCopy(x) end return out
end
function ST.asset(c,kind,id)
    return c and collection[kind] and ST.find(c[collection[kind]],id)
end
function ST.cleanCheck(raw)
    local v={}
    for k,max in pairs(ST.contentFields.check) do v[k]=ST.clean(raw[k],max) end
    if v.title=="" then return nil,"Enter a check name." end
    local spec,err=ST.parseDice(v.notation)
    if not spec then return nil,err end
    if v.mode~="Normal" and v.mode~="Advantage" and v.mode~="Disadvantage" then return nil,"Select a valid roll mode." end
    if v.mode~="Normal" and spec.count~=1 then return nil,"Advantage/disadvantage requires one die." end
    if v.dc~="" then
        local dc=ST.integer(v.dc,-60000,60000)
        if not dc then return nil,"Difficulty must be a whole number." end
        v.dc=tostring(dc)
    end
    if v.dc=="" and (v.successText~="" or v.failureText~="") then return nil,"Add a DC before writing success or failure scripts." end
    v.notation=spec.notation
    return v
end
function ST.cleanActor(raw,portable)
    local v={}
    for k,max in pairs(ST.fieldSpec.actor) do v[k]=ST.clean(raw[k],max) end
    v.maxHP=ST.integer(raw.maxHP,1,99999)
    v.hp=ST.integer(raw.hp,0,v.maxHP or 0)
    v.initiative=ST.integer(raw.initiative,-999,999)
    if v.title=="" or (v.kind~="NPC" and v.kind~="Player" and v.kind~="Other") or not v.maxHP or not v.hp or not v.initiative then
        return nil,"Invalid encounter participant."
    end
    if portable then
        if v.kind=="Player" and v.gameName~="" and (v.title:lower()==v.gameName:lower() or v.title:lower()==(v.gameName:match("^[^-]+") or ""):lower()) then
            v.title="Player slot"
        end
        v.gameName=""
    end
    return v
end
function ST.snapshotRoster(c)
    local out={}
    for _,a in ipairs(c.actors) do
        local v,err=ST.cleanActor(a,true)
        if not v then return nil,err end
        out[#out+1]=v
    end
    return out
end
local function cleanRefs(c,kind,raw)
    local out={}
    for _,k in ipairs(ST.refKinds) do
        local refs=raw[k] or {}
        if kind=="encounter" and k=="encounters" and #refs>0 then return nil,"Encounters cannot contain other encounters." end
        local seen={} out[k]={}
        for _,id in ipairs(refs) do
            if not ST.find(c[k],id) then return nil,"A selected "..k.." record no longer exists." end
            if not seen[id] then seen[id]=true; out[k][#out[k]+1]=id end
        end
    end
    return out
end
function ST.saveAsset(c,kind,raw,id)
    if not c or not ST.campaign(c.id) or not collection[kind] then return nil,"Select a campaign." end
    ST.migrateContent(c)
    local list=c[collection[kind]]
    local old=id and ST.find(list,id)
    if id and not old then return nil,"Record no longer exists." end
    if not old and #list>=ST.limits[collection[kind]] then return nil,"Library limit reached." end
    local v,err
    if kind=="check" then v,err=ST.cleanCheck(raw); if not v then return nil,err end
    else
        v={}
        for k,max in pairs(ST.contentFields[kind]) do v[k]=ST.clean(raw[k],max) end
        if v.title=="" then return nil,"Enter a title." end
        local refs,e=cleanRefs(c,kind,raw); if not refs then return nil,e end
        for k,r in pairs(refs) do v[k]=r end
        if kind=="encounter" then
            v.actors={}
            if #(raw.actors or {})>ST.limits.actors then return nil,"Too many roster entries." end
            for _,a in ipairs(raw.actors or {}) do
                local actor,e=ST.cleanActor(a,true); if not actor then return nil,e end
                v.actors[#v.actors+1]=actor
            end
        end
    end
    if old then for k,x in pairs(v) do old[k]=x end return old end
    v.id=ST.id(); list[#list+1]=v return v
end
function ST.unlinkContent(c,kind,id)
    local key=({scene="scenes",npc="npcs",check="checks",encounter="encounters"})[kind]
    if not key then return end
    ST.migrateContent(c)
    for _,list in ipairs({c.encounters,c.modules}) do
        for _,r in ipairs(list) do
            local refs=r[key] or {}
            for i=#refs,1,-1 do if refs[i]==id then table.remove(refs,i) end end
        end
    end
end
function ST.deleteAsset(c,kind,id)
    if not c or not collection[kind] then return false end
    local _,i=ST.find(c[collection[kind]],id) if not i then return false end
    table.remove(c[collection[kind]],i); ST.unlinkContent(c,kind,id); return true
end
function ST.loadEncounter(c,id)
    local e=ST.asset(c,"encounter",id)
    if not e then return nil,"Choose a saved encounter." end
    if c.started then return nil,"End the active encounter before loading a template." end
    local copy={}
    for _,a in ipairs(e.actors) do
        local v,err=ST.cleanActor(a,true); if not v then return nil,err end
        copy[#copy+1]=v
    end
    for _,a in ipairs(copy) do a.id=ST.id() end
    c.actors=copy; ST.endEncounter(c)
    return e
end
-- Resolve package dependencies, preserving scene branches within the closure.
function ST.closure(c,root,kind)
    ST.migrateContent(c)
    local sets={scenes={},npcs={},checks={},encounters={}}
    local function scene(id)
        if id=="" or sets.scenes[id] then return end
        local s=ST.find(c.scenes,id) if not s then return end
        sets.scenes[id]=true; scene(s.nextA); scene(s.nextB)
    end
    local function add(r)
        for _,id in ipairs(r.scenes or {}) do scene(id) end
        for _,k in ipairs({"npcs","checks"}) do for _,id in ipairs(r[k] or {}) do if ST.find(c[k],id) then sets[k][id]=true end end end
        for _,id in ipairs(r.encounters or {}) do
            if not sets.encounters[id] then
                local e=ST.find(c.encounters,id)
                if e then sets.encounters[id]=true; add(e) end
            end
        end
    end
    if kind=="Encounter" then sets.encounters[root.id]=true end
    add(root)
    local out={}
    for _,k in ipairs(ST.refKinds) do
        out[k]={}
        for _,e in ipairs(c[k]) do if sets[k][e.id] then out[k][#out[k]+1]=e end end
    end
    return out
end
