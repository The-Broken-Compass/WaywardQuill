-- Broken Compass shared window controls, v1. No saved content is changed.
local _, A = ...
function A.attachWorkspaceTools(frame, name, x, y, settings, canCompact, notify)
    local function pref()
        local s=settings(); return type(s)=="table" and s or nil
    end
    local function requested()
        local s=pref(); local n=s and tonumber(s.workspaceScale) or 1
        if not n or n~=n then n=1 end
        return math.max(.55,math.min(1.25,n))
    end
    local function fit()
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>20 and h>20 and frame:GetWidth()>0 and frame:GetHeight()>0 then
            frame:SetScale(math.max(.15,math.min(requested(),(w-20)/frame:GetWidth(),(h-20)/frame:GetHeight())))
        end
    end
    local function set(v)
        local s=pref(); if not s then return end
        s.workspaceScale=math.max(.55,math.min(1.25,v)); fit()
    end
    local function button(parent,text,w,px,py,fn,tip)
        local b=(A.newButton and A.newButton(parent) or CreateFrame("Button",nil,parent,"UIPanelButtonTemplate"))
        b:SetSize(w,23); b:SetPoint("TOPLEFT",px,py); b:SetText(text)
        b:SetFrameLevel(parent:GetFrameLevel()+14)
        b:EnableMouse(true); if b.SetMouseClickEnabled then b:SetMouseClickEnabled(true) end; b:RegisterForClicks("LeftButtonUp"); b:SetScript("OnClick",fn)
        if tip then
            b:SetScript("OnEnter",function(self) if GameTooltip then GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText(tip);GameTooltip:Show() end end)
            b:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        end
        return b
    end
    local bar=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    bar:SetSize(224,36);bar:SetPoint("CENTER");bar:SetFrameStrata("DIALOG")
    bar:SetClampedToScreen(true);bar:SetMovable(true);bar:EnableMouse(true)
    bar:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12})
    bar:SetBackdropColor(.075,.059,.05,.98);bar:SetBackdropBorderColor(.63,.43,.24,1)
    if A.bookWindow then A.bookWindow(bar,"BookPage") end
    bar:RegisterForDrag("LeftButton");bar:SetScript("OnDragStart",bar.StartMoving);bar:SetScript("OnDragStop",bar.StopMovingOrSizing)
    local title=bar:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("CENTER",bar,"CENTER",0,0);title:SetSize(152,22)
    title:SetJustifyH("CENTER");title:SetJustifyV("MIDDLE");title:SetText(name)
    if title.GetFont and title.SetFont then
        local face=title:GetFont();if face then title:SetFont(face,13,"OUTLINE") end
    end
    if title.SetWordWrap then title:SetWordWrap(false) end
    button(bar,"+",22,9,-7,function() bar:Hide();frame:Show();fit() end,"Return to your workspace"):SetSize(22,22)
    button(bar,"x",22,193,-7,function() bar:Hide() end,"Close compact launcher"):SetSize(22,22)
    local function fitBar()
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>32 and h>32 then
            bar:SetScale(math.min(1,math.max(.15,(w-32)/224),math.max(.15,(h-32)/36)))
        end
    end
    bar:Hide()
    local function minimize()
        if canCompact and not canCompact() then notify("Save or discard your draft and close dialogs before minimizing.");return end
        fitBar()
        bar:ClearAllPoints();bar:SetPoint("CENTER",frame,"CENTER",0,0)
        -- Detach before hiding the source frame; a compact bar must not inherit it.
        local bx,by=bar:GetCenter(); local ux,uy=UIParent:GetCenter()
        if type(bx)=="number" and type(by)=="number" and type(ux)=="number" and type(uy)=="number" then
            bar:ClearAllPoints();bar:SetPoint("CENTER",UIParent,"CENTER",bx-ux,by-uy)
        else bar:ClearAllPoints();bar:SetPoint("CENTER",UIParent,"CENTER") end
        frame:Hide();bar:Show()
    end
    local controls={button(frame,"-",25,x,y,function() set(requested()-.1) end,"Smaller"),button(frame,"+",25,x+28,y,function() set(requested()+.1) end,"Larger"),button(frame,"_",25,x+56,y,minimize,"Minimize")}
    A.workspacePlace=function(px,py) for i,b in ipairs(controls) do b:ClearAllPoints();b:SetPoint("TOPLEFT",px+(i-1)*28,py);b:SetSize(25,py<-30 and 18 or 23) end end
    local grip=button(frame,"/",18,0,0,function() end,"Drag to resize")
    grip:ClearAllPoints();grip:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",-16,16);grip:SetSize(18,18)
    local drag
    local function stop() drag=nil;grip:SetScript("OnUpdate",nil) end
    grip:SetScript("OnMouseDown",function(_,mouse)
        if mouse~="LeftButton" or type(GetCursorPosition)~="function" then return end
        local cx,cy=GetCursorPosition();local ps=UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
        if type(cx)~="number" or type(cy)~="number" or type(ps)~="number" or ps<=0 then return end
        drag={x=cx,y=cy,scale=frame.GetScale and frame:GetScale() or requested(),parentScale=ps,w=frame:GetWidth(),h=frame:GetHeight()}
        grip:SetScript("OnUpdate",function()
            if not drag then return end
            if type(IsMouseButtonDown)=="function" and not IsMouseButtonDown("LeftButton") then stop();return end
            local x,y=GetCursorPosition();if type(x)~="number" or type(y)~="number" then stop();return end
            local dx=(x-drag.x)/(drag.w*drag.parentScale);local dy=(drag.y-y)/(drag.h*drag.parentScale)
            set(drag.scale+(math.abs(dx)>math.abs(dy) and dx or dy))
        end)
    end)
    grip:SetScript("OnMouseUp",stop);grip:SetScript("OnHide",stop);frame:HookScript("OnHide",stop)
    frame.bcResizeGrip=grip
    frame:HookScript("OnShow",function() bar:Hide();fit() end)
    local watcher=CreateFrame("Frame")
    pcall(watcher.RegisterEvent,watcher,"DISPLAY_SIZE_CHANGED");pcall(watcher.RegisterEvent,watcher,"UI_SCALE_CHANGED")
    watcher:SetScript("OnEvent",function() if frame:IsShown() then fit() end;if bar:IsShown() then fitBar() end end)
    A.workspaceFit=fit
    A.workspaceCommand=function(action)
        if action=="reset" then set(1)
        elseif action=="small" then set(requested()-.1)
        elseif action=="large" then set(requested()+.1)
        elseif action=="minimize" then if frame:IsShown() then minimize() end
        elseif action=="expand" then if bar:IsShown() then bar:Hide();frame:Show();fit() else notify("Open the addon normally first.") end
        else notify("Window: small, large, reset, minimize, expand.") end
    end
end
