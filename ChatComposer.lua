local _,ST=...
-- A standalone chat composer, not a replacement/hook for ChatFrame edit boxes.
local C={limit=12000,channels={'SAY','EMOTE','PARTY','RAID','GUILD','WHISPER'}};ST.RPComposer=C
local allowed={SAY=true,EMOTE=true,PARTY=true,RAID=true,GUILD=true,WHISPER=true}
local volatile={text='',channel='SAY',recipient='',sent=0}
local function combat() return type(InCombatLockdown)=='function' and ST.call(InCombatLockdown)~=false end
local function normalize(s)
 if not ST.safe(s) or type(s)~='string' then return '' end
 s=s:gsub('\r\n','\n'):gsub('\r','\n'):gsub('[%z\1-\8\11\12\14-\31\127]','')
 if #s>C.limit then local n=C.limit;while n>0 and s:byte(n+1)>=128 and s:byte(n+1)<192 do n=n-1 end;s=s:sub(1,n) end
 return s
end
function C.draft()
 if not ST.db then ST.init() end
 local guid=ST.call(UnitGUID,'player')
 if type(guid)~='string' or guid=='' or #guid>128 or guid:find('[%s%c]') then return volatile,false end
 if type(ST.db.rpComposerDrafts)~='table' then ST.db.rpComposerDrafts={} end
 local d=ST.db.rpComposerDrafts[guid]
 if type(d)~='table' then d={};ST.db.rpComposerDrafts[guid]=d end
 d.text=normalize(d.text);d.channel=allowed[d.channel] and d.channel or 'SAY';d.recipient=ST.clean(d.recipient,100)
 d.sent=ST.integer(d.sent,0,#ST.passages(d.text)) or 0
 return d,true
end
function C.update(d,text,channel,recipient)
 if d.sent>0 then return false,'Edit remaining or clear before changing a partially sent draft.' end
 if not allowed[channel] then return false,'Choose a channel.' end
 d.text=normalize(text);d.channel=channel;d.recipient=ST.clean(recipient,100);return true
end
function C.clear(d) d.text='';d.sent=0 end
function C.editRemaining(d)
 local parts=ST.passages(d.text);local remaining={};for i=d.sent+1,#parts do remaining[#remaining+1]=parts[i] end
 d.text=table.concat(remaining,'\n');d.sent=0
end
local function destination(d)
 if combat() then return nil,'Chat sending is paused in combat.' end
 if d.channel=='WHISPER' then
  if ST.messagingRestricted() then return nil,'Chat is restricted or unavailable right now.' end
  local target=ST.networkName(d.recipient)
  if not target then return nil,'Enter a valid native player name (not an RP display name).' end
  return target
 end
 return ST.channelAllowed(d.channel)
end
function C.preview(d)
 local parts=ST.passages(d.text)
 if #parts==0 or d.sent>=#parts then return nil,'Write a message first.' end
 -- Review is possible without a network connection; actual send rechecks eligibility.
 local dest=d.channel=='WHISPER' and ST.networkName(d.recipient) or d.channel
 if d.channel=='WHISPER' and not ST.networkName(d.recipient) then return nil,'Enter a valid native whisper recipient.' end
 if not allowed[d.channel] then return nil,'Choose a channel.' end
 return {draft=d,text=d.text,channel=d.channel,recipient=d.recipient,dest=dest,parts=parts,index=d.sent+1}
end
function C.send(d,p)
 if not p or p.draft~=d or p.text~=d.text or p.channel~=d.channel or p.recipient~=d.recipient or p.index~=d.sent+1 then return nil,'Draft changed. Review again.' end
 local part=p.parts[p.index];if not part then return nil,'Nothing left to send.' end
 local dest,err=destination(d);if not dest then return nil,err end
 local ok
 if d.channel~='WHISPER' then ok,err=ST.sendPassage(part,d.channel)
 else
  local fn=(C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
  if not ST.safe(fn) or type(fn)~='function' then return nil,'Chat API unavailable.' end
  local success,result=pcall(fn,ST.plain(part),'WHISPER',nil,dest)
  ok=success and ST.safe(result) and result~=false and (type(result)~='number' or result==0)
  if not ok then err='Chat was refused.' end
 end
 if not ok then return nil,err end
 d.sent=d.sent+1;p.index=p.index+1
 if d.sent==#p.parts then C.clear(d);return true,'All passages submitted.',true end
 return true,'Passage submitted.',false
end
-- The only send path in the UI is a deliberate hardware button click.
function ST.openRPComposer(ui)
 if not ui then return false end
 local d,persistent=C.draft()
 if not ST.rpComposerFrame then
  local f=CreateFrame('Frame','WaywardQuillRPComposer',UIParent,'BackdropTemplate');ST.rpComposerFrame=f
  f:SetSize(700,560);f:SetPoint('CENTER');f:SetFrameStrata('DIALOG');f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true)
  if ST.bookWindow then ST.bookWindow(f,'BookPage') end
  local head=ui.label(f,'ROLEPLAY COMPOSER',30,-25,'GameFontNormalLarge');head:SetWidth(580)
  local drag=CreateFrame('Frame',nil,f);drag:SetPoint('TOPLEFT',25,-14);drag:SetSize(590,40);drag:EnableMouse(true);drag:RegisterForDrag('LeftButton');drag:SetScript('OnDragStart',function()f:StartMoving()end);drag:SetScript('OnDragStop',function()f:StopMovingOrSizing()end)
  local desc=ui.label(f,'Write or paste several paragraphs. Enter adds a line; nothing sends automatically.',30,-62,'GameFontHighlightSmall');desc:SetWidth(630)
  local body=ui.scrollBox(f,30,-84,640,228,C.limit,false,true)
  if body.SetMaxBytes then body:SetMaxBytes(C.limit) end
  local count=ui.label(f,'',30,-321,'GameFontHighlightSmall');count:SetWidth(630)
  local channel,recipient,send,review,edit,clear,selectAll,target,mouseMode
  local nextText=ui.label(f,'',30,-409,'GameFontHighlightSmall');nextText:SetWidth(640)
  local status=ui.label(f,'',30,-493,'GameFontHighlightSmall');status:SetWidth(640)
  local syncing=false;local state,plan,stored;local clearArmed=false
  local editorLocked
  -- Native EditBox mouse handling is the default for this composer only.
  -- Other Quill editors keep their existing assisted viewport selection.
  local function assisted() return ST.db.settings.rpComposerAssistedMouse==true end
  local function applyMouseMode()
   local useAssist=assisted() and not editorLocked
   local surface=body.selectionSurface
   if surface then
    if not useAssist then surface:Hide() else surface:Show() end
    surface:EnableMouse(useAssist)
    if surface.SetMouseClickEnabled then surface:SetMouseClickEnabled(useAssist) end
    if surface.SetMouseMotionEnabled then surface:SetMouseMotionEnabled(useAssist) end
   end
   if mouseMode then mouseMode:SetText(assisted() and 'Mouse: Assisted' or 'Mouse: Native') end
  end
  local function setEditorLocked(locked)
   if editorLocked~=locked then
    editorLocked=locked
    local prior=syncing;syncing=true;body:SetEditorReadOnly(locked);syncing=prior
    applyMouseMode()
   end
  end
  body:HookScript('OnShow',applyMouseMode)
  local function enable(b,v)if v then b:Enable()else b:Disable()end end
  local function refresh(msg)
   local n=#ST.passages(state.text);count:SetText(('%d / %d bytes | %d passages | %d submitted%s'):format(#state.text,C.limit,n,state.sent,stored and '' or ' | session only'))
   local locked=state.sent>0;setEditorLocked(locked);enable(channel,not locked);if locked then recipient:ClearFocus();recipient:EnableMouse(false) else recipient:EnableMouse(true) end
   if recipient.SetEnabled then recipient:SetEnabled(not locked and state.channel=='WHISPER') elseif recipient.Enable and recipient.Disable then if not locked and state.channel=='WHISPER' then recipient:Enable()else recipient:Disable()end end
   enable(edit,locked);enable(send,plan~=nil and plan.parts[plan.index]~=nil);enable(review,n>state.sent);enable(target,not locked and state.channel=='WHISPER');enable(selectAll,not locked);enable(mouseMode,not locked)
   if plan and plan.parts[plan.index] then nextText:SetText(ST.plain(('Next %d/%d to %s: %s'):format(plan.index,#plan.parts,plan.dest,plan.parts[plan.index]))) else nextText:SetText('Review the draft and destination to preview the next message.') end
   if msg then status:SetText(ST.plain(msg)) end
  end
  local function loadFields()
   syncing=true;setEditorLocked(false);ui.setBox(body,state.text);channel:SetValue(state.channel);ui.setBox(recipient,state.recipient);syncing=false
  end
  local function changed()
   if syncing or not state then return end
   local raw=body:GetText();local oldText,oldChannel,oldRecipient=state.text,state.channel,state.recipient
   local ok=C.update(state,raw,channel.value,recipient:GetText());if not ok then return end
   local clipped=raw~=state.text
   if clipped then syncing=true;body:SetText(state.text);body:SetCursorPosition(#state.text);syncing=false end
   if oldText==state.text and oldChannel==state.channel and oldRecipient==state.recipient then return end
   plan=nil;clearArmed=false;clear:SetText('Clear draft');refresh(clipped and 'Input normalized or shortened to the byte limit. Review the saved text.' or 'Draft saved locally. Review before sending.')
  end
  channel=ui.cycle(f,C.channels,30,-349,116,changed)
  recipient=ui.box(f,154,-349,226,24,100,false);recipient:SetTextInsets(6,6,0,0)
  target=ui.action(f,'Use target',389,-349,100,function()if state.sent>0 or state.channel~='WHISPER' then return end;local name=ST.networkUnit('target');if name and ST.call(UnitIsPlayer,'target')==true then recipient:SetText(name);changed()else refresh('Target a player first.')end end)
  review=ui.action(f,'Review draft',500,-349,170,function()
   -- Commit the visible fields before reviewing; focus-loss callbacks can
   -- arrive even if the native text is unchanged.
   body:ClearFocus();recipient:ClearFocus();if state.sent==0 then changed() end
   clearArmed=false;clear:SetText('Clear draft');plan=nil;local msg;plan,msg=C.preview(state)
   refresh(plan and 'Reviewed. Click Send next for each message.' or msg)
  end)
  selectAll=ui.action(f,'Select all',30,-380,100,function()if state.sent==0 then body:SetFocus();body:HighlightText()end end)
  clear=ui.action(f,'Clear draft',140,-380,120,function()
   if state.text~='' and not clearArmed then clearArmed=true;clear:SetText('Confirm clear');refresh('Click Confirm clear to discard this local draft.');return end
   C.clear(state);plan=nil;clearArmed=false;clear:SetText('Clear draft');loadFields();refresh('Draft cleared. No chat sent.');body:SetFocus()
  end)
  edit=ui.action(f,'Edit remaining',270,-380,130,function()C.editRemaining(state);plan=nil;clearArmed=false;clear:SetText('Clear draft');loadFields();refresh('Only unsent passages remain. Review again.')end)
  send=ui.action(f,'Send next',500,-457,170,function()
   clearArmed=false;clear:SetText('Clear draft');local ok,msg,done=C.send(state,plan)
   if not ok then
    -- Keep a valid plan after a transient refusal. Never retry automatically.
    if not plan or plan.text~=state.text or plan.channel~=state.channel or plan.recipient~=state.recipient or plan.index~=state.sent+1 then plan=nil end
    refresh((msg or 'Chat was refused.')..(plan and ' No passage advanced. Click Send next to retry.' or ' Review the draft again.'))
    return
   elseif done then plan=nil;loadFields()end;refresh(msg)
  end)
  mouseMode=ui.action(f,'Mouse: Native',30,-457,150,function()
   if editorLocked then return end
   ST.db.settings.rpComposerAssistedMouse=not assisted();applyMouseMode()
   refresh(assisted() and 'Assisted mouse selection enabled.' or 'Native mouse selection enabled.')
  end)
  local close=ui.action(f,'x',642,-20,28,function()f:Hide()end)
  local minimize=ui.action(f,'_',608,-20,28,function()f.minimize()end)
  local grip=ui.action(f,'/',0,0,18,function()end)
  grip:ClearAllPoints();grip:SetPoint('BOTTOMRIGHT',f,'BOTTOMRIGHT',-16,16);grip:SetSize(18,18)
  f.bcResizeGrip=grip
  local function tip(b,text)
   b:SetScript('OnEnter',function(self)if GameTooltip then GameTooltip:SetOwner(self,'ANCHOR_TOP');GameTooltip:SetText(text);GameTooltip:Show()end end)
   b:SetScript('OnLeave',function()if GameTooltip then GameTooltip:Hide()end end)
  end
  tip(mouseMode,'Switch between native and assisted mouse selection');tip(grip,'Drag to resize the writing area');tip(minimize,'Minimize composer');tip(close,'Close composer (draft saved)')
  local function num(v) return ST.safe(v) and type(v)=='number' and v==v and math.abs(v)<math.huge end
  local function clamp(v,lo,hi,default) return num(v) and math.max(lo,math.min(hi,v)) or default end
  local function pref()
   local settings=ST.db.settings
   if type(settings.rpComposerWindow)~='table' then settings.rpComposerWindow={} end
   return settings.rpComposerWindow
  end
  local function place(w,x,y)w:ClearAllPoints();w:SetPoint('TOPLEFT',x,y)end
  local function layout(w,h)
   local dx,dy=w-700,h-560
   f:SetSize(w,h);head:SetWidth(w-120);drag:SetSize(w-100,40);desc:SetWidth(w-70)
   body:SetEditorViewportSize(w-60,228+dy)
   place(count,30,-321-dy);count:SetWidth(w-70)
   place(channel,30,-349-dy);place(recipient,154,-349-dy);recipient:SetSize(226+dx,24)
   place(target,389+dx,-349-dy);place(review,500+dx,-349-dy)
   place(selectAll,30,-380-dy);place(clear,140,-380-dy);place(edit,270,-380-dy)
   place(nextText,30,-409-dy);nextText:SetWidth(w-60)
   place(mouseMode,30,-457-dy);place(send,500+dx,-457-dy);place(status,30,-493-dy);status:SetWidth(w-88)
   place(close,642+dx,-20);place(minimize,608+dx,-20)
  end
  local function fit()
   local w,h=UIParent:GetWidth(),UIParent:GetHeight()
   if num(w) and num(h) and w>20 and h>20 then f:SetScale(math.min(1,(w-20)/f:GetWidth(),(h-20)/f:GetHeight()))end
  end
  local sizing
  local function stop() sizing=nil;grip:SetScript('OnUpdate',nil) end
  grip:SetScript('OnMouseDown',function(_,mouse)
   if mouse~='LeftButton' then return end
   local x,y=ST.call(GetCursorPosition);local scale=ST.call(f.GetEffectiveScale,f)
   if not num(x) or not num(y) or not num(scale) or scale<=0 then return end
   local left,top=ST.call(f.GetLeft,f),ST.call(f.GetTop,f)
   if num(left) and num(top) then f:ClearAllPoints();f:SetPoint('TOPLEFT',UIParent,'BOTTOMLEFT',left,top)end
   sizing={x=x,y=y,w=f:GetWidth(),h=f:GetHeight(),scale=scale}
   grip:SetScript('OnUpdate',function()
    if not sizing then return end
    if type(IsMouseButtonDown)=='function' and ST.call(IsMouseButtonDown,'LeftButton')~=true then stop();fit();return end
    local cx,cy=ST.call(GetCursorPosition)
    if not num(cx) or not num(cy) then stop();return end
    local w=math.floor(clamp(sizing.w+(cx-sizing.x)/sizing.scale,620,1200,700)+.5)
    local h=math.floor(clamp(sizing.h+(sizing.y-cy)/sizing.scale,500,900,560)+.5)
    if w~=f:GetWidth() or h~=f:GetHeight() then layout(w,h);local p=pref();p.width,p.height=w,h end
   end)
  end)
  grip:SetScript('OnMouseUp',function()stop();fit()end);grip:SetScript('OnHide',stop)
  local bar=CreateFrame('Frame',nil,UIParent,'BackdropTemplate');f.compactBar=bar
  bar:SetSize(224,36);bar:SetPoint('CENTER');bar:SetFrameStrata('DIALOG');bar:SetClampedToScreen(true);bar:SetMovable(true);bar:EnableMouse(true)
  if ST.bookWindow then ST.bookWindow(bar,'BookPage')end
  bar:RegisterForDrag('LeftButton');bar:SetScript('OnDragStart',function()bar:StartMoving()end);bar:SetScript('OnDragStop',function()bar:StopMovingOrSizing()end)
  local title=bar:CreateFontString(nil,'OVERLAY','GameFontNormal');title:SetPoint('CENTER',bar,'CENTER',0,0);title:SetSize(152,22);title:SetJustifyH('CENTER');title:SetJustifyV('MIDDLE');title:SetText('RP Composer')
  local face=title:GetFont();if face then title:SetFont(face,13,'OUTLINE')end;if title.SetWordWrap then title:SetWordWrap(false)end
  local function fitBar()
   local w,h=UIParent:GetWidth(),UIParent:GetHeight();if num(w) and num(h) and w>32 and h>32 then bar:SetScale(math.min(1,(w-32)/224,(h-32)/36))end
  end
  function f.minimize()
   if not f:IsShown() then return end
   fitBar()
   local x,y=ST.call(f.GetCenter,f);local ux,uy=ST.call(UIParent.GetCenter,UIParent)
   local fs,bs,us=ST.call(f.GetEffectiveScale,f),ST.call(bar.GetEffectiveScale,bar),ST.call(UIParent.GetEffectiveScale,UIParent)
   bar:ClearAllPoints()
   if num(x) and num(y) and num(ux) and num(uy) and num(fs) and num(bs) and num(us) and bs>0 then bar:SetPoint('CENTER',UIParent,'CENTER',(x*fs-ux*us)/bs,(y*fs-uy*us)/bs)else bar:SetPoint('CENTER',UIParent,'CENTER')end
   f:Hide();bar:Show()
  end
  local expand=ui.action(bar,'+',9,-7,22,function()ST.openRPComposer(ui)end);expand:SetSize(22,22);tip(expand,'Expand RP Composer')
  local dismiss=ui.action(bar,'x',193,-7,22,function()bar:Hide()end);dismiss:SetSize(22,22);tip(dismiss,'Close composer (draft saved)')
  bar:Hide()
  local watcher=CreateFrame('Frame');pcall(watcher.RegisterEvent,watcher,'DISPLAY_SIZE_CHANGED');pcall(watcher.RegisterEvent,watcher,'UI_SCALE_CHANGED')
  watcher:SetScript('OnEvent',function()if f:IsShown() then stop();fit()end;if bar:IsShown() then fitBar()end end)
  body:HookScript('OnTextChanged',changed);recipient:HookScript('OnTextChanged',changed)
  f:HookScript('OnHide',function()stop();plan=nil;clearArmed=false;body:ClearFocus();recipient:ClearFocus()end)
  f.open=function(newState,isStored)state,stored=newState,isStored;plan=nil;clearArmed=false;clear:SetText('Clear draft');loadFields();refresh('Choose a channel and review. One click sends one passage.');local p=pref();layout(clamp(p.width,620,1200,700),clamp(p.height,500,900,560));fit();bar:Hide();f:Show();applyMouseMode();if state.sent==0 then body:SetFocus()end end
  if UISpecialFrames then table.insert(UISpecialFrames,'WaywardQuillRPComposer') end
  f:Hide()
 end
 local f=ST.rpComposerFrame;if f:IsShown() then if f.Raise then f:Raise() end;return true end
 f.open(d,persistent);return true
end
