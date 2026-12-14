local _,ST=...
-- Local reusable cast and scene authoring. All mechanics remain optional.
local W={}; ST.workshop=W
function W.npcs()
 if type(ST.db.workshopNPCs)~='table' then ST.db.workshopNPCs={} end
 return ST.db.workshopNPCs
end
function W.saveNPC(raw,id)
 local list=W.npcs(); local old=id and ST.find(list,id)
 if id and not old then return nil,'NPC no longer exists.' end
 if not old and #list>=80 then return nil,'Compendium is full.' end
 local v={}; for k,n in pairs(ST.fieldSpec.npc) do v[k]=ST.clean(raw[k],n) end
 if v.title=='' then return nil,'Enter an NPC name.' end
 if old then for k,x in pairs(v) do old[k]=x end;return old end
 v.id=ST.id();list[#list+1]=v;return v
end
function W.copyNPC(c,id)
 local r=ST.find(W.npcs(),id); if not r then return nil,'Choose a saved NPC.' end
 return ST.upsert(c,'npc',r)
end
function W.removeNPC(id)
 local _,i=ST.find(W.npcs(),id);if not i then return false end;table.remove(W.npcs(),i);return true
end
-- Three scene wizard: opening plus two optional outcome scenes. Uses native
-- scene references, objectives and flags, so existing Run and package tools work.
function W.build(c,raw)
 if not c or ST.campaign(c.id)~=c then return nil,'Choose a saved adventure.' end
 ST.migrateContent(c)
 local title=ST.clean(raw.title,80);local narration=ST.clean(raw.narration,12000)
 local goal=ST.clean(raw.goal,100);local a=ST.clean(raw.labelA,80);local b=ST.clean(raw.labelB,80)
 local outA=ST.clean(raw.outcomeA,12000);local outB=ST.clean(raw.outcomeB,12000)
 if title=='' or narration=='' or goal=='' or a=='' or b=='' or outA=='' or outB=='' then return nil,'Fill in the title, opening, objective and both choices and outcomes.' end
 if #c.scenes+3>ST.limits.scenes or #c.objectives>=ST.limits.objectives or #c.encounters>=ST.limits.encounters then return nil,'Adventure content limit reached.' end
 local npc=raw.npc and ST.record(c,'npc',raw.npc)
 if raw.npc and not npc then return nil,'Selected NPC no longer exists.' end
 local handout=raw.handout and ST.find(c.handouts,raw.handout)
 if raw.handout and not handout then return nil,'Selected handout no longer exists.' end
 local checkpoint={scenes=#c.scenes,objectives=#c.objectives,encounters=#c.encounters,active=c.activeScene,chapters=ST.deepCopy(c.chapters),activeChapter=c.activeChapter}
 local function rollback(err)
  for _,k in ipairs({'scenes','objectives','encounters'}) do while #c[k]>checkpoint[k] do table.remove(c[k]) end end
  c.activeScene=checkpoint.active;c.chapters=checkpoint.chapters;c.activeChapter=checkpoint.activeChapter;return nil,err
 end
 local x,e=ST.upsert(c,'scene',{title=title..' / '..ST.clean(a,16),narration=outA});if not x then return rollback(e) end
 local y,e=ST.upsert(c,'scene',{title=title..' / '..ST.clean(b,16),narration=outB});if not y then return rollback(e) end
 local s,e=ST.upsert(c,'scene',{title=title,narration=narration,labelA=a,labelB=b,nextA=x.id,nextB=y.id,notes=raw.notes});if not s then return rollback(e) end
 local o,e=ST.saveAdvanced(c,'objectives',{title=goal,description=goal,initial='Pending'});if not o then return rollback(e) end
 local ns=npc and {npc.id} or {};local hs=handout and {handout.id} or {}
 local r,e=ST.saveSceneMeta(c,s.id,{goal=goal,objectives={o.id},npcs=ns,handouts=hs});if not r then return rollback(e) end
 local enc,e=ST.saveAsset(c,'encounter',{title=title,briefing=narration,scenes={s.id,x.id,y.id},objectives={o.id},npcs=ns,handouts=hs,actors={}});if not enc then return rollback(e) end
 -- Place opening before the outcome pages in the scene list.
 table.remove(c.scenes);table.insert(c.scenes,checkpoint.scenes+1,s)
 for _,ch in ipairs(c.chapters or {}) do for i,id in ipairs(ch.scenes) do if id==s.id then table.remove(ch.scenes,i);for j,v in ipairs(ch.scenes) do if v==x.id then table.insert(ch.scenes,j,s.id);break end end;break end end end
 if checkpoint.active=='' then c.activeScene=s.id end;ST.reconcileChapters(c)
 return {scene=s,encounter=enc,objective=o}
end
function W.resolve(c,sceneID,branch,objectiveID,state)
 local s=c and ST.record(c,'scene',sceneID);if not s then return nil,'Choose an active scene.' end
 local o=ST.find(c.objectives,objectiveID);local linked=false
 for _,id in ipairs(s.objectives or {}) do if id==objectiveID then linked=true end end
 if not linked or not o or (state~='Complete' and state~='Failed') then return nil,'Choose a linked objective and result.' end
 local nextScene,e=ST.follow(c,sceneID,branch);if not nextScene then return nil,e end
 ST.setProgress(c,'objectives',objectiveID,state);return nextScene
end
-- Direct handouts: WQH1 public projection only; scoped whisper, bounded chunks,
-- no automatic acceptance. Session-only offers; saved accepted copies use Player.
local H={prefix='WQHAND1',inbox={},buffers={},seen={},queue={},nonce=0,lastSend=-100};ST.handoutNet=H
local function api(k,legacy) local f=C_ChatInfo and C_ChatInfo[k];if ST.edition=='Forever' and ST.safe(f) and f==nil then f=legacy end;if ST.safe(f) and type(f)=='function' then return f end end
function H.register()
 H.registered=false;local f=api('RegisterAddonMessagePrefix',RegisterAddonMessagePrefix);if not f then return false end
 local ok,r=pcall(f,H.prefix);local v=api('IsAddonMessagePrefixRegistered',IsAddonMessagePrefixRegistered)
 if not ok or not ST.safe(r) or (r~=0 and r~=1 and r~=true and not(ST.edition=='Forever' and r==nil and v)) then return false end
 local raw=C_ChatInfo and C_ChatInfo.IsAddonMessagePrefixRegistered
 if (v or not ST.safe(raw) or raw~=nil) and ST.call(v,H.prefix)~=true then return false end;H.registered=true;return true
end
local function allowed() return H.registered and ST.db and not ST.messagingRestricted() and (ST.call(InCombatLockdown)==false or (ST.edition=='Forever' and InCombatLockdown==nil)) end
local function scoped(n)
 local k=ST.networkKey(n);if not k or (ST.ProfileReader and ST.ProfileReader.ignored(n)) or k==ST.networkKey(ST.networkUnit('player')) then return false end
 if ST.call(UnitIsPlayer,'target')==true and ST.networkKey(ST.networkUnit('target'))==k then return true end
 for _,x in ipairs(ST.readyGroup()) do if ST.networkKey(x)==k then return true end end
 return false
end
local function count(t) local n=0;for _ in pairs(t) do n=n+1 end;return n end
local function hex(s) return (s:gsub('.',function(c)return string.format('%02x',c:byte())end)) end
local function unhex(s) return (s:gsub('..',function(c)return string.char(tonumber(c,16))end)) end
function H.expire()
 local now=ST.now();for _,t in ipairs({H.inbox,H.buffers,H.seen}) do for k,v in pairs(t) do if v.expires<=now then t[k]=nil end end end
 if H.queue[1] and H.queue[1].expires<=now then H.queue={};H.status="Transfer expired. Use WQH1 or try again." end
end
function H.pending() H.expire();local a={};for k,v in pairs(H.inbox) do if (ST.db and ST.db.settings.handoutReceive==false) or (ST.ProfileReader and ST.ProfileReader.ignored(v.sender)) then H.inbox[k]=nil else a[#a+1]=v end end;table.sort(a,function(a,b)return a.key<b.key end);return a end
function H.offer(code,target)
 H.expire();if not allowed() or not scoped(target) then return nil,'Use a willing targeted player or group member outside combat.' end
 local v,e=ST.inspectHandout(code);if not v then return nil,e end
 if #code>16000 then return nil,'Direct handouts are limited to 16,000 encoded bytes. Use clipboard exchange for longer handouts.' end
 if #H.queue>0 or ST.now()-H.lastSend<5 then return nil,'Wait for the current transfer and cooldown.' end
 H.nonce=H.nonce+1;local token=string.format('%x-%x-%x',ST.now(),H.nonce,math.random(1,1000000000));local data=hex(code);local total=math.ceil(#data/180)
 for i=1,total do H.queue[i]={packet=string.format('D %s %d/%d %s',token,i,total,data:sub((i-1)*180+1,i*180)),target=ST.networkName(target),expires=ST.now()+90} end
 H.lastSend=ST.now();H.status='Queued for '..ST.networkName(target)..' (not a delivery receipt).';return true
end
function H.tick()
 H.expire();local x=H.queue[1];if not x then return end
 if not allowed() or not scoped(x.target) then H.queue={};H.status='Transfer cancelled: recipient or messaging unavailable.';return end
 local f=api('SendAddonMessage',SendAddonMessage);local ok,r=false,nil;if f then ok,r=pcall(f,H.prefix,x.packet,'WHISPER',x.target) end
 if not ok or not ST.safe(r) or not(r==0 or r==true or (ST.edition=='Forever' and r==nil)) then H.queue={};H.status='Transfer interrupted. Try again or use WQH1.';return end
 table.remove(H.queue,1);if #H.queue==0 then H.status='Packets sent; recipient must review and accept.' end
end
function H.receive(prefix,msg,channel,sender)
 if not allowed() or ST.db.settings.handoutReceive==false or not ST.safe(prefix) or prefix~=H.prefix or not ST.safe(channel) or channel~='WHISPER' or not ST.safe(msg) or type(msg)~='string' or #msg>240 or not scoped(sender) then return end
 H.expire();local token,i,n,data=msg:match('^D ([%x%-]+) (%d+)/(%d+) ([%da-f]+)$');i,n=tonumber(i),tonumber(n)
 if not token or #token>36 or not token:match('^%x+%-%x+%-%x+$') or not i or not n or n<1 or n>178 or i<1 or i>n or #data>180 or #data%2~=0 or (i<n and #data~=180) then return end
 local key=ST.networkKey(sender)..':'..token;if H.seen[key] or H.inbox[key] then return end
 local b=H.buffers[key];if not b then if count(H.buffers)>=8 or count(H.inbox)>=20 or count(H.seen)>=100 then return end;b={parts={},n=n,got=0,expires=ST.now()+90};H.buffers[key]=b end
 if b.n~=n or (b.parts[i] and b.parts[i]~=data) then H.buffers[key]=nil;return end
 if not b.parts[i] then b.parts[i]=data;b.got=b.got+1 end
 if b.got==n then
  H.buffers[key]=nil;H.seen[key]={expires=ST.now()+300};local code=unhex(table.concat(b.parts));if #code>16000 or count(H.inbox)>=20 then return end
  local v=ST.inspectHandout(code);if not v then return end
  H.inbox[key]={key=key,sender=ST.networkName(sender),code=code,record=v,expires=ST.now()+300};ST.print('Handout awaiting review from '..ST.networkName(sender)..'. /quill offers')
 end
end
function H.review(key,accept)
 H.pending();local r=H.inbox[key];if not r then return nil,'Offer expired.' end
 if accept then local v,e=ST.acceptHandout(r.code);if not v then return nil,e end;H.inbox[key]=nil;return v end
 H.inbox[key]=nil;return true
end
function H.connectHub()
 local p=BrokenCompassConnected and BrokenCompassConnected.providers.StorytellersToolkit
 if not p or p.workshop then return end;p.workshop=true
 local old=p.alerts;p.alerts=function(rows) if old then old(rows)end;local n=#H.pending();if n>0 then rows[#rows+1]={source=p.name,kind='Review',title=n..' direct handouts awaiting review',action=function()return SlashCmdList.STORYTELLERSTOOLKIT('offers')end}end end
 local search=p.search;p.search=function(rows)if search then search(rows)end;if ST.db then for _,r in ipairs(W.npcs())do rows[#rows+1]={source=p.name,kind='NPC',title=r.title,action=function()return SlashCmdList.STORYTELLERSTOOLKIT('workshop')end}end end end
end
if CreateFrame then
 local f=CreateFrame('Frame');f:RegisterEvent('ADDON_LOADED');f:RegisterEvent('CHAT_MSG_ADDON');f:SetScript('OnEvent',function(_,ev,...)
  if ev=='ADDON_LOADED' and (...)=='StorytellersToolkit' then H.register();H.connectHub() elseif ev=='CHAT_MSG_ADDON' then H.receive(...) end
 end)
 local elapsed=0;f:SetScript('OnUpdate',function(_,dt) elapsed=elapsed+dt;if elapsed>=0.25 then elapsed=0;H.tick() end end)
end
