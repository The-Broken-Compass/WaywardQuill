-- Saved-scene association is local to the materialized campaign; no GM text is sent.
local _,ST=...
local function bridge()
 local b=BrokenCompassSceneDirector
 if type(b)=='table' and b.version==1 and b.edition==ST.edition and type(b.choices)=='function' and type(b.invite)=='function' and type(b.finish)=='function' then return b end
end
function ST.sceneAtmosphereChoices()
 local b=bridge();return b and ST.call(b.choices) or {}
end
local function valid(id)
 for _,r in ipairs(ST.sceneAtmosphereChoices()) do if r.id==id then return true end end
end
local function scene(c,id)
 if not ST.db or not c or ST.campaign(c.id)~=c then return end
 return ST.record(c,'scene',id)
end
function ST.setSceneAtmosphere(c,id,recipe)
 local r=scene(c,id);if not r then return false,'Select a saved scene.' end
 if recipe~=nil and not valid(recipe) then return false,'Choose an available Horizon atmosphere.' end
 r.horizonAtmosphere=recipe;return true,recipe and 'Atmosphere saved locally for this scene.' or 'Atmosphere cleared.'
end
function ST.inviteSceneAtmosphere(c,id)
 local r=scene(c,id);local b=bridge()
 if not b or not r or not valid(r.horizonAtmosphere) then return false,'Select a saved atmosphere and enable matching Horizon.' end
 if c.activeScene~=id then return false,'Activate this scene in Run before inviting.' end
 local ok,a,msg=pcall(b.invite,r.horizonAtmosphere);if not ok then return false,'Horizon unavailable.' end;return a,msg
end
function ST.endSceneAtmosphere()
 local b=bridge();if not b then return false,'Matching Horizon unavailable.' end
 local ok,a,msg=pcall(b.finish);if not ok then return false,'Horizon unavailable.' end;return a,msg
end
