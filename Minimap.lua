local _,ST=...
-- A self-contained launcher. No external libraries, protected menu hooks,
-- minimap replacement or dependency on the standard icon's texture path.
local DEFAULT_ANGLE=315
local button
local public=ST.call
ST.minimapTexture="Interface\\AddOns\\StorytellersToolkit\\Media\\QuillIcon.tga"
local function number(v)
    return ST.safe(v) and type(v)=="number" and v==v and math.abs(v)<math.huge
end
local function angle()
    local a=ST.db.settings.minimapAngle
    return number(a) and a%360 or DEFAULT_ANGLE
end
local function place()
    if not button or not Minimap or not ST.db then return end
    local w,h=public(Minimap.GetWidth,Minimap),public(Minimap.GetHeight,Minimap)
    w=number(w) and w>0 and w or 140
    h=number(h) and h>0 and h or 140
    local rad=math.rad(angle())
    local x,y=math.cos(rad),math.sin(rad)
    -- Round and common square minimaps. Reach the edge without placing the
    -- button in the map center or in the title/clock area.
    local shape=public(GetMinimapShape)
    if shape=="SQUARE" then
        local factor=math.max(math.abs(x),math.abs(y))
        x,y=x/factor,y/factor
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER",Minimap,"CENTER",x*(w/2+2),y*(h/2+2))
    local level=public(Minimap.GetFrameLevel,Minimap)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(math.max(8,number(level) and level+10 or 10))
end
local function atan2(y,x)
    if math.atan2 then return math.atan2(y,x) end
    if x==0 then return y>=0 and math.pi/2 or -math.pi/2 end
    local a=math.atan(y/x)
    if x<0 then a=a+(y>=0 and math.pi or -math.pi) end
    return a
end
local function dragToCursor()
    if not button or not ST.db or not Minimap then return end
    local mx,my=public(Minimap.GetCenter,Minimap)
    local cx,cy=public(GetCursorPosition)
    local scale=public(Minimap.GetEffectiveScale,Minimap)
    if not number(mx) or not number(my) or not number(cx) or not number(cy) or not number(scale) or scale<=0 then return end
    local x,y=cx/scale-mx,cy/scale-my
    if x==0 and y==0 then return end
    ST.db.settings.minimapAngle=math.deg(atan2(y,x))%360
    place()
end
local function hideTooltip()
    if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
end
local function stopDrag(self)
    self:SetScript("OnUpdate",nil)
    self.dragging=nil
end
local function create()
    if button then return button end
    if not CreateFrame or not Minimap or not ST.db then return nil end
    button=CreateFrame("Button","StorytellersToolkitMinimapButton",Minimap)
    button:SetSize(34,34)
    button:SetClampedToScreen(true)
    button:EnableMouse(true)
    if button.SetMouseClickEnabled then button:SetMouseClickEnabled(true) end
    if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(true) end
    button:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetNormalTexture(ST.minimapTexture)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    button:SetScript("OnClick",function(self,which)
        if self.dragging then return end
        local t=public(GetTime)
        if self.ignoreClickUntil and number(t) and t<self.ignoreClickUntil then return end
        if (which=='MiddleButton' or (which=='LeftButton' and type(IsAltKeyDown)=='function' and IsAltKeyDown())) and ST.openRPComposer and SlashCmdList and SlashCmdList.STORYTELLERSTOOLKIT then
            SlashCmdList.STORYTELLERSTOOLKIT('compose');return
        end
        if which=='RightButton' and BrokenCompassConnected and type(IsShiftKeyDown)=='function' and IsShiftKeyDown() then BrokenCompassConnected.open('Home');return end
        if which=='LeftButton' and ST.Tutorial and type(IsShiftKeyDown)=='function' and IsShiftKeyDown() then ST.Tutorial.open(false);return end
        if which=="RightButton" then
            -- Reuse the GM slash path and its existing draft/navigation guards.
            if SlashCmdList and SlashCmdList.STORYTELLERSTOOLKIT then SlashCmdList.STORYTELLERSTOOLKIT("gm") end
        elseif which=="LeftButton" and ST.toggle then ST.toggle() end
    end)
    button:SetScript("OnDragStart",function(self)
        self.dragging=true
        hideTooltip()
        self:SetScript("OnUpdate",dragToCursor)
    end)
    button:SetScript("OnDragStop",function(self)
        if self.dragging then dragToCursor() end
        stopDrag(self)
        local t=public(GetTime)
        self.ignoreClickUntil=number(t) and t+0.15 or nil
    end)
    button:SetScript("OnHide",function(self) stopDrag(self) hideTooltip() end)
    button:SetScript("OnEnter",function(self)
        if self.dragging or not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("The Wayward Quill")
        GameTooltip:AddLine("Left-click: Open / close Quill",1,1,1)
        GameTooltip:AddLine("Right-click: GM tools",1,1,1)
        GameTooltip:AddLine("Middle-click / Alt-left-click: Roleplay composer",.85,.85,.75)
        GameTooltip:AddLine("Shift-left-click: Guided help / tutorials",.85,.85,.75)
        GameTooltip:AddLine("Shift-right-click: Connected Compass",.85,.85,.75)
        GameTooltip:AddLine("Drag: Move around the minimap",.85,.73,.52)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave",hideTooltip)
    if Minimap.HookScript then Minimap:HookScript("OnSizeChanged",function() place() end) end
    return button
end
function ST.RefreshMinimap()
    local b=create()
    if not b then return false end
    place()
    if ST.db.settings.minimapHidden then b:Hide() else b:Show() end
    return true
end
function ST.minimapCommand(action)
    if not ST.db then return end
    action=ST.trim(action):lower()
    if action=="" or action=="show" then
        ST.db.settings.minimapHidden=false
    elseif action=="hide" then
        ST.db.settings.minimapHidden=true
    elseif action=="reset" then
        ST.db.settings.minimapHidden=false
        ST.db.settings.minimapAngle=DEFAULT_ANGLE
    else
        ST.print("Use /quill minimap show, hide or reset.")
        return
    end
    if ST.RefreshMinimap() then
        ST.print(ST.db.settings.minimapHidden and "Minimap icon hidden. Type /quill minimap show to restore it." or "Minimap icon shown. Drag it to move; /quill minimap reset restores its position.")
    else ST.print("Minimap is not yet available. The icon will appear when it loads.") end
end
if CreateFrame then
    local watcher=CreateFrame("Frame")
    for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD"}) do watcher:RegisterEvent(event) end
    watcher:SetScript("OnEvent",function(_,event,addon)
        if event~="ADDON_LOADED" or addon=="StorytellersToolkit" or not button then
            if ST.db then ST.RefreshMinimap() end
        end
    end)
end
-- Covers late-loaded addons as well as normal player login.
if ST.db then ST.RefreshMinimap() end
