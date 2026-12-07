local _,ST=...
-- Read-only interoperability. Explicit permission, no automatic imports or sends.
function ST.campfireHooks()
    local out={}
    if type(CampfireTalesDB)~="table" or type(CampfireTalesDB.entries)~="table" then return out end
    for _,r in ipairs(CampfireTalesDB.entries) do
        if type(r)=="table" and not r.private and (r.permission=="Public" or r.permission=="Retelling" or r.permission=="Anonymous") then
            local title,body=ST.clean(r.title,100),ST.clean(r.body,12000)
            if title~="" and body~="" then out[#out+1]={id="hook:"..(#out+1),title=title,body=body,author=r.permission=="Anonymous" and "Anonymous" or ST.clean(r.author,100),permission=r.permission} end
        end
    end
    return out
end
function ST.campfireRecap(c,title,author)
    local body=ST.publicRecap(c,c.session)
    if body=="" then return nil,"No public recap in this session." end
    if #body>12000 then return nil,"Public session recap exceeds Campfire Tales' 12,000-byte limit." end
    title=ST.clean(title,100); if title=="" then title="Session "..c.session.." recap" end
    author=ST.clean(author,100)
    local now=tostring(ST.now()); local id="quill:"..ST.id()
    local vals={id,title,body,"Tale","Fiction",author,"","","",now,now,"","0","","","0","0","Public",id,"","0","0"}
    local parts={} for _,v in ipairs(vals) do parts[#parts+1]=#v..":"..v end
    local data=table.concat(parts); local a,b=1,0
    for i=1,#data do a=(a+data:byte(i))%65521; b=(b+a)%65521 end
    local hex=data:gsub(".",function(ch) return string.format("%02x",ch:byte()) end)
    local lines={"CFTBACKUP2:1/1","E:"..string.format("%04x%04x",b,a)..":"..#hex}
    for i=1,#hex,120 do lines[#lines+1]=hex:sub(i,i+119) end
    lines[#lines+1]="."; lines[#lines+1]="END:1"
    return table.concat(lines,"\n")
end
