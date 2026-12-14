local _,ST=...
function ST.buildWorkshopUI(U)
 local W,H=ST.workshop,ST.handoutNet
 local function modal(w,h,title) local m=U.modal(w,h,title);U.registerModal(m);return m end
 local function label(m,t,x,y,w) local l=U.label(m,t,x,y,'GameFontHighlightSmall');l:SetWidth(w);l:SetWordWrap(true);return l end
 local function field(m,t,x,y,w,max,h) label(m,t,x,y,w);if h then return U.scrollBox(m,x,y-18,w,h,max,false,true) end;return U.box(m,x+5,y-17,w-5,25,max,false) end
 local function status(l,msg) l:SetText(ST.plain(msg or '')) end
 local function go(m) U.showModal(m) end
 local home=modal(700,350,'Storyteller’s Workshop')
 label(home,'Build adventures with reusable cast, linked scenes and optional objectives. Nothing requires dice or a character sheet.',20,-52,650)
 local npc=modal(840,550,'NPC compendium | local reusable cast')
 local nf={};nf.title=field(npc,'Name',20,-54,390,100);nf.role=field(npc,'Role',425,-54,390,150)
 nf.description=field(npc,'Description',20,-105,390,12000,130);nf.dialogue=field(npc,'Dialogue',425,-105,390,12000,130);nf.notes=field(npc,'Private GM notes',20,-271,795,12000,130)
 local ns=label(npc,'',20,-429,795);local nid
 local function fillNPC(r) nid=r and r.id;for k,e in pairs(nf) do U.setBox(e,r and r[k] or '') end;status(ns,r and ('Editing: '..r.title) or 'New NPC draft. Save before selecting another.') end
 U.action(npc,'New draft',20,-465,125,function() U.ask('Clear this NPC draft?',function()fillNPC();go(npc)end) end)
 U.action(npc,'Browse saved',152,-465,125,function() U.ask('Open saved NPC? Unsaved changes to this form will be replaced.',function() U.choose(W.npcs(),nil,function(r)if r then fillNPC(r);go(npc)end end)end) end)
 U.action(npc,'Save NPC',284,-465,125,function()local raw={};for k,e in pairs(nf) do raw[k]=e:GetText() end;local r,e=W.saveNPC(raw,nid);if r then fillNPC(r);status(ns,'Saved: '..r.title)else status(ns,e)end end)
 U.action(npc,'Copy into adventure',416,-465,190,function()local id=nid;if not id then status(ns,'Save the NPC first.');return end;U.choose(ST.db.campaigns,nil,function(c) if c then local r,e=W.copyNPC(c,id);go(npc);status(ns,r and ('Copied into '..c.title..'. Edits stay independent.') or e);U.draw()end end)end)
 U.action(npc,'Delete saved',615,-465,180,function()local id=nid;if not id then return end;U.ask('Delete this compendium entry? Existing campaign copies remain.',function()W.removeNPC(id);fillNPC();go(npc)end)end)
 U.action(npc,'Back',20,-510,110,function()go(home)end)
 local build=modal(900,610,'Living encounter | guided adventure builder')
 local selectedC,selectedNPC,selectedHandout
 local cs=label(build,'Choose an adventure.',20,-45,850)
 local ef={};ef.title=field(build,'Encounter title',20,-100,410,80);ef.goal=field(build,'Objective (freeform)',455,-100,420,100)
 ef.narration=field(build,'Opening narration',20,-153,855,12000,100)
 ef.labelA=field(build,'Choice A',20,-281,410,80);ef.labelB=field(build,'Choice B',455,-281,420,80)
 ef.outcomeA=field(build,'Outcome A / next scene',20,-331,410,12000,125);ef.outcomeB=field(build,'Outcome B / next scene',455,-331,420,12000,125)
 local es=label(build,'',20,-485,855)
 local function c()return selectedC and ST.campaign(selectedC)end
 local function context() status(cs,(c() and c().title or 'Choose an adventure')..' | Cast: '..(c() and ST.record(c(),'npc',selectedNPC) and ST.record(c(),'npc',selectedNPC).title or 'None')..' | Handout: '..(c() and ST.find(c().handouts,selectedHandout) and ST.find(c().handouts,selectedHandout).title or 'None')) end
 U.action(build,'Choose adventure',20,-67,165,function()U.choose(ST.db.campaigns,nil,function(r)if r then selectedC=r.id;selectedNPC=nil;selectedHandout=nil;context();go(build)end end)end)
 U.action(build,'Link cast',194,-67,120,function()if not c() then status(es,'Choose an adventure first.');return end;U.choose(c().npcs,nil,function(r)selectedNPC=r and r.id;context();go(build)end,true)end)
 U.action(build,'Link handout',322,-67,145,function()if not c() then status(es,'Choose an adventure first.');return end;U.choose(c().handouts,nil,function(r)selectedHandout=r and r.id;context();go(build)end,true)end)
 U.action(build,'Create encounter',20,-531,180,function()local raw={npc=selectedNPC,handout=selectedHandout};for k,e in pairs(ef) do raw[k]=e:GetText()end;local r,e=W.build(c(),raw);if not r then status(es,e);return end;status(es,'Created three scenes, one objective and a saved encounter. Open Run to play.');for _,v in pairs(ef) do U.setBox(v,'')end;U.draw()end)
 U.action(build,'Open adventure Run',210,-531,190,function()local id=selectedC; if not c() then status(es,'Choose an adventure first.');return end;build:Hide();U.run(id)end)
 U.action(build,'Back',20,-569,110,function()go(home)end)
 local resolve=modal(720,420,'Living encounter | resolve an objective and choice')
 local rs=label(resolve,'',20,-52,680);local rd=U.scrollBox(resolve,20,-106,680,180,12000,true,true)
 local rc,ro,rbranch='','','A';local result='Complete'
 local function drawResolve()local camp=ST.campaign(rc);local s=camp and ST.record(camp,'scene',camp.activeScene);local o=camp and ST.find(camp.objectives,ro);status(rs,(s and s.title or 'Choose an adventure with an active scene')..' | '..(o and o.title or 'Choose linked objective'));U.setBox(rd,s and ('A: '..s.labelA..'\nB: '..s.labelB..'\n\n'..s.narration) or '')end
 U.action(resolve,'Choose adventure',20,-78,165,function()U.choose(ST.db.campaigns,nil,function(r)if r then rc=r.id;ro='';drawResolve();go(resolve)end end)end)
 U.action(resolve,'Choose objective',194,-78,165,function()local c=ST.campaign(rc);local s=c and ST.record(c,'scene',c.activeScene);local list={};for _,id in ipairs(s and s.objectives or {}) do local o=ST.find(c.objectives,id);if o then list[#list+1]=o end end;U.choose(list,nil,function(r)if r then ro=r.id;drawResolve();go(resolve)end end)end)
 U.cycle(resolve,{'A','B'},20,-300,100,function(v)rbranch=v end);U.cycle(resolve,{'Complete','Failed'},132,-300,150,function(v)result=v end)
 U.action(resolve,'Apply choice and outcome',294,-300,240,function()local c=ST.campaign(rc);local r,e=W.resolve(c,c and c.activeScene,rbranch,ro,result);if r then ro='';drawResolve();status(rs,'Moved to '..r.title..'. Objective marked '..result..'.');U.draw()else status(rs,e)end end)
 U.action(resolve,'Back',20,-370,110,function()go(home)end)
 local send=modal(720,465,'Direct handout | review before sending')
 local ss=label(send,'Choose a saved public handout.',20,-50,680);local preview=U.scrollBox(send,20,-90,680,225,20000,true,true)
 local target=field(send,'Recipient: native game name, not RP alias',20,-326,480,100);local code
 local function chooseHandout() U.choose(ST.db.campaigns,nil,function(c)if c then U.choose(c.handouts,nil,function(r) if r then local e;code,e=ST.exportHandout(r);local v=code and ST.inspectHandout(code);go(send);U.setBox(preview,v and (v.title..' ['..v.kind..']\n\n'..v.body) or '');status(ss,v and 'Public handout preview. GM notes are excluded.' or e)end end)end end)end
 U.action(send,'Choose handout',20,-397,150,chooseHandout)
 U.action(send,'Use target',510,-344,180,function()U.setBox(target,ST.networkUnit('target') or '')end)
 U.action(send,'Send preview',180,-397,150,function()if not code then status(ss,'Choose a handout first.');return end;local to=target:GetText();local ok,e=H.offer(code,to);status(ss,ok and H.status or e)end)
 U.action(send,'Transfer status',340,-397,155,function()status(ss,H.status or 'No transfer yet.')end)
 U.action(send,'Back',565,-397,130,function()go(home)end)
 local inbox=modal(720,470,'Handout offers | review and keep a local copy')
 local ins=label(inbox,'',20,-48,680);local ip=U.scrollBox(inbox,20,-87,680,260,20000,true,true);local key
 local function inboxDraw()local list=H.pending();local r=H.inbox[key] or list[1];key=r and r.key;status(ins,r and ('From '..r.sender..' | '..#list..' pending') or 'No pending offers.');U.setBox(ip,r and (r.record.title..' ['..r.record.kind..']\n\n'..r.record.body) or '')end
 U.action(inbox,'Next offer',20,-365,125,function()local list=H.pending();for i,r in ipairs(list)do if r.key==key then key=list[i%#list+1].key;break end end;inboxDraw()end)
 U.action(inbox,'Accept reviewed',154,-365,165,function()if not key then return end;local r,e=H.review(key,true);if not r then status(ins,e);return end;key=nil;inboxDraw();status(ins,'Saved to Player > Handout inbox.');U.draw()end)
 U.action(inbox,'Decline',329,-365,110,function()if key then H.review(key,false);key=nil;inboxDraw()end end)
 U.action(inbox,'Refresh',450,-365,110,inboxDraw)
 U.action(inbox,'Toggle receiving',20,-408,165,function()ST.db.settings.handoutReceive=ST.db.settings.handoutReceive==false;H.buffers={};H.inbox={};key=nil;inboxDraw();status(ins,ST.db.settings.handoutReceive and 'Receiving enabled.' or 'Receiving disabled; pending offers cleared.')end)
 U.action(inbox,'Back',580,-408,115,function()go(home)end)
 U.action(home,'NPC compendium',20,-105,310,function()go(npc)end);U.action(home,'Build living encounter',350,-105,330,function()context();go(build)end)
 U.action(home,'Resolve active encounter',20,-150,310,function()drawResolve();go(resolve)end);U.action(home,'Send a handout',350,-150,330,function()go(send)end)
 U.action(home,'Review handout offers',20,-195,310,function()inboxDraw();go(inbox)end);U.action(home,'Campaign Builder',350,-195,330,function()home:Hide();U.builder()end)
 label(home,'NPC copies remain independent. Encounters use the existing Run dashboard. Handouts are sent only by explicit action; offers expire and must be accepted to save.',20,-245,655)
 fillNPC()
 return {open=function(mode)if mode=='offers' then inboxDraw();go(inbox)elseif mode=='sendhandout' then go(send)else go(home)end;return true end}
end
