-- Local opt-in card projection; never returns notes, identity blobs or journals.
local _,ST=...
local B=BrokenCompassQuillBridge
if not B then return end
function B.cardSheets()
 local out={}
 for _,s in ipairs(ST.db and ST.db.player and ST.db.player.sheets or {}) do
  out[#out+1]={id=s.id,title=s.title}
 end
 return out
end
function B.cardSheet(id)
 local s=ST.db and ST.db.player and ST.find(ST.db.player.sheets,id)
 if not s then return end
 return {revision=tonumber(s.cardRevision) or 0,title=s.title,concept=s.concept,abilities=s.abilities,inventory=s.inventory,conditions=s.conditions}
end

-- Explicit exchange only: use the native shareable sheet validator, never private notes or provider identity blobs.
function B.exchangeSheet(id,fields)
 local s=ST.db and ST.db.player and ST.find(ST.db.player.sheets,id)
 if not s then return nil,'Choose a saved Quill sheet.' end
 local copy={title=s.title,concept='',abilities='',inventory='',conditions=''}
 for _,k in ipairs({'concept','abilities','inventory','conditions'}) do if not fields or fields[k] then copy[k]=s[k] end end
 return ST.exportSheet(copy,false)
end
function B.exchangeInspectSheet(code)
 local p,e=ST.inspectSheetTransfer(code)
 if not p or p.kind~='Shareable' or #p.sheets~=1 then return nil,e or 'Only shareable single sheets are supported.' end
 local s=p.sheets[1]
 if s.notes~='' or s.identity~='' or s.icon~='' then return nil,'Private or external identity fields are not supported.' end
 if not ST.db or not ST.db.player or #ST.db.player.sheets>=24 then return nil,'Quill sheet library is full or unavailable.' end
 return s
end
function B.exchangeAddSheet(code)
 local s,e=B.exchangeInspectSheet(code);if not s then return nil,e end
 local r,err=ST.saveSheet(s);return r and r.id,err
end
function B.exchangeUndoSheet(id)
 for i,s in ipairs(ST.db.player.sheets) do if s.id==id then table.remove(ST.db.player.sheets,i);return end end
end
