local _,ST=...
-- A standalone local workspace, independent of campaigns and encounter rosters.
ST.playerFields={title=100,concept=300,notes=12000,abilities=12000,inventory=12000,conditions=12000,identity=12000,icon=128}
function ST.sheetIcon(v)
    if not ST.safe(v) then return "" end
    if type(v)=="number" and v>0 and v<1000000000 and v%1==0 then return tostring(v) end
    if type(v)~="string" or #v>128 then return "" end
    if v:match("^[%w_%-]+$") or v:match("^Interface\\Icons\\[%w_%-]+$") then return v end
    return ""
end
function ST.initPlayer()
    local d=ST.db
    if type(d.player)~="table" then d.player={} end
    local p=d.player
    if p.readyStatus==nil then p.readyStatus=true end
    if p.readyShare~=true then p.readyShare=false end
    if type(p.readySheet)~="string" then p.readySheet="" end
    if type(p.trpLinks)~="table" then p.trpLinks={} end
    p.trpAuto=p.trpAuto==true
    for _,k in ipairs({"sheets","handouts","journal"}) do if type(p[k])~="table" then p[k]={} end end
    if p.readyShare and not ST.find(p.sheets,p.readySheet) then p.readyShare=false; p.readySheet="" end
    local seen={}
    for id,sheetID in pairs(p.trpLinks) do
        if type(id)~="string" or #id>160 or #id==0 or id:sub(-1)=="*" or type(sheetID)~="string" or not ST.find(p.sheets,sheetID) or seen[sheetID] then
            p.trpLinks[id]=nil
        else seen[sheetID]=true end
    end
end
function ST.saveSheet(raw,id)
    local p=ST.db.player; local r=id and ST.find(p.sheets,id)
    if id and not r then return nil,"Sheet no longer exists." end
    if not r and #p.sheets>=24 then return nil,"Sheet limit reached." end
    local v={} for k,max in pairs(ST.playerFields) do v[k]=ST.clean(raw[k]~=nil and raw[k] or (r and (k=="identity" or k=="icon") and r[k]),max) end
    v.icon=ST.sheetIcon(v.icon)
    if v.title=="" then return nil,"Enter a name for this optional sheet." end
    if not r then r={id=ST.id()}; p.sheets[#p.sheets+1]=r end
    for k,x in pairs(v) do r[k]=x end
    r.cardRevision=(tonumber(r.cardRevision) or 0)+1
    -- Keep consent tied to a reviewed snapshot, even if saved outside the UI.
    if id and p.readyShare and p.readySheet==id then
        if ST.setReadySheet then ST.setReadySheet(nil,false) else p.readyShare=false; p.readySheet="" end
    end
    return r
end
function ST.playerNote(text,id)
    text=ST.clean(text,12000); if text=="" then return nil,"Enter a note or result." end
    local list=ST.db.player.journal
    local old=id and ST.find(list,id); if old then old.title=ST.clean(text,70); old.text=text; return old end
    if #list>=100 then return nil,"Personal note library is full. Copy or remove a note before adding another." end
    local r={id=ST.id(),title=ST.clean(text,70),text=text,created=ST.now()}
    list[#list+1]=r; return r
end
function ST.exportHandout(r)
    if not r then return nil,"Choose a saved handout." end
    local v,e=ST.cleanAdvanced("handouts",r); if not v then return nil,e end
    return "WQH1:"..ST.jsonEncode({format="WQH1",title=v.title,kind=v.kind,body=v.body})
end
function ST.inspectHandout(input)
    if not ST.safe(input) or type(input)~="string" or #input>80000 or ST.trim(input):sub(1,5)~="WQH1:" then return nil,"Paste a complete WQH1 handout." end
    local ok,v=pcall(ST.jsonDecode,ST.trim(input):sub(6))
    if not ok or type(v)~="table" or ST.isJSONArray(v) or v.format~="WQH1" then return nil,"Invalid handout." end
    for k,max in pairs({title=100,kind=40,body=12000}) do
        if type(v[k])~="string" or #v[k]>max or ST.clean(v[k],max)~=v[k] or v[k]=="" then return nil,"Invalid handout "..k.."." end
    end
    for k in pairs(v) do if k~="format" and k~="title" and k~="kind" and k~="body" then return nil,"Unexpected handout field." end end
    return {title=v.title,kind=v.kind,body=v.body}
end
function ST.acceptHandout(input)
    local r,e=ST.inspectHandout(input); if not r then return nil,e end
    local list=ST.db.player.handouts
    if #list>=100 then return nil,"Handout limit reached." end
    r.id=ST.id(); list[#list+1]=r; return r
end

-- Portable player sheets. These are data-only envelopes, never executable Lua.
-- Private and shareable variants deliberately have different allowed fields.
local SHEET_LIMIT=24
local PAGE_LIMIT=ST.backupLimit or 200000
local function object(v) return type(v)=="table" and not ST.isJSONArray(v) end
local function keysOnly(v,keys)
    if not object(v) then return false end
    for k in pairs(v) do if not keys[k] then return false end end
    return true
end
local function sheetData(r,private)
    local out={}
    for k,max in pairs(ST.playerFields) do
        if private or k~="notes" then
            local x=ST.clean(r[k],max); if k=="icon" then x=ST.sheetIcon(x) end
            if (k~="icon" and k~="identity") or x~="" then out[k]=x end
        end
    end
    return out
end
local function validateSheet(v,private)
    if not object(v) then return nil,"Expected a character sheet object." end
    for k in pairs(v) do if not ST.playerFields[k] or (k=="notes" and not private) then return nil,"Unexpected or private field in sheet: "..ST.clean(tostring(k),60) end end
    local out={}
    for k,max in pairs(ST.playerFields) do
        if k=="notes" and not private then out[k]=""
        else
            local x=v[k]
            if (k=="identity" or k=="icon") and x==nil then x="" end
            if k=="icon" and ST.sheetIcon(x)~=x then return nil,"Invalid sheet icon." end
            if type(x)~="string" or #x>max or ST.clean(x,max)~=x then return nil,"Invalid or oversized sheet field: "..k end
            out[k]=x
        end
    end
    if out.title=="" then return nil,"Character sheet name is required." end
    return out
end
function ST.exportSheet(r,private)
    if not r then return nil,"Choose a saved character sheet." end
    private=private==true
    local data=sheetData(r,private)
    local valid,err=validateSheet(data,private); if not valid then return nil,err end
    local text="WQS1:"..ST.jsonEncode({format="WQS1",kind=private and "Private" or "Shareable",sheet=data})
    if #text>PAGE_LIMIT then return nil,"Sheet exceeds the export size limit." end
    if not pcall(ST.jsonDecode,text:sub(6)) then return nil,"Sheet contains invalid text encoding." end
    return text
end
local function pageText(sheets,page,total,count)
    return "WQB1:"..ST.jsonEncode({format="WQB1",page=page,total=total,count=count,sheets=ST.jsonArray(sheets)})
end
function ST.backupSheets()
    local list=ST.db.player.sheets
    if #list==0 then return nil,"There are no saved character sheets to back up." end
    if #list>SHEET_LIMIT then return nil,"Sheet library exceeds the supported limit." end
    local groups,group={},{}
    for _,r in ipairs(list) do
        local data=sheetData(r,true)
        local checked,err=validateSheet(data,true); if not checked then return nil,err end
        group[#group+1]=data
        if #pageText(group,SHEET_LIMIT,SHEET_LIMIT,#list)>PAGE_LIMIT then
            group[#group]=nil
            if #group==0 then return nil,"A sheet exceeds the backup page limit." end
            groups[#groups+1]=group; group={data}
        end
    end
    if #group>0 then groups[#groups+1]=group end
    local pages={}
    for i,g in ipairs(groups) do
        local text=pageText(g,i,#groups,#list)
        if #text>PAGE_LIMIT then return nil,"Backup page exceeds the size limit." end
        if not pcall(ST.jsonDecode,text:sub(6)) then return nil,"A sheet contains invalid text encoding." end
        pages[i]=text
    end
    return pages
end
function ST.inspectSheetTransfer(input)
    if not ST.safe(input) or type(input)~="string" or #input>PAGE_LIMIT then return nil,"Paste one complete sheet or backup page (max 200,000 bytes)." end
    input=ST.trim(input)
    local prefix=input:sub(1,5)
    if prefix~="WQS1:" and prefix~="WQB1:" then return nil,"Expected a WQS1 character sheet or WQB1 backup page." end
    local ok,p=pcall(ST.jsonDecode,input:sub(6))
    if not ok or not object(p) or p.format~=prefix:sub(1,4) then return nil,"Invalid or damaged character sheet transfer." end
    if prefix=="WQS1:" then
        if not keysOnly(p,{format=true,kind=true,sheet=true}) or (p.kind~="Private" and p.kind~="Shareable") then return nil,"Invalid sheet envelope." end
        local r,err=validateSheet(p.sheet,p.kind=="Private"); if not r then return nil,err end
        return {kind=p.kind,sheets={r},page=1,total=1,count=1}
    end
    if not keysOnly(p,{format=true,page=true,total=true,count=true,sheets=true}) or not ST.isJSONArray(p.sheets) then return nil,"Invalid sheet backup envelope." end
    local function integer(n,min,max) return type(n)=="number" and n%1==0 and n>=min and n<=max end
    if not integer(p.count,1,SHEET_LIMIT) or not integer(p.total,1,p.count) or not integer(p.page,1,p.total)
        or #p.sheets<1 or #p.sheets>p.count or (p.total==1 and #p.sheets~=p.count)
        or #p.sheets>p.count-p.total+1 then return nil,"Invalid sheet backup page numbering or count." end
    local out={}
    for i,r in ipairs(p.sheets) do
        local v,err=validateSheet(r,true); if not v then return nil,"Sheet "..i..": "..err end
        out[i]=v
    end
    return {kind="Backup",page=p.page,total=p.total,count=p.count,sheets=out}
end
function ST.importSheetTransfer(input)
    local p,err=ST.inspectSheetTransfer(input); if not p then return nil,err end
    local list=ST.db.player.sheets
    -- Validate and check space before assigning any IDs or writing any data.
    if #list+#p.sheets>SHEET_LIMIT then return nil,"Not enough room for all sheets on this page (24-sheet limit). Nothing imported." end
    local added={}
    for _,r in ipairs(p.sheets) do
        r.id=ST.id()
        list[#list+1]=r; added[#added+1]=r
    end
    -- Existing sharing settings stay unchanged; imported sheets are never designated
    -- as shared profiles, even when copied from a previously shared sheet.
    return added,p
end
