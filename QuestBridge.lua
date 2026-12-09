local _,ST=...
-- These local records do not form part of WQQ1/STK3/STK4 or player packets.
local function list(k)
    if not ST.db then return {} end
    if type(ST.db[k])~="table" then ST.db[k]={} end
    return ST.db[k]
end
local function append(k,r,max)
    local a=list(k); a[#a+1]=r
    while #a>max do table.remove(a,1) end
end
function ST.validCampfireKey(key)
    return type(key)=="string" and #key<=80 and key:match("^cftq:[%x:]+$")~=nil
end
function ST.campfireBridge()
    local b=BrokenCompassCampfireBridge
    if type(b)=="table" and b.version==1 and b.edition==ST.edition then return b end
end
function ST.recordQuestAdaptation(q,source)
    if ST.validCampfireKey(source.key) then
        append("cftAdaptations",{key=source.key,questId=q.id,title=q.title,created=ST.now()},300)
    end
end
function ST.relatedCampfireQuests(key)
    local out={}
    if not ST.validCampfireKey(key) then return out end
    for _,r in ipairs(list("cftAdaptations")) do
        if r.key==key then
            local q=ST.quest(r.questId)
            out[#out+1]={id=r.questId,title=q and q.title or r.title,created=r.created,
                status=q and (#ST.questIssues(q)==0 and "Ready" or "Draft") or "Removed"}
        end
    end
    return out
end
function ST.recordQuestBuild(c,moduleID,q)
    local m=ST.asset(c,"module",moduleID)
    if not m or #m.scenes<3 then return end
    local records=list("questBuilds")
    -- Remove stale campaign/module mappings. Live modules are not evicted.
    for i=#records,1,-1 do
        local r=records[i]; local existing=ST.campaign(r.campaign)
        if not existing or not ST.asset(existing,"module",r.module) then table.remove(records,i) end
    end
    records[#records+1]={campaign=c.id,module=moduleID,title=q.title,author=q.author,location=q.location,
        credit=ST.questCredit(q),success=m.scenes[#m.scenes-1],alternate=m.scenes[#m.scenes]}
end
function ST.questRecapContext(run)
    if not run or (run.status~="Completed" and run.status~="Alternate ending") then return nil,"Reach an ending first." end
    local q=run.quest
    local _,body=ST.questRunText(run)
    return {title=q.title.." (Retelling)",author=q.author,location=q.location,credit=ST.questCredit(q),
        body=body,origin="Playtest",outcome=run.status}
end
function ST.campaignQuestRecapContext(c)
    if not c then return nil,"Choose an adventure." end
    for _,r in ipairs(list("questBuilds")) do
        if r.campaign==c.id and (r.success==c.activeScene or r.alternate==c.activeScene)
            and ST.asset(c,"module",r.module) then
            local scene=ST.find(c.scenes,c.activeScene)
            if scene then
                -- Do not copy campaign/session logs automatically: they can contain
                -- unrelated public events. The GM may paste selected public recap text.
                return {title=r.title.." (Retelling)",author=r.author,location=r.location,credit=r.credit,
                    body=scene.narration,sessionPublic=ST.publicRecap(c,c.session),origin="Adventure",outcome=r.success==c.activeScene and "Completed" or "Alternate ending"}
            end
        end
    end
    return nil,"Navigate to a quest's success or alternate ending scene first. Linked builds created after this update are supported."
end
function ST.saveQuestRecap(context,raw)
    if type(context)~="table" or (context.outcome~="Completed" and context.outcome~="Alternate ending") then return nil,"Reach an ending first." end
    local title,body=ST.clean(raw.title,100),ST.clean(raw.body,12000)
    local credit=ST.clean(context.credit,400)
    if title=="" or body=="" then return nil,"A title and public story are required." end
    if type(raw.body)~="string" or #raw.body>12000 or #body+(credit~="" and #credit+4 or 0)>12000 then return nil,"Shorten the recap to 12,000 bytes including source credit." end
    local r={id=ST.id(),title=title,body=body,author=ST.clean(raw.author,100),location=ST.clean(raw.location,100),
        credit=credit,created=ST.now(),outcome=context.outcome,origin=context.origin}
    append("questRecaps",r,60)
    return r
end
local function projection(r)
    if not r then return nil end
    return {id=r.id,title=r.title,body=r.body,author=r.author,location=r.location,credit=r.credit,created=r.created,outcome=r.outcome,origin=r.origin}
end
function ST.questRecaps()
    local out={}
    local a=list("questRecaps")
    for i=#a,1,-1 do out[#out+1]=projection(a[i]) end
    return out
end
BrokenCompassQuillBridge={
    version=1,edition=ST.edition,related=ST.relatedCampfireQuests,recaps=ST.questRecaps,
    recap=function(id) return projection(ST.find(list("questRecaps"),id)) end,
    openSource=function(key)
        if ST.openCampfireSource then return ST.openCampfireSource(key) end
        return nil,"Quill is not ready."
    end,
    openQuest=function(id)
        if ST.openLinkedQuest then return ST.openLinkedQuest(id) end
        return nil,"Quill is not ready."
    end
}
