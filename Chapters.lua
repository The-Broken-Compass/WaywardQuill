local _,ST=...
-- A campaign record is an independent local playthrough. Chapter assignment
-- is orthogonal to reusable module membership. No networking or player data.
ST.limits.chapters=40
ST.playthroughStates={"Not started","In progress","Paused","Completed","Archived"}
ST.chapterStates={"Not started","In progress","Paused","Completed"}
local function valid(list,v) for _,x in ipairs(list) do if x==v then return true end end end
function ST.chapterFor(c,sceneID)
    if not sceneID or sceneID=="" then return nil end
    for _,ch in ipairs(c.chapters or {}) do
        if valid(ch.scenes or {},sceneID) then return ch end
    end
end
function ST.chapter(c,id) return ST.find(c and c.chapters,id) end
function ST.reconcileChapters(c)
    if not c or not c.id or not ST.db then return end -- not a package projection
    if type(c.chapters)~="table" then c.chapters={} end
    local migrated=#c.chapters==0
    if migrated then
        c.chapters[1]={id=ST.id(),title="Chapter 1",scenes={},bookmark="",status="Not started"}
    end
    if not valid(ST.playthroughStates,c.playthroughStatus) then
        c.playthroughStatus=(c.started or (c.session or 1)>1 or #(c.recap or {})>0 or #(c.timeline or {})>0) and "In progress" or "Not started"
    end
    c.playthroughName=ST.clean(c.playthroughName,100)
    if c.playthroughName=="" then c.playthroughName="Main group" end
    c.lastPlayed=ST.integer(c.lastPlayed,0,99999999999) or 0
    local sceneIDs,assigned={},{}
    for _,s in ipairs(c.scenes or {}) do sceneIDs[s.id]=true end
    for _,ch in ipairs(c.chapters) do
        local ids={}
        for _,id in ipairs(type(ch.scenes)=="table" and ch.scenes or {}) do
            if sceneIDs[id] and not assigned[id] then ids[#ids+1]=id; assigned[id]=true end
        end
        ch.scenes=ids
        ch.title=ST.clean(ch.title,100); if ch.title=="" then ch.title="Chapter" end
        if not valid(ST.chapterStates,ch.status) then ch.status="Not started" end
        if not valid(ids,ch.bookmark) then ch.bookmark="" end
    end
    -- New/unassigned scenes, including imports, go into the current chapter.
    local current=ST.chapter(c,c.activeChapter) or c.chapters[1]
    for _,s in ipairs(c.scenes or {}) do
        if not assigned[s.id] then current.scenes[#current.scenes+1]=s.id; assigned[s.id]=true end
    end
    local active=ST.chapterFor(c,c.activeScene)
    if active then
        current=active
        current.bookmark=c.activeScene
        if migrated and c.playthroughStatus=="In progress" and current.status=="Not started" then current.status="In progress" end
    elseif c.activeScene~="" then c.activeScene="" end
    c.activeChapter=current.id
end
local migrate=ST.migrateContent
function ST.migrateContent(c) migrate(c); ST.reconcileChapters(c) end
local upsert=ST.upsert
function ST.upsert(c,kind,raw,id)
    if kind=="scene" then ST.reconcileChapters(c) end
    local r,e=upsert(c,kind,raw,id)
    if r and kind=="scene" then ST.reconcileChapters(c) end
    return r,e
end
local remove=ST.remove
function ST.remove(c,kind,id)
    local wasActive=kind=="scene" and c.activeScene==id
    local ch=wasActive and ST.chapterFor(c,id)
    local ok=remove(c,kind,id)
    if ok and kind=="scene" then
        if ch then
            c.activeScene=""
            for _,sid in ipairs(ch.scenes) do if sid~=id and ST.record(c,"scene",sid) then c.activeScene=sid; break end end
            c.activeChapter=ch.id
        end
        ST.reconcileChapters(c)
    end
    return ok
end
local activate=ST.activate
function ST.activate(c,id)
    ST.reconcileChapters(c)
    local r,e=activate(c,id)
    if r then
        ST.reconcileChapters(c)
        if c.activeModule~="" and not ST.find(ST.runScenes(c),id) then c.activeModule="" end
        if c.playthroughStatus~="Archived" and c.playthroughStatus~="Completed" then
            c.playthroughStatus="In progress"; c.lastPlayed=ST.now()
            local ch=ST.chapter(c,c.activeChapter)
            if ch and ch.status~="Completed" then ch.status="In progress" end
        end
    end
    return r,e
end
local runScenes=ST.runScenes
function ST.runScenes(c)
    ST.reconcileChapters(c)
    if not c.chapters or ST.asset(c,"module",c.activeModule) then return runScenes(c) end
    local out={}
    local ch=ST.chapter(c,c.activeChapter)
    for _,id in ipairs(ch and ch.scenes or {}) do local r=ST.record(c,"scene",id); if r then out[#out+1]=r end end
    return out
end
local setModule=ST.setRunModule
function ST.setRunModule(c,id)
    local ok,e=setModule(c,id)
    if ok then ST.reconcileChapters(c) end
    return ok,e
end
function ST.saveChapter(c,title,id)
    ST.reconcileChapters(c)
    title=ST.clean(title,100)
    if title=="" then return nil,"Enter a chapter name." end
    local ch=ST.chapter(c,id)
    if id and not ch then return nil,"Chapter no longer exists." end
    if not ch then
        if #c.chapters>=ST.limits.chapters then return nil,"Chapter limit reached." end
        ch={id=ST.id(),scenes={},bookmark="",status="Not started"}
        c.chapters[#c.chapters+1]=ch
    end
    ch.title=title
    return ch
end
function ST.moveChapter(c,id,direction)
    ST.reconcileChapters(c)
    local ch,i=ST.chapter(c,id)
    if not ch or (direction~=-1 and direction~=1) or not c.chapters[i+direction] then return nil,"Chapter cannot move in that direction." end
    c.chapters[i],c.chapters[i+direction]=c.chapters[i+direction],ch
    return true
end
function ST.moveScenesToChapter(c,id,ids)
    ST.reconcileChapters(c)
    local ch=ST.chapter(c,id)
    if not ch or type(ids)~="table" then return nil,"Choose an existing chapter and scenes." end
    local wanted={}
    for _,sid in ipairs(ids) do
        if not ST.record(c,"scene",sid) then return nil,"A scene no longer exists. Nothing moved." end
        wanted[sid]=true
    end
    for _,other in ipairs(c.chapters) do
        if other~=ch then for i=#other.scenes,1,-1 do if wanted[other.scenes[i]] then table.remove(other.scenes,i) end end end
    end
    for _,s in ipairs(c.scenes) do if wanted[s.id] and not valid(ch.scenes,s.id) then ch.scenes[#ch.scenes+1]=s.id end end
    ST.reconcileChapters(c)
    return true
end
function ST.removeChapter(c,id)
    ST.reconcileChapters(c)
    local ch,i=ST.chapter(c,id)
    if not ch or #c.chapters<2 then return nil,"Keep at least one chapter." end
    local target=c.chapters[i-1] or c.chapters[i+1]
    for _,sid in ipairs(ch.scenes) do target.scenes[#target.scenes+1]=sid end
    if c.activeChapter==ch.id then c.activeChapter=target.id end
    table.remove(c.chapters,i)
    ST.reconcileChapters(c)
    return true
end
function ST.setChapterStatus(c,id,status)
    local ch=ST.chapter(c,id)
    if not ch or not valid(ST.chapterStates,status) then return nil,"Choose a valid chapter status." end
    ch.status=status
    return true
end
function ST.setPlaythroughStatus(c,status)
    if not c or not valid(ST.playthroughStates,status) then return nil,"Choose a valid adventure status." end
    c.playthroughStatus=status
    if status=="In progress" then c.lastPlayed=ST.now() end
    return true
end
function ST.renamePlaythrough(c,name)
    name=ST.clean(name,100)
    if not c or name=="" then return nil,"Enter a group / playthrough name." end
    c.playthroughName=name
    return c
end
function ST.resumeChapter(c,id)
    ST.reconcileChapters(c)
    local ch=ST.chapter(c,id)
    if not ch then return nil,"Chapter no longer exists." end
    if #ch.scenes==0 then return nil,"Assign a scene to this chapter before resuming." end
    if c.playthroughStatus=="Completed" or c.playthroughStatus=="Archived" then return nil,"Reopen this adventure first by changing its status." end
    local sid=valid(ch.scenes,ch.bookmark) and ch.bookmark or ch.scenes[1]
    c.activeModule="" -- chapter resume is not a module filter
    return ST.activate(c,sid)
end
function ST.resumePlaythrough(c)
    ST.reconcileChapters(c)
    if c.playthroughStatus=="Completed" or c.playthroughStatus=="Archived" then return nil,"Reopen this adventure first by changing its status." end
    if not ST.record(c,"scene",c.activeScene) then
        local ch=ST.chapter(c,c.activeChapter)
        if not ch or #ch.scenes==0 then return nil,"Add or assign a scene to the active chapter first." end
        return ST.resumeChapter(c,ch.id)
    end
    return ST.activate(c,c.activeScene)
end
-- Only locally authored or player-entered bookmark data. Never references GM
-- records and does not accept network messages. Sync is a later milestone.
function ST.personalAdventures()
    local p=ST.db.player
    if type(p.adventures)~="table" then p.adventures={} end
    return p.adventures
end
function ST.savePersonalAdventure(raw,id)
    local list=ST.personalAdventures(); local r=id and ST.find(list,id)
    if id and not r then return nil,"Bookmark no longer exists." end
    local v={title=ST.clean(raw.title,100),group=ST.clean(raw.group,100),chapter=ST.clean(raw.chapter,100),notes=ST.clean(raw.notes,12000),status=raw.status}
    if v.title=="" then return nil,"Enter an adventure name." end
    if not valid(ST.playthroughStates,v.status) then return nil,"Choose a valid status." end
    if not r then
        if #list>=40 then return nil,"Personal adventure bookmark limit reached." end
        r={id=ST.id()}; list[#list+1]=r
    end
    for k,x in pairs(v) do r[k]=x end
    r.updated=ST.now()
    return r
end
function ST.deletePersonalAdventure(id)
    local list=ST.personalAdventures(); local _,i=ST.find(list,id)
    if not i then return false end
    table.remove(list,i); return true
end
