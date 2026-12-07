local _,ST=...
-- Local GM backup only. Includes private material. No execution or network.
ST.backupLimit=200000
local function checksum(s)
    local n=7
    for i=1,#s do n=(n*131+s:byte(i))%2147483647 end
    return string.format("%08x",n)
end
local function pack(value) local s=tostring(value or ""); return #s..":"..s end
local function index(list,id)
    for i,e in ipairs(list) do if e.id==id then return i end end
    return 0
end
local schemas={
 campaign={"title","setting","premise","notes"},
 scene={"title","location","narration","notes","labelA","labelB"},
 npc={"title","role","description","dialogue","notes"},
 actor={"title","status","gameName","kind","maxHP","hp","initiative"},
 recap={"text","visibility","session","created"}
}
function ST.export(c)
    if not c then return nil,"Select a campaign first." end
    local chunks={}
    local function add(v) chunks[#chunks+1]=pack(v) end
    local function record(kind,x) for _,k in ipairs(schemas[kind]) do add(x[k]) end end
    record("campaign",c); add(c.created) add(c.session) add(c.round) add(c.started and 1 or 0)
    add(index(c.scenes,c.activeScene)) add(index(c.actors,c.turn))
    for _,pair in ipairs({{"scenes","scene"},{"npcs","npc"},{"actors","actor"},{"recap","recap"}}) do
        local list=c[pair[1]] add(#list)
        for _,e in ipairs(list) do
            record(pair[2],e)
            if pair[2]=="scene" then add(index(list,e.nextA)); add(index(list,e.nextB)) end
        end
    end
    local raw=table.concat(chunks)
    local text="STK1:"..checksum(raw)..":"..raw
    if #text>ST.backupLimit then return nil,"This campaign exceeds the text backup limit. Back up the SavedVariables file while WoW is closed." end
    return text
end
local function decode(text)
    if type(text)~="string" or #text>ST.backupLimit then error("Invalid backup size.") end
    text=text:gsub("\r\n","\n")
    local hash,raw=text:match("^STK1:([0-9a-f]+):(.*)$")
    if not hash or #hash~=8 or checksum(raw)~=hash then error("Invalid or incomplete backup (checksum mismatch).") end
    local pos=1
    local function get(max)
        local a,b,n=raw:find("(%d+):",pos)
        if a~=pos or not n or #n>6 then error("Invalid backup field.") end
        n=tonumber(n)
        if n>max or b+n>#raw then error("Invalid backup field length.") end
        pos=b+n+1 return raw:sub(b+1,b+n)
    end
    local function num(lo,hi)
        local n=ST.integer(get(20),lo,hi)
        if not n then error("Invalid backup number.") end
        return n
    end
    local function record(kind)
        local out={}
        for _,k in ipairs(schemas[kind]) do
            local max=ST.fieldSpec[kind] and ST.fieldSpec[kind][k]
            if max then
                local v=get(max)
                if v~=ST.clean(v,max) then error("Invalid backup text.") end
                out[k]=v
            elseif k=="visibility" then
                local v=get(7) if v~="Public" and v~="Private" then error("Invalid recap visibility.") end out[k]=v
            elseif k=="session" then out[k]=num(1,999999999)
            elseif k=="created" then out[k]=num(0,99999999999)
            elseif k=="maxHP" then out[k]=num(1,99999)
            elseif k=="hp" then out[k]=num(0,out.maxHP)
            elseif k=="initiative" then out[k]=num(-999,999)
            end
        end
        if kind~="recap" and out.title=="" then error("A backup record has no title.") end
        if kind=="recap" and out.text=="" then error("A backup recap is empty.") end
        if kind=="actor" and out.kind~="NPC" and out.kind~="Player" and out.kind~="Other" then error("Invalid participant type.") end
        return out
    end
    local c=record("campaign")
    c.created=num(0,99999999999) c.session=num(1,999999999) c.round=num(1,999999999) c.started=num(0,1)==1
    local active,turn=num(0,ST.limits.scenes),num(0,ST.limits.actors)
    for _,pair in ipairs({{"scenes","scene"},{"npcs","npc"},{"actors","actor"},{"recap","recap"}}) do
        local list={} c[pair[1]]=list
        local count=num(0,ST.limits[pair[1]])
        for i=1,count do
            local r=record(pair[2]) list[i]=r
            if pair[2]=="scene" then
                r.nextA=num(0,count) r.nextB=num(0,count)
                if r.nextA==i or r.nextB==i then error("Self-linked scene.") end
            elseif pair[2]=="recap" and r.session>c.session then error("Invalid recap session.") end
        end
    end
    if pos~=#raw+1 or active>#c.scenes or turn>#c.actors or (c.started and turn==0) or (not c.started and turn~=0) then error("Invalid backup structure.") end
    return c,active,turn
end
function ST.inspectLegacy(text)
    local ok,c=pcall(decode,text)
    if not ok then return nil,"Backup not imported: "..tostring(c):gsub("^.-:%d+: ","") end
    return c
end
function ST.restore(text)
    if #ST.db.campaigns>=ST.limits.campaigns then return nil,"Campaign limit reached." end
    local ok,c,active,turn=pcall(decode,text)
    if not ok then return nil,"Backup not imported: "..tostring(c):gsub("^.-:%d+: ","") end
    -- Validation is complete before any saved-variable changes.
    c.title=ST.clean(c.title,87).." (Restored)"
    c.id=ST.id()
    for _,key in ipairs({"scenes","npcs","actors","recap"}) do
        for _,e in ipairs(c[key]) do e.id=ST.id() end
    end
    for _,e in ipairs(c.scenes) do
        e.nextA=c.scenes[e.nextA] and c.scenes[e.nextA].id or ""
        e.nextB=c.scenes[e.nextB] and c.scenes[e.nextB].id or ""
    end
    c.activeScene=c.scenes[active] and c.scenes[active].id or ""
    c.turn=c.actors[turn] and c.actors[turn].id or ""
    table.insert(ST.db.campaigns,c)
    return c
end
