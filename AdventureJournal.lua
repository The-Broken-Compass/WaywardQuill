local _,ST=...
-- Private player journal, separate from Quick play notes and GM campaign data.
ST.journalKinds={"Discovery","Objective","NPC","Location","Decision","Consequence","Reward","Achievement","Ability","Condition","Session recap","Personal note"}
ST.journalStates={"Recorded","Active","Completed","Alternate","Failed"}
ST.journalSheetFields={"notes","inventory","abilities","conditions"}
ST.journalFieldLabels={notes="Personal notes",inventory="Inventory / belongings",abilities="Attributes / abilities",conditions="Conditions / clocks / resources"}
local fields={campaign=100,group=100,chapter=100,quest=100,title=100,body=4000}
local function contains(list,v) for _,x in ipairs(list) do if x==v then return true end end end
local function normalized(raw)
    if type(raw)~="table" then return nil,"Choose an entry." end
    local v={}
    for k,max in pairs(fields) do v[k]=ST.clean(raw[k],max) end
    if v.campaign=="" or v.title=="" or v.body=="" then return nil,"Enter an adventure name, entry title and text." end
    if not contains(ST.journalKinds,raw.kind) or not contains(ST.journalStates,raw.status) then return nil,"Choose a valid entry type and status." end
    v.kind=raw.kind; v.status=raw.status
    return v
end
function ST.adventureEntries()
    local p=ST.db.player
    if type(p.adventureJournal)~="table" then p.adventureJournal={} end
    return p.adventureJournal
end
function ST.adventureEntry(id) return ST.find(ST.adventureEntries(),id) end
function ST.saveAdventureEntry(raw,adventureID,id)
    local list=ST.adventureEntries()
    local old=id and ST.adventureEntry(id)
    if id and (not old or old.source~="Personal") then return nil,"Only personal entries can be edited." end
    local bookmark=ST.find(ST.personalAdventures(),adventureID)
    local copy={} for k,v in pairs(raw or {}) do copy[k]=v end
    if bookmark then copy.campaign=bookmark.title; copy.group=bookmark.group end
    local v,e=normalized(copy); if not v then return nil,e end
    if not old then
        if #list>=200 then return nil,"Journal full (200 entries). Copy or remove an entry first." end
        old={id=ST.id(),source="Personal",revision=0,links={}}; list[#list+1]=old
    end
    local changed=old.adventure~=(bookmark and bookmark.id or "")
    for k,x in pairs(v) do if old[k]~=x then changed=true end; old[k]=x end
    old.adventure=bookmark and bookmark.id or ""
    if changed then old.revision=old.revision+1 end
    old.updated=ST.now()
    return old
end
function ST.removeAdventureEntry(id)
    local _,i=ST.adventureEntry(id)
    if not i then return false end
    table.remove(ST.adventureEntries(),i); return true
end
-- Public-only, one-entry transfer. Explicit authoring; no GM record serialization.
function ST.exportJournalUpdate(raw)
    local v,e=normalized(raw); if not v then return nil,e end
    v.format="WQJ1"; v.publication=ST.id()..":"..math.random(1,999999999)
    local code="WQJ1:"..ST.jsonEncode(v)
    if #code>20000 then return nil,"Update too large." end
    return code
end
function ST.inspectJournalUpdate(input)
    input=ST.trim(input)
    if #input>20000 or input:sub(1,5)~="WQJ1:" then return nil,"Paste one complete WQJ1 public update (20,000 bytes maximum)." end
    local ok,v=pcall(ST.jsonDecode,input:sub(6))
    if not ok or type(v)~="table" or ST.isJSONArray(v) or v.format~="WQJ1" or type(v.publication)~="string" or #v.publication>100 or not v.publication:match("^[%w:%-_]+$") then return nil,"Invalid WQJ1 update." end
    for k in pairs(v) do if not fields[k] and k~="format" and k~="publication" and k~="kind" and k~="status" then return nil,"Unexpected field in public update." end end
    for k,max in pairs(fields) do if type(v[k])~="string" or #v[k]>max or ST.clean(v[k],max)~=v[k] then return nil,"Invalid public update text." end end
    local clean,e=normalized(v); if not clean then return nil,e end
    clean.publication=v.publication
    return clean
end
function ST.acceptJournalUpdate(input,adventureID,create)
    local v,e=ST.inspectJournalUpdate(input); if not v then return nil,e end
    local list=ST.adventureEntries()
    for _,r in ipairs(list) do if r.publication==v.publication then return nil,"This update is already in your journal." end end
    if #list>=200 then return nil,"Journal full (200 entries)." end
    local b=ST.find(ST.personalAdventures(),adventureID)
    if create then
        b,e=ST.savePersonalAdventure({title=v.campaign,group=v.group,chapter=v.chapter,status="In progress"})
        if not b then return nil,e end
    elseif not b then return nil,"Choose an adventure or create a bookmark." end
    v.id=ST.id(); v.adventure=b.id; v.source="Shared update"; v.revision=1; v.updated=ST.now(); v.links={}
    list[#list+1]=v
    return v
end
function ST.journalSuggestedField(kind)
    return ({Reward="inventory",Ability="abilities",Condition="conditions"})[kind] or "notes"
end
function ST.journalSheetText(r)
    if not r then return "" end
    return r.title.." ["..r.kind.." | "..r.status.."]\n"..r.campaign..
        (r.chapter~="" and (" / "..r.chapter) or "")..(r.quest~="" and (" / "..r.quest) or "").."\n"..r.body
end
function ST.planJournalSheet(entryID,sheetID,field,text)
    local r=ST.adventureEntry(entryID); local s=ST.find(ST.db.player.sheets,sheetID)
    if not r or not s then return nil,"Entry or sheet no longer exists." end
    if not contains(ST.journalSheetFields,field) then return nil,"Choose a sheet section." end
    local key=sheetID.."/"..field
    if r.links and r.links[key]==r.revision then return nil,"This version was already added to that section of this sheet." end
    if type(text)~="string" or #text>12000 then return nil,"Addition exceeds the sheet field limit." end
    text=ST.clean(text,12000)
    if text=="" then return nil,"Enter something to add." end
    local before=s[field] or ""
    local after=(before~="" and before.."\n\n" or "")..text
    if #after>12000 then return nil,"Not enough room in that section. Shorten the addition or choose another section. Nothing was changed." end
    return {entry=entryID,sheet=sheetID,revision=r.revision,field=field,text=text,before=before,after=after,title=s.title,key=key}
end
function ST.applyJournalSheet(plan)
    if type(plan)~="table" then return nil,"Review the addition first." end
    local p,e=ST.planJournalSheet(plan.entry,plan.sheet,plan.field,plan.text)
    if not p then return nil,e end
    if p.revision~=plan.revision or p.before~=plan.before or p.after~=plan.after or p.title~=plan.title then return nil,"The entry or sheet changed. Review the addition again." end
    local old=ST.find(ST.db.player.sheets,p.sheet)
    local raw={} for k,v in pairs(old) do raw[k]=v end
    raw[p.field]=p.after
    local saved,err=ST.saveSheet(raw,p.sheet); if not saved then return nil,err end
    local r=ST.adventureEntry(p.entry); r.links=r.links or {}
    -- Drop receipts for deleted sheets; keep this ledger bounded by the active sheet limit.
    for key in pairs(r.links) do
        local id=key:match("^(.-)/")
        if not ST.find(ST.db.player.sheets,id) then r.links[key]=nil end
    end
    r.links[p.key]=r.revision
    return saved
end
function ST.journalSheetHistory(r)
    local out={}
    for _,s in ipairs(ST.db.player.sheets) do
        for _,k in ipairs(ST.journalSheetFields) do
            local rev=r.links and r.links[s.id.."/"..k]
            if rev then out[#out+1]=s.title.." / "..ST.journalFieldLabels[k]..(rev~=r.revision and " (earlier entry version)" or "") end
        end
    end
    return table.concat(out,"\n")
end
