local _,ST=...
-- Local narrative dice, never presented as Blizzard's server-verified /roll.
function ST.parseDice(s)
    s=ST.trim(s):lower():gsub("%s+","")
    local count,sides,mod=s:match("^(%d*)d(%d+)([+-]%d+)$")
    if not count then count,sides=s:match("^(%d*)d(%d+)$"); mod="0" end
    if not count then return nil,"Use dice notation such as d20, 2d6+3 or 1d100-10." end
    count=count=="" and 1 or ST.integer(count,1,50)
    sides=ST.integer(sides,2,1000) mod=ST.integer(mod,-10000,10000)
    if not count or not sides or not mod then return nil,"Limits: 1-50 dice, 2-1000 sides, modifier +/-10000." end
    return {count=count,sides=sides,mod=mod,notation=count.."d"..sides..(mod>0 and "+"..mod or mod<0 and tostring(mod) or "")}
end
function ST.roll(s,mode,dc,rng)
    local spec,err=ST.parseDice(s) if not spec then return nil,err end
    mode=mode or "Normal"
    if mode~="Normal" and mode~="Advantage" and mode~="Disadvantage" then return nil,"Invalid roll mode." end
    if mode~="Normal" and spec.count~=1 then return nil,"Advantage/disadvantage requires one die." end
    if dc=="" then dc=nil end
    if dc~=nil then dc=ST.integer(dc,-60000,60000); if not dc then return nil,"DC must be a whole number (-60000 to 60000)." end end
    rng=rng or math.random
    local dice,total={},0
    for i=1,(mode=="Normal" and spec.count or 2) do
        local die=rng(1,spec.sides)
        dice[#dice+1]=die total=total+die
    end
    if mode=="Advantage" then total=math.max(dice[1],dice[2]) elseif mode=="Disadvantage" then total=math.min(dice[1],dice[2]) end
    total=total+spec.mod
    local result={notation=spec.notation,dice=dice,total=total,mode=mode,dc=dc}
    result.success=dc~=nil and total>=dc or nil
    if dc~=nil and total<dc then result.success=false end
    result.text="[Local RP roll] "..spec.notation.." ("..mode..") ["..table.concat(dice,", ").."] = "..total
    if dc~=nil then result.text=result.text.." vs DC "..dc..": "..(result.success and "success" or "failure") end
    return result
end
