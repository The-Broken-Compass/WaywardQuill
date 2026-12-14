local _,ST=...
local L={};ST.CreatorLibrary=L
-- Public recap adapter: no private recap, campaign notes, roster or GM secrets.
local B=BrokenCompassQuillBridge
function L.recap(id)
 local c=ST.db and ST.campaign(id);if not c then return end;local text=ST.publicRecap(c);if text=='' or #text>12000 then return end
 return {id=c.id,title=ST.clean(c.title,100),body=text,author=ST.clean(ST.call(UnitName,'player') or '',100)}
end
if B then B.folkloreRecap=L.recap;B.folkloreRecaps=function()local a={};for _,c in ipairs(ST.db and ST.db.campaigns or {})do local r=L.recap(c.id);if r then a[#a+1]=r end end;return a end end
function L.exportRule(c,id)
 local r=c and ST.find(c.rulesets,id);if not r then return nil,'Select a ruleset.' end;local clean,err=ST.cleanAdvanced('rulesets',r);if not clean then return nil,err end;return 'BCRS1:'..ST.jsonEncode(clean)
end
function L.inspectRule(code)
 if type(code)~='string' or #code>20000 or code:sub(1,6)~='BCRS1:' then return nil,'Invalid ruleset package.' end
 local ok,r=pcall(ST.jsonDecode,code:sub(7));if not ok or type(r)~='table' or ST.isJSONArray(r) then return nil,'Invalid ruleset data.' end
 for k,v in pairs(r)do if not ST.advancedFields.rulesets[k] or type(v)~='string' or #v>ST.advancedFields.rulesets[k] then return nil,'Unexpected ruleset field.' end end
 local v,e=ST.cleanAdvanced('rulesets',r);if not v then return nil,e end;for k,x in pairs(r)do if v[k]~=x then return nil,'Noncanonical ruleset data.' end end;return v
end
function L.importRule(c,code,reviewed)if code~=reviewed then return nil,'Preview exact code first.' end;local r,e=L.inspectRule(code);if not r then return nil,e end;return ST.saveAdvanced(c,'rulesets',r)end
local win
function ST.openCreatorLibrary()
 if not ST.db then return end
 if not win then
 local function camp(n)return ST.db.campaigns[tonumber(n) or 0]end
 local function selection(s)local a,b=s:match('^%s*(%d+)%s*,%s*(%d+)%s*$');return camp(a),tonumber(b)end
 local function packageExport(kind,s)local c,i=selection(s);local r=c and c[kind=='Module' and 'modules' or 'encounters'][i or 0];local code,e=ST.exportPackage(c,kind,r and r.id);return code and 'Copy package. Author content may contain GM secrets: share only with other GMs.' or e,code end
 win=ST.phaseWindow('Creator\'s Library','Choose a campaign number, or campaign,record numbers (e.g. 1,2). Export only authored material you intend to share. Existing Character Exchange and anthologies stay separate.',{
 {'List / help',function()local out={};for i,c in ipairs(ST.db.campaigns)do out[#out+1]=i..'. '..c.title;for _,k in ipairs({'modules','encounters','rulesets'})do for j,r in ipairs(c[k] or {})do out[#out+1]='  '..k..' '..j..': '..r.title end end end;return 'Choose campaign,record numbers.',table.concat(out,'\n')end},
 {'Export adventure',function(_,s)local code,e=ST.exportAdventureDesign(camp(s));return code and 'Copy clean adventure design. Authored GM secrets may be present; share with trusted GMs only.' or e,code end},
 {'Export module',function(_,s)return packageExport('Module',s)end},
 {'Export encounter',function(_,s)return packageExport('Encounter',s)end},
 {'Export ruleset',function(_,s)local c,i=selection(s);local r=c and c.rulesets[i or 0];local code,e=L.exportRule(c,r and r.id);return code and 'Copy BCRS1 ruleset.' or e,code end},
 {'Preview import',function(_,_,s,state)local r,e;if s:sub(1,6)=='BCRS1:' then r,e=L.inspectRule(s)else r,e=ST.inspectPackage(s)end;state.code=r and s or nil;if not r then return e end;state.summary=s;return (r.kind and ST.summaryPackage(r) or ('Ruleset: '..r.title))..'. Review exact code; enter destination campaign number as needed.',nil end},
 {'Confirm import',function(_,a,s,state)if not state.code or s~=state.summary then return 'Preview first.' end;local code=state.code;local c=camp(a);local r,e;if code:sub(1,6)=='BCRS1:' then r,e=L.importRule(c,code,code)else local p=ST.inspectPackage(code);if not p then return 'Invalid package.' end;if p.kind~='Campaign' and not c then return 'Choose destination campaign.' end;r,e=ST.importPackage(code,c)end;if r then state.code=nil;return 'Imported local copy. Nothing published.' end;return e end},
 {'Character exchange',function()local f=SlashCmdList and SlashCmdList.QUIETHORIZON;if f then f('exchange');return 'Opened Character Exchange.' end;return 'Quiet Horizon not installed.'end},
 {'Anthologies',function()local f=SlashCmdList and SlashCmdList.BCFOLKLORE;if f then f('');return 'Opened Living Folklore.' end;return 'Campfire Tales not installed.'end}})
 end;win:Show()
end
SLASH_BCCREATOR1='/bccreator';SlashCmdList=SlashCmdList or {};SlashCmdList.BCCREATOR=function()if not (InCombatLockdown and InCombatLockdown())then ST.openCreatorLibrary()end end
