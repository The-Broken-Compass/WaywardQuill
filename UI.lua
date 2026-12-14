local _,ST=...
local gold={.86,.72,.46}
local muted={.80,.86,.88}
local f=CreateFrame("Frame","StorytellersToolkitFrame",UIParent,"BackdropTemplate")
f:SetSize(924,704) f:SetPoint("CENTER") f:SetFrameStrata("DIALOG")
f:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16,insets={left=3,right=3,top=3,bottom=3}})
f:SetBackdropColor(.043,.064,.073,.99) f:SetBackdropBorderColor(.60,.48,.28,1)
ST.bookWindow(f,"BookSpread")
f:EnableMouse(true) f:SetMovable(true)
-- Drag only from the title strip, never from the navigation controls.
f:SetClampedToScreen(true) f:Hide()
table.insert(UISpecialFrames,"StorytellersToolkitFrame")
local function label(parent,text,x,y,size,color)
    local s=parent:CreateFontString(nil,"OVERLAY",size or "GameFontNormal")
    s:SetPoint("TOPLEFT",x,y) s:SetTextColor(unpack(color or gold)) s:SetText(text) s:SetJustifyH("LEFT")
    return s
end
local function button(parent,text,x,y,w,fn)
    local b=(ST.newButton and ST.newButton(parent) or CreateFrame("Button",nil,parent,"UIPanelButtonTemplate"))
    b:SetSize(w,24) b:SetPoint("TOPLEFT",x,y) b:SetText(text)
    b:EnableMouse(true)
    if b.SetMouseClickEnabled then b:SetMouseClickEnabled(true) end
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
    b:SetFrameLevel(parent:GetFrameLevel()+1)
    b:SetScript("OnClick",fn)
    return b
end
local function box(parent,x,y,w,h,max,multi)
    local e=CreateFrame("EditBox",nil,parent,multi and nil or "InputBoxTemplate")
    e:SetSize(w,h) e:SetPoint("TOPLEFT",x,y) e:SetAutoFocus(false) e:SetFontObject("ChatFontNormal")
    e:SetMaxLetters(max) e:SetMultiLine(multi or false)
    e:SetBlinkSpeed(0.5) e:EnableMouse(true)
    if e.SetMouseClickEnabled then e:SetMouseClickEnabled(true) end
    if e.SetMouseMotionEnabled then e:SetMouseMotionEnabled(true) end
    if e.SetHighlightColor then e:SetHighlightColor(.24,.48,.76,.72) end
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    if not multi then e:SetScript("OnEnterPressed",function(self) self:ClearFocus() end) end
    if ST.attachEditorAccess then ST.attachEditorAccess(e,parent,multi) end
    return e
end
local function panel(parent,x,y,w,h)
    local p=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    p:SetPoint("TOPLEFT",x,y) p:SetSize(w,h)
    p:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    p:SetBackdropColor(.075,.105,.12,1) p:SetBackdropBorderColor(.22,.31,.34,1)
    return p
end
-- Native EditBox handles keyboard editing and the actual selection/clipboard.
-- A separate viewport-sized pointer surface owns mouse gestures. It
-- never scrolls with the EditBox, and never covers the scrollbar.
-- The underlying native EditBox still handles keyboard and clipboard.
local function scrollBox(parent,x,y,w,h,max,readOnly,clickNavigation)
    clickNavigation=clickNavigation or not readOnly
    local p=panel(parent,x,y,w,h)
    local s=CreateFrame("ScrollFrame",nil,p,"UIPanelScrollFrameTemplate")
    s:SetPoint("TOPLEFT",8,-7) s:SetPoint("BOTTOMRIGHT",-27,7)
    local e=CreateFrame("EditBox",nil,s)
    local padX,padY=5,4
    e:SetSize(w-35,h-14) e:SetFontObject("ChatFontNormal") e:SetTextColor(.93,.91,.85)
    e:SetMultiLine(true) e:SetAutoFocus(false) e:SetMaxLetters(max)
    e:SetJustifyH("LEFT") e:SetJustifyV("TOP")
    e:SetTextInsets(padX,padX,padY,padY)
    e:SetBlinkSpeed(0.5)
    if e.SetHighlightColor then e:SetHighlightColor(.24,.48,.76,.72) end
    e:SetAltArrowKeyMode(false)
    e:EnableMouse(not readOnly)
    e:SetPoint("TOPLEFT",s,"TOPLEFT",0,0)
    s:SetScrollChild(e)
    e:SetFrameLevel(s:GetFrameLevel()+1)
    s:EnableMouseWheel(true)
    if clickNavigation then s:EnableMouse(true) p:EnableMouse(true) end
    -- Position in the edit box's content coordinates, so the caret scrolls
    -- with the text and is clipped by the same viewport as the text.
    local caret=e:CreateTexture(nil,"OVERLAY",nil,7)
    caret:SetColorTexture(1,.82,.49,1)
    caret:SetSize(2,14)
    caret:Hide()
    local cx,cy,ch=padX,-padY,14
    local insetX,insetY=padX,-padY
    local blinking,phase,elapsed=false,true,0
    local layout,layoutText,layoutWidth,measureFont
    local press,lastClick
    local selectionAnchor,selectionEnd,applyingRange
    local surface
    if clickNavigation then
        -- Do not parent this to the scroll child: the hit target must stay
        -- fixed in the visible viewport even when the text scrolls.
        surface=CreateFrame("Frame",nil,p)
        surface:SetAllPoints(s)
        surface:SetFrameLevel(e:GetFrameLevel()+1)
        surface:EnableMouse(true)
        if surface.SetMouseClickEnabled then surface:SetMouseClickEnabled(true) end
        if surface.SetMouseMotionEnabled then surface:SetMouseMotionEnabled(true) end
        surface:EnableMouseWheel(true)
        e.selectionSurface=surface
    end
    local function cancelDrag()
        press=nil
        if surface then surface:SetScript("OnUpdate",nil) end
    end
    local measuring=clickNavigation and p:CreateFontString(nil,"ARTWORK") or nil
    local heightMeasure=p:CreateFontString(nil,"ARTWORK")
    heightMeasure:SetFontObject("ChatFontNormal"); heightMeasure:SetWidth(w-35-2*padX); heightMeasure:SetWordWrap(true); heightMeasure:Hide()
    function e:ResetEditorScroll() s:SetVerticalScroll(0) end
    if measuring then measuring:SetFontObject("ChatFontNormal") measuring:SetWordWrap(false) measuring:Hide() end
    local function measure(text)
        if not measuring or text=="" then return 0 end
        measuring:SetText(ST.plain(text))
        local measured=measuring.GetUnboundedStringWidth and measuring:GetUnboundedStringWidth() or measuring:GetStringWidth()
        if type(measured)=="number" and measured>0 then return measured end
        local glyphs=#(text:gsub("[\128-\191]",""))
        return glyphs*(select(2,e:GetFont()) or 13)*.5
    end
    local function getLayout(throughRow)
        local text=e:GetText()
        local width=math.max(1,e:GetWidth()-padX*2)
        local path,size,flags=e:GetFont()
        local fontKey=tostring(path)..":"..tostring(size)..":"..tostring(flags)
        if fontKey~=measureFont then
            if path and size then measuring:SetFont(path,size,flags or "") end
            measureFont=fontKey layout=nil
        end
        if not layout or layoutText~=text or layoutWidth~=width then
            layout=ST.editorLayoutBuilder(text,width,measure)
            layoutText=text layoutWidth=width
        end
        return layout(throughRow)
    end
    local function pointer(outside)
        if not GetCursorPosition then return end
        local mouseX,mouseY=ST.call(GetCursorPosition)
        if type(mouseX)~="number" or type(mouseY)~="number" then return end
        local scale=s:GetEffectiveScale()
        local left,top=s:GetLeft(),s:GetTop()
        if not left or not top or not scale or scale<=0 then return end
        local px,py=mouseX/scale-left,top-mouseY/scale
        if not outside and (px<0 or py<0 or px>s:GetWidth() or py>s:GetHeight()) then return end
        return px,py,mouseX,mouseY
    end
    local cursorEvents=0
    local function updateCaret()
        local scroll=s:GetVerticalScroll() or 0
        local viewHeight=s:GetHeight()
        local top=-cy
        local bottom=top+ch
        caret:SetPoint("TOPLEFT",e,"TOPLEFT",cx,cy)
        caret:SetHeight(ch)
        if blinking and phase and not readOnly and e:HasFocus() and e:IsVisible()
            and bottom>scroll and top<scroll+viewHeight then
            caret:Show()
        else
            caret:Hide()
        end
    end
    local function updateHitRect()
        local scroll=s:GetVerticalScroll() or 0
        e:SetHitRectInsets(0,0,math.max(0,scroll),math.max(0,e:GetHeight()-scroll-s:GetHeight()))
        updateCaret()
    end
    local function revealCursor()
        local top=-cy
        local bottom=top+ch+padY
        local pos=s:GetVerticalScroll() or 0
        local viewHeight=s:GetHeight()
        if bottom>e:GetHeight() then e:SetHeight(bottom+padY) end
        local nextPos=pos
        if top<pos then nextPos=math.max(0,top-padY)
        elseif bottom>pos+viewHeight then nextPos=bottom-viewHeight end
        nextPos=math.max(0,math.min(s:GetVerticalScrollRange(),nextPos))
        if nextPos~=pos then s:SetVerticalScroll(nextPos) end
        updateHitRect()
    end
    local function stopBlink()
        cancelDrag()
        lastClick=nil selectionAnchor=nil selectionEnd=nil
        blinking=false elapsed=0 phase=false
        e:SetScript("OnUpdate",nil)
        caret:Hide()
    end
    local function startBlink()
        blinking=true elapsed=0 phase=true
        updateCaret()
        e:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed>=0.5 then
                local steps=math.floor(elapsed/0.5)
                elapsed=elapsed-steps*0.5
                if steps%2==1 then phase=not phase end
                updateCaret()
            end
        end)
    end
    function e:SetEditorReadOnly(value)
        readOnly=value and true or false
        if surface then
            surface:EnableMouse(not readOnly)
            if surface.SetMouseClickEnabled then surface:SetMouseClickEnabled(not readOnly) end
            if surface.SetMouseMotionEnabled then surface:SetMouseMotionEnabled(not readOnly) end
            if readOnly then surface:Hide() else surface:Show() end
        end
        if readOnly then
            self:ClearFocus()
            stopBlink()
            self:HighlightText(0,0)
            self:Disable()
            self:EnableMouse(false)
            if self.SetMouseClickEnabled then self:SetMouseClickEnabled(false) end
        else
            self:Enable()
            self:EnableMouse(true)
            if self.SetMouseClickEnabled then self:SetMouseClickEnabled(true) end
            if self.SetMouseMotionEnabled then self:SetMouseMotionEnabled(true) end
        end
    end
    e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    e:SetScript("OnEditFocusGained",function(self)
        if readOnly or not self:IsEnabled() then self:ClearFocus() return end
        startBlink()
        -- Focus alone must not jump the viewport back to the previous cursor.
    end)
    e:SetScript("OnEditFocusLost",stopBlink)
    e:SetScript("OnHide",function(self)
        self:ClearFocus() stopBlink()
        if surface then surface:Hide() end
    end)
    e:SetScript("OnShow",function()
        if surface and not readOnly then surface:Show() end
        updateHitRect()
    end)
    local function refreshEditorMetrics(self)
        cancelDrag()
        selectionAnchor=nil selectionEnd=nil lastClick=nil
        layout=nil
        local fontHeight=select(2,self:GetFont()) or 13
        local lines=self:GetNumLetters()
        local _,newlines=self:GetText():gsub("\n","")
        local cols=math.max(1,math.floor((w-35-2*padX)/(fontHeight*.48)))
        local estimated=(math.ceil(lines/cols)+newlines+3)*fontHeight+2*padY
        if heightMeasure.GetStringHeight and #self:GetText()<=16000 then
            local ok,measured=pcall(function()
                local path,size,flags=self:GetFont()
                if path and size then heightMeasure:SetFont(path,size,flags or "") end
                heightMeasure:SetText(ST.plain(self:GetText()))
                return heightMeasure:GetStringHeight()
            end)
            if ok and ST.safe(measured) and type(measured)=="number" and measured>0 then estimated=math.max(estimated,measured+fontHeight*2+2*padY) end
        end
        self:SetHeight(math.max(h-14,estimated))
        updateHitRect()
    end
    -- Composer-only viewport resizing; preserve the native selection and caret engine.
    function e:SetEditorViewportSize(width,height)
        if width==w and height==h then return end
        w,h=width,height
        p:SetSize(w,h)
        self:SetSize(w-35,math.max(h-14,self:GetHeight()))
        heightMeasure:SetWidth(w-35-2*padX)
        refreshEditorMetrics(self)
        s:SetVerticalScroll(math.max(0,math.min(s:GetVerticalScroll() or 0,s:GetVerticalScrollRange())))
    end
    e:SetScript("OnTextChanged",refreshEditorMetrics)
    e:SetScript("OnCursorChanged",function(self,xPos,yPos,_,cursorHeight)
        if not ST.safe(xPos) or not ST.safe(yPos) or not ST.safe(cursorHeight)
            or type(xPos)~="number" or type(yPos)~="number" or type(cursorHeight)~="number" then return end
        cursorEvents=cursorEvents+1
        if not applyingRange and not press and self:GetCursorPosition()~=selectionEnd then
            selectionAnchor=nil selectionEnd=nil
        end
        -- Some client layouts include text insets in the event coordinates.
        -- Calibrate on the start of the first line to avoid applying them twice.
        if self:GetCursorPosition()==0 then
            insetX=math.abs(xPos)<1 and padX or 0
            insetY=math.abs(yPos)<1 and -padY or 0
        end
        cx=math.max(padX,xPos+insetX)
        cy=math.min(-padY,yPos+insetY)
        ch=math.max(10,cursorHeight)
        if not readOnly and self:HasFocus() then
            phase=true elapsed=0
            if press then updateCaret() else revealCursor() end
        else
            updateCaret()
        end
    end)
    if clickNavigation then
        local function editable()
            return not readOnly and e:IsEnabled() and e:IsVisible()
        end
        local function lineHeight()
            return math.max(1,ch+(e.GetSpacing and (e:GetSpacing() or 0) or 0))
        end
        local function positionAt(px,py)
            local height=lineHeight()
            local y=py+(s:GetVerticalScroll() or 0)-padY
            local rows=getLayout(math.floor(math.max(0,y)/height)+1)
            return ST.editorCursorAt(rows,px-padX,y,height,measure)
        end
        local function setRange(pos,visualX,visualY,anchor,dragging)
            local before=cursorEvents
            applyingRange=true
            -- Set the cursor before applying a real native selection so
            -- Ctrl+C/Ctrl+X/Ctrl+V work without a custom clipboard.
            e:SetCursorPosition(pos)
            if anchor~=nil and anchor~=pos then
                e:HighlightText(math.min(anchor,pos),math.max(anchor,pos))
                selectionAnchor=anchor selectionEnd=pos
            else
                e:HighlightText(0,0)
                selectionAnchor=nil selectionEnd=nil
            end
            applyingRange=false
            if cursorEvents==before or dragging then
                cx=padX+visualX cy=-padY-visualY
            end
            phase=true elapsed=0
            if dragging then updateHitRect() else revealCursor() end
        end
        local function updateDrag(dt,final)
            local active=press
            if not active or not editable() or not e:HasFocus() then cancelDrag() return end
            local px,py,mx,my=pointer(true)
            if not px then return end
            local scale=s:GetEffectiveScale() or 1
            if not active.dragging then
                if math.abs(mx-active.x)>3*scale or math.abs(my-active.y)>3*scale then
                    active.dragging=true lastClick=nil
                else return end
            end
            local height=s:GetHeight()
            if not final then
                local delta=py<0 and py or py>height and py-height or 0
                if delta~=0 then
                    local direction=delta<0 and -1 or 1
                    local speed=math.min(600,80+math.abs(delta)*5)
                    local current=s:GetVerticalScroll() or 0
                    local target=math.max(0,math.min(s:GetVerticalScrollRange(),current+direction*speed*math.min(dt,0.1)))
                    if target~=current then s:SetVerticalScroll(target) end
                end
            end
            local pos,visualX,visualY=positionAt(math.max(0,math.min(s:GetWidth(),px)),math.max(0,math.min(math.max(0,height-0.01),py)))
            if final or active.last~=pos or active.lastEvents~=cursorEvents then
                setRange(pos,visualX,visualY,active.anchor,true)
                active.last=pos active.lastEvents=cursorEvents
                ST.editorMouseStatus="drag "..math.abs(pos-active.anchor).." bytes"
            end
        end
        local function mouseUp(_,mouseButton)
            if mouseButton~="LeftButton" or not press then return end
            local active=press
            updateDrag(0,true)
            cancelDrag()
            if active.dragging then
                ST.editorMouseStatus="released "..math.abs((active.last or active.anchor)-active.anchor).." bytes"
            else
                local _,_,mx,my=pointer()
                local now=ST.call(GetTime)
                if mx and type(now)=="number" and not active.special then lastClick={at=now,x=mx,y=my} end
                ST.editorMouseStatus=active.special or "click released"
            end
        end
        local function dragTick(_,dt)
            if not press or not editable() or not e:HasFocus() then cancelDrag() return end
            -- The mouse-up may go to another frame after leaving the box.
            -- Support both button identifier conventions on older clients.
            local held=ST.call(IsMouseButtonDown,"LeftButton")
            if held~=true then
                local numeric=ST.call(IsMouseButtonDown,1)
                if numeric==true or held==nil then held=numeric end
            end
            if held==nil then held=ST.call(IsMouseButtonDown) end
            if held==false then mouseUp(surface,"LeftButton") else updateDrag(dt,false) end
        end
        surface:SetScript("OnMouseDown",function(_,mouseButton)
            if mouseButton~="LeftButton" or not editable() then return end
            local px,py,mx,my=pointer()
            if not px then ST.editorMouseStatus="press outside viewport" return end
            local pos,visualX,visualY=positionAt(px,py)
            local previous=e:GetCursorPosition()
            local alreadyFocused=e:HasFocus()
            local now=ST.call(GetTime)
            local scale=s:GetEffectiveScale() or 1
            local repeated=alreadyFocused and type(now)=="number" and lastClick and now-lastClick.at<0.35
                and math.abs(mx-lastClick.x)<4*scale and math.abs(my-lastClick.y)<4*scale
            local shifted=alreadyFocused and ST.call(IsShiftKeyDown)==true
            local anchor=shifted and ((selectionEnd==previous and selectionAnchor) or previous) or pos
            lastClick=nil
            if not alreadyFocused then e:SetFocus() end
            if not e:HasFocus() then ST.editorMouseStatus="focus failed" return end
            press={anchor=anchor,x=mx,y=my,dragging=false}
            if shifted then
                setRange(pos,visualX,visualY,anchor,false)
                press.special="shift selection"
            elseif repeated then
                local first,last=ST.editorWordRange(e:GetText(),pos)
                press.anchor=first
                setRange(last,visualX,visualY,first,false)
                press.special="word selection"
            else
                setRange(pos,visualX,visualY,nil,false)
            end
            ST.editorMouseStatus="press captured"
            -- Tracking belongs to the pointer surface, not the caret's
            -- blinking handler or native EditBox mouse callbacks.
            surface:SetScript("OnUpdate",dragTick)
        end)
        surface:SetScript("OnMouseUp",mouseUp)
        surface:SetScript("OnHide",function() cancelDrag() lastClick=nil end)
        surface:SetScript("OnMouseWheel",function(_,delta)
            if not editable() then return end
            local current=s:GetVerticalScroll() or 0
            local target=math.max(0,math.min(s:GetVerticalScrollRange(),current-delta*lineHeight()*3))
            if target~=current then s:SetVerticalScroll(target) end
        end)
        function e:JumpEditorPosition(atEnd)
            if readOnly or not self:IsEnabled() then return end
            cancelDrag()
            lastClick=nil selectionAnchor=nil selectionEnd=nil
            self:SetFocus()
            self:HighlightText(0,0)
            local pos=atEnd and #self:GetText() or 0
            local before=cursorEvents
            self:SetCursorPosition(pos)
            if cursorEvents==before then
                if atEnd then
                    local rows=getLayout()
                    local spacing=self.GetSpacing and self:GetSpacing() or 0
                    local _,xPos,yPos=ST.editorCursorAt(rows,0,#rows*(ch+spacing),ch+spacing,measure)
                    cx=padX+xPos cy=-padY-yPos
                else cx=padX cy=-padY end
            end
            phase=true elapsed=0 revealCursor()
        end
    end
    -- Keep the native scroll template's handlers, including its scrollbar.
    s:HookScript("OnVerticalScroll",updateHitRect)
    s:HookScript("OnScrollRangeChanged",updateHitRect)
    s:HookScript("OnSizeChanged",updateHitRect)
    e:SetEditorReadOnly(readOnly)
    updateHitRect()
    if ST.attachEditorAccess then ST.attachEditorAccess(e,parent,true,refreshEditorMetrics) end
    return e,s
end
local function cycle(parent,options,x,y,w,fn)
    local b=button(parent,options[1].."  >",x,y,w,function(self)
        local index=1
        for i,v in ipairs(options) do if v==self.value then index=i break end end
        self:SetValue(options[index%#options+1])
        if fn then fn(self.value) end
    end)
    function b:SetValue(v) self.value=v self:SetText(v.."  >") end
    b:SetValue(options[1])
    return b
end

-- Workspace shell. Forms use explicit Save and never silently lose a draft.
local title=label(f,"THE WAYWARD QUILL",26,-22,"GameFontNormalLarge")
local titleDrag=CreateFrame("Frame",nil,f)
titleDrag:SetPoint("TOPLEFT",22,-12); titleDrag:SetSize(325,48)
titleDrag:SetFrameLevel(f:GetFrameLevel()+2); titleDrag:EnableMouse(true)
titleDrag:RegisterForDrag("LeftButton")
titleDrag:SetScript("OnDragStart",function() f:StartMoving() end)
titleDrag:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
label(f,ST.edition:upper().."  /  v"..ST.version,26,-46,"GameFontHighlightSmall",muted)
local context=label(f,"No campaign selected",350,-39,"GameFontHighlightSmall",muted)
context:SetWidth(270);context:SetWordWrap(false)
local close=CreateFrame("Button",nil,f,"UIPanelCloseButton");close:SetSize(28,28);close:SetPoint("TOPLEFT",710,-14);close:SetScript("OnClick",function() f:Hide() end)
local guideButton=button(f,"Tutorials",625,-37,117,function() if ST.Tutorial then ST.Tutorial.open(false) end end); guideButton:SetHeight(19)
local message=label(f,"Ready.",22,-678,"GameFontHighlightSmall",muted)
message:SetWidth(540)
local draftLabel=label(f,"",649,-680,"GameFontHighlightSmall",gold)
local function inform(s) message:SetText(ST.plain(s or "Ready.")) end
local views={"Campaigns","Quests","Scenes","Cast","Encounters","Dice","Recap","Library","Run","Scene setup","Cues","Progress","Rulesets","Check setup","Handouts","Timeline","Tools","Player","Ready check","Character cards"}
local groups={
    {name="Prepare",pages={"Campaigns","Scenes","Cast","Encounters","Scene setup","Cues"}},
    {name="Storyteller",pages={"Run","Dice","Ready check","Character cards"}},
    {name="Library",pages={"Library","Quests","Rulesets","Check setup","Handouts","Tools"}},
    {name="Chronicles",pages={"Recap","Progress","Timeline"}}
}
local groupFor,groupTabs={},{}
local advanced,blocker
local modals={}
local function openModal()
    for i=#modals,1,-1 do local m=modals[i]; if m:IsShown() and m:IsVisible() then return m end end
end
local function syncBlocker()
    if not blocker then return end
    local active=openModal()~=nil
    blocker:EnableMouse(active)
    if blocker.SetMouseClickEnabled then blocker:SetMouseClickEnabled(active) end
    if active then blocker:Show() else blocker:Hide() end
end
local libraryUI={mode="Modules"}
local pages,tabs={},{}
local view="Player"
local gmLast,playerLast
local compact
local horizonButton
local playerNav=CreateFrame("Frame",nil,f); playerNav:SetPoint("TOPLEFT",757,-134); playerNav:SetSize(126,158)
playerNav:SetFrameLevel(f:GetFrameLevel()+10); playerNav:EnableMouse(false)
if playerNav.SetMouseClickEnabled then playerNav:SetMouseClickEnabled(false) end
local cid,selected
local offsets={}
local dirty,painting=false,false
local discard
local formNew=false
local function camp() return cid and ST.campaign(cid) end
local function stateDirty(v)
    if painting then return end
    dirty=v and true or false
    draftLabel:SetText(dirty and "UNSAVED DRAFT" or "")
    if discard then if dirty then discard:Enable() else discard:Disable() end end
end
local function allow()
    syncBlocker()
    if openModal() then inform("Close the open dialog before switching workspaces."); return false end
    if dirty then inform("Save or discard the unsaved draft before changing pages or records.") return false end
    return true
end
local function limitLabel(p,text,x,y)
    return label(p,text,x,y,"GameFontHighlightSmall",muted)
end
local function setBox(e,v) e:SetText(v==nil and "" or tostring(v)); e:SetCursorPosition(0); e:ClearFocus(); if e.ResetEditorScroll then e:ResetEditorScroll() end end
local function watch(e)
    -- Native clients can report OnTextChanged for programmatic text updates
    -- after Show/SetText, even when no player input occurred. Do not turn
    -- these into a draft lock, and never track invisible editors.
    e:HookScript("OnTextChanged",function(self,userInput)
        if userInput==true and self:IsVisible() then stateDirty(true) end
    end)
    return e
end
local function field(p,caption,x,y,w,max)
    limitLabel(p,caption,x,y)
    return watch(box(p,x+5,y-17,w-5,25,max or 100,false))
end
local function area(p,caption,x,y,w,h,max,tracked)
    limitLabel(p,caption,x,y)
    local e,s=scrollBox(p,x,y-18,w,h,max or 12000,false,true)
    if tracked~=false then watch(e) end
    return e,s
end
local function action(p,t,x,y,w,fn)
    return button(p,t,x,y,w,function() fn() end)
end
local function setEnabled(w,v) if v then w:Enable() else w:Disable() end end
local function choice(p,opts,x,y,w,tracked)
    return cycle(p,opts,x,y,w,function() if tracked then stateDirty(true) end end)
end
local function clearFocus(p)
    for _,e in ipairs(p.fields or {}) do e:ClearFocus() end
end
local function shell(name)
    local p=CreateFrame("Frame",nil,f)
    p:SetPoint("TOPLEFT",24,-119); p:SetSize(944,538); p:Hide()
    local left=panel(p,0,0,244,538)
    local right=panel(p,255,0,689,538)
    -- Dyed vellum shows through page shells; inputs/scroll boxes stay opaque.
    left:SetBackdropColor(.075,.105,.12,.62);right:SetBackdropColor(.075,.105,.12,.62)
    p.left,p.right,p.rows,p.fields=left,right,{},{}
    p.heading=label(left,"",13,-13,"GameFontNormal")
    p.count=label(left,"",13,-493,"GameFontHighlightSmall",muted)
    for i=1,12 do
        local row=button(left,"",10,-51-(i-1)*34,224,function(self)
            if self.entry and allow() then
                ST.sceneDraftChapter=nil
                if view=="Campaigns" then cid=self.entry.id
                elseif view=="Run" then
                    local c=camp()
                    if c.activeScene~=self.entry.id then
                        local r,e=ST.activate(c,self.entry.id); if not r then inform(e); return end
                        ST.timeline(c,"Scene",r.title)
                    end
                    selected=self.entry.id
                else selected=self.entry.id end
                formNew=false; ST.draw()
            end
        end)
        row:SetHeight(30); p.rows[i]=row
    end
    p.prev=action(left,"<",12,-509,44,function()
        if (offsets[view] or 0)>0 then offsets[view]=math.max(0,offsets[view]-12); ST.drawList() end
    end)
    p.next=action(left,">",186,-509,44,function()
        offsets[view]=(offsets[view] or 0)+12; ST.drawList()
    end)
    p.new=action(left,"+ New",135,-8,97,function()
        if not allow() then return end
        if view~="Campaigns" and view~="Quests" and view~="Player" and view~="Ready check" and view~="Character cards" and not camp() then inform("Create or select a campaign first.") return end
        formNew=true selected=nil; ST.sceneDraftChapter=nil
        ST.draw()
    end)
    if name=="Player" then
        p:ClearAllPoints(); p:SetPoint("TOPLEFT",35,-88); p:SetSize(689,538)
        left:Hide(); right:ClearAllPoints(); right:SetPoint("TOPLEFT",0,0)
    end
    pages[name]=p
    return p
end
for _,name in ipairs(views) do shell(name) end
for i,g in ipairs(groups) do
    local group=g
    groupTabs[g.name]=action(f,g.name,977,-134-(i-1)*32,126,function() ST.navigate(group.name=="Storyteller" and not camp() and "Dice" or group.name=="Library" and not camp() and "Quests" or group.pages[1]) end)
    ST.bookmark(groupTabs[g.name])
    groupTabs[g.name]:SetFrameLevel(f:GetFrameLevel()+12)
    for j,name in ipairs(g.pages) do
        local key=name; groupFor[key]=g.name
        tabs[key]=action(f,key=="Library" and "Packages" or key=="Quests" and "Quest Designer" or key,977,-292-(j-1)*32,126,function() ST.navigate(key) end)
        ST.bookmark(tabs[key])
        tabs[key]:SetFrameLevel(f:GetFrameLevel()+12)
    end
end
-- Two clearly separated roles. The compact Player page never displays GM records.
groupFor.Player="Player"
local playerToggle=action(f,"Player",757,-62,126,function() ST.lastNavClick="Player"; if view~="Player" then ST.navigate("Player") end end)
local gmToggle=action(f,"GM tools",757,-94,126,function() ST.lastNavClick="GM tools"; ST.openGM() end)
ST.bookmark(playerToggle);ST.bookmark(gmToggle);playerToggle:SetFrameLevel(f:GetFrameLevel()+12); gmToggle:SetFrameLevel(f:GetFrameLevel()+12); close:SetFrameLevel(f:GetFrameLevel()+12)
local function fitWindow()
    if ST.workspaceFit then ST.workspaceFit();return end
    if f.SetScale and UIParent and UIParent.GetWidth and UIParent.GetHeight then
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        if w and h and w>0 and h>0 then f:SetScale(math.max(.25,math.min(1,(w-20)/f:GetWidth(),(h-20)/f:GetHeight()))) end
    end
end
local function layoutRole()
    local isPlayer=view=="Player"
    if compact~=isPlayer then
        compact=isPlayer
        f:SetSize(isPlayer and 924 or 1144,isPlayer and 704 or 744)
        ST.bookGutter(f,isPlayer and 740 or 273.5,isPlayer and 65 or 111,84,10)
        ST.bookLeaf(f,isPlayer and 748 or 969,48,84,148)
        ST.bookColophon(f,isPlayer and 764 or 983,isPlayer and -320 or -532,112)
        local function place(w,x,y) w:ClearAllPoints(); w:SetPoint("TOPLEFT",x,y) end
        place(playerToggle,isPlayer and 757 or 977,-62)
        place(gmToggle,isPlayer and 757 or 977,-94)
        place(close,isPlayer and 876 or 1096,-20)
        place(message,30,isPlayer and -640 or -674)
        message:SetWidth(isPlayer and 535 or 621)
        place(draftLabel,30,isPlayer and -658 or -693)
        if ST.workspacePlace then ST.workspacePlace(isPlayer and 355 or 625,isPlayer and -19 or -38) end
        place(guideButton,isPlayer and 625 or 805,-37)
        place(discard,isPlayer and 587 or 805,isPlayer and -637 or -671)
        fitWindow()
    end
    if horizonButton then
        local b=QuietHorizonRPBridge
        if not isPlayer and ST.safe(b) and type(b)=="table" and b.version==1 and b.edition==ST.edition then horizonButton:Show() else horizonButton:Hide() end
    end
    if isPlayer then
        context:Hide(); playerNav:Show(); playerToggle:LockHighlight(); gmToggle:UnlockHighlight()
    else
        context:Show(); playerNav:Hide(); gmToggle:LockHighlight(); playerToggle:UnlockHighlight()
    end
end
local function form(p,defs)
    local out={}
    for _,d in ipairs(defs) do
        local k,caption,x,y,w,h,max=d[1],d[2],d[3],d[4],d[5],d[6],d[7]
        local e
        if h then e=area(p.right,caption,x,y,w,h,max) else e=field(p.right,caption,x,y,w,max) end
        out[k]=e; p.fields[#p.fields+1]=e
    end
    p.form=out
    return out
end
local function fill(p,r)
    for k,e in pairs(p.form or {}) do setBox(e,r and r[k] or "") end
end
local function raw(p)
    local out={}
    for k,e in pairs(p.form or {}) do out[k]=e:GetText() end
    return out
end
local function modal(w,h,head)
    local m=CreateFrame("Frame",nil,f,"BackdropTemplate")
    m:SetSize(w,h); m:SetPoint("CENTER"); m:SetFrameLevel(f:GetFrameLevel()+35)
    m:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=16,insets={left=3,right=3,top=3,bottom=3}})
    m:SetBackdropColor(.055,.085,.095,1); m:SetBackdropBorderColor(.80,.62,.32,1)
    m:EnableMouse(true); m:Hide()
    label(m,head,16,-14,"GameFontNormalLarge")
    local x=CreateFrame("Button",nil,m,"UIPanelCloseButton");x:SetPoint("TOPRIGHT",m,"TOPRIGHT",-4,-4);x:SetScript("OnClick",function() m:Hide() end)
    return m
end
local function showModal(m)
    for i=#modals,1,-1 do local other=modals[i]; if other~=m and other:IsShown() then other:Hide() end end
    m:Show()
end
local confirm=modal(570,180,"Confirm action")
modals[#modals+1]=confirm
local prompt=label(confirm,"",16,-45,"GameFontHighlight",muted); prompt:SetWidth(538)
local confirmFn
action(confirm,"Cancel",16,-137,160,function() confirm:Hide(); confirmFn=nil end)
action(confirm,"Confirm",394,-137,160,function()
    local fn=confirmFn; confirmFn=nil; confirm:Hide(); if fn then fn() end
end)
local function ask(text,fn)
    prompt:SetText(ST.plain(text)); confirmFn=fn; showModal(confirm)
end
discard=action(f,"Discard draft",805,-671,150,function()
    if dirty then ask("Discard unsaved changes to this record?",function() ST.sceneDraftChapter=nil; ST.draw(); inform("Unsaved changes discarded.") end) end
end)
discard:Disable()

-- One explicit public passage at a time, with a second click after channel selection.
local compose=modal(620,330,"Prepare public narration")
modals[#modals+1]=compose
local sourceLabel=label(compose,"",16,-42,"GameFontHighlightSmall",muted); sourceLabel:SetWidth(580)
local preview=scrollBox(compose,16,-68,588,152,300,false,true)
-- Preview is a copyable display; messages always use the immutable snapshot.
local composeState
local composeChannel,send
local composeProgress=label(compose,"",16,-228,"GameFontHighlightSmall",muted)
local function updateCompose()
    local s=composeState
    if not s then return end
    setBox(preview,s.parts[s.i] or "")
    composeProgress:SetText(s.i<=#s.parts and ("Passage "..s.i.." / "..#s.parts.."     |     "..(s.confirmed and "Channel confirmed" or "Channel not confirmed")) or "All passages sent. Close this panel.")
    send:SetText(not s.confirmed and "Confirm "..composeChannel.value or "Send passage")
    setEnabled(send,s.i<=#s.parts)
end
composeChannel=cycle(compose,ST.channels,16,-255,150,function()
    if composeState then composeState.confirmed=false; updateCompose() end
end)
send=action(compose,"Confirm SAY",176,-255,250,function()
    local s=composeState if not s or not s.parts[s.i] then return end
    local ch=composeChannel.value
    if not s.confirmed then
        local ok,err=ST.channelAllowed(ch)
        if not ok then inform(err); composeProgress:SetText(err); return end
        s.confirmed=true; updateCompose(); return
    end
    local ok,err=ST.sendPassage(s.parts[s.i],ch)
    if not ok then s.confirmed=false; updateCompose(); composeProgress:SetText(ST.plain(err)); inform(err); return end
    s.i=s.i+1; updateCompose(); inform("Narration sent to "..ch..".")
end)
action(compose,"Close",436,-255,168,function() compose:Hide() end)
label(compose,"Public text only. Nothing sends until you click Send passage.",16,-294,"GameFontHighlightSmall",muted)
-- Prevent editing the display being mistaken for editing the snapshot.
preview:SetEditorReadOnly(true)
compose:SetScript("OnHide",function() composeState=nil; preview:ClearFocus() end)
local function prepare(text,source)
    local parts=ST.passages(text)
    if #parts==0 then inform("There is no public text to prepare.") return end
    showModal(compose)
    composeState={parts=parts,i=1,confirmed=false}
    sourceLabel:SetText(ST.plain(source or "Public text")); composeChannel:SetValue("SAY"); updateCompose()
    inform("Review the passage and select the correct in-game channel.")
end

-- Private backup / public recap copies. Exact text remains in this local box.
local transfer=modal(730,492,"Copy / restore text")
modals[#modals+1]=transfer
local transferInfo=label(transfer,"",16,-44,"GameFontHighlight",muted); transferInfo:SetWidth(692)
local transferBox=scrollBox(transfer,16,-88,698,339,ST.backupLimit,false,false)
-- Player sheet preview is local and cannot accidentally run a GM package import.
local sheetPreview=modal(730,510,"Preview character sheet transfer")
modals[#modals+1]=sheetPreview
local sheetPreviewInfo=label(sheetPreview,"",16,-44,"GameFontHighlight",muted); sheetPreviewInfo:SetWidth(692)
local sheetPreviewBox=scrollBox(sheetPreview,16,-100,698,350,ST.backupLimit,true,false)
local sheetInput
action(sheetPreview,"Cancel",16,-466,180,function() sheetPreview:Hide() end)
action(sheetPreview,"Import copies",370,-466,344,function()
    if not sheetInput then return end
    local added,err=ST.importSheetTransfer(sheetInput)
    if not added then sheetPreviewInfo:SetText(ST.plain(err)); inform(err); return end
    sheetPreview:Hide(); selected=added[1].id; formNew=false; offsets.Player=0; ST.draw()
    inform("Imported "..#added.." character sheet(s) as new private copies.")
end)
sheetPreview:SetScript("OnHide",function() sheetInput=nil; sheetPreviewBox:SetText(""); sheetPreviewBox:ClearFocus() end)
local function previewSheets(input)
    local package,err=ST.inspectSheetTransfer(input)
    if not package then transferInfo:SetText(ST.plain(err)); inform(err); return end
    if #ST.db.player.sheets+#package.sheets>24 then inform("Not enough sheet slots; nothing imported."); transferInfo:SetText("Not enough room (24-sheet limit). Nothing imported."); return end
    local chunks={}
    for i,r in ipairs(package.sheets) do
        chunks[#chunks+1]=string.format("%d. %s\nConcept: %s\n\nAttributes / abilities:\n%s\n\nInventory:\n%s\n\nConditions:\n%s\n\nIdentity:\n%s\nIcon: %s\n\nPersonal notes:\n%s",i,r.title,r.concept,r.abilities,r.inventory,r.conditions,r.identity or "",r.icon or "",r.notes)
    end
    showModal(sheetPreview); sheetInput=input
    sheetPreviewInfo:SetText(package.kind=="Backup" and ("PRIVATE BACKUP | Page "..package.page.." / "..package.total.." | "..#package.sheets.." sheet(s). Import adds independent copies.") or (package.kind.." character sheet | Import adds an independent copy. Sharing is NOT enabled."))
    local previewText=table.concat(chunks,"\n\n================================\n\n")
    if #previewText>ST.backupLimit then previewText=input end -- exact source fits if formatted preview would clip
    setBox(sheetPreviewBox,previewText)
end
local restoreBtn
local transferMode
action(transfer,"Select all",16,-438,140,function() transferBox:SetFocus(); transferBox:HighlightText() end)
restoreBtn=action(transfer,"Restore as copy",166,-438,180,function()
    if dirty then inform("Save or discard your draft before importing.") return end
    local input=transferBox:GetText()
    if transferMode=="journal" then
        local ok,err=ST.journalUI.previewImport(input)
        if not ok then transferInfo:SetText(ST.plain(err)); inform(err) end
        return
    end
    if transferMode=="sheet" then previewSheets(input); return end
    if transferMode=="blueprint" then
        local ok,err=ST.blueprintUI.previewImport(input)
        if not ok then transferInfo:SetText(ST.plain(err)); inform(err) end
        return
    end
    if transferMode=="quest" then
        local ok,err=ST.questUI.previewImport(input)
        if not ok then transferInfo:SetText(ST.plain(err)); inform(err) end
        return
    end
    if transferMode=="package" then
        local package,err=ST.inspectPackage(input)
        if not package then transferInfo:SetText(ST.plain(err)); inform(err); return end
        local destination=camp()
        if package.kind~="Campaign" and not destination then transferInfo:SetText("Select a destination campaign first."); return end
        local summary=package.kind..": "..ST.clean(package.title,56).."\n"..#package.scenes.." scenes | "..#package.npcs.." cast | "..#package.checks.." dice checks | "..#package.encounters.." encounters | "..#package.modules.." modules"..(package.chapters and (" | "..#package.chapters.." chapters") or "")
        local target=package.kind=="Campaign" and "Create a new campaign copy." or "Append to: "..ST.clean(destination.title,60).." (nothing replaced)."
        ask(summary.."\n"..target.."\nImport GM content?",function()
            local c,kind,id=ST.importPackage(input,destination)
            if not c then inform(kind); return end
            cid=c.id; formNew=false; selected=id; offsets={}
            if kind=="Campaign" then view="Campaigns" else view="Library"; libraryUI.mode=kind=="Module" and "Modules" or "Saved encounters" end
            ST.draw(); inform(kind.." imported as independent content.")
        end)
        return
    end
    local c,err=ST.restore(input)
    if not c then transferInfo:SetText(ST.plain(err)); inform(err); return end
    transfer:Hide(); cid=c.id; formNew=false; selected=nil; offsets={}; view="Campaigns"; ST.draw(); inform("Campaign restored as a separate copy.")
end)
action(transfer,"Close",566,-438,148,function() transfer:Hide() end)
transfer:SetScript("OnHide",function() transferBox:ClearFocus(); transferBox:SetText("") end)
local function showText(text,info,restore)
    showModal(transfer)
    transferInfo:SetText(ST.plain(info))
    setBox(transferBox,text)
    transferMode=restore
    if restore then restoreBtn:SetText((restore=="package" or restore=="sheet" or restore=="quest" or restore=="blueprint" or restore=="journal") and "Preview import" or "Restore as copy"); restoreBtn:Show() else restoreBtn:Hide() end
end

-- Shared scene/NPC picker with explicit paging and clear link.
local picker=modal(550,480,"Choose a record")
modals[#modals+1]=picker
local pickInfo=label(picker,"",15,-43,"GameFontHighlightSmall",muted)
local pickRows,pickList,pickOffset,pickFn={},nil,0,nil
local pickPrev,pickNext,pickClear
local function drawPicker()
    for i,row in ipairs(pickRows) do
        local r=pickList[pickOffset+i]; row.entry=r
        if r then row:SetText(ST.plain(r.title)); row:Show() else row:Hide() end
    end
    pickInfo:SetText("Showing "..(#pickList==0 and 0 or pickOffset+1).." - "..math.min(#pickList,pickOffset+10).." of "..#pickList)
    setEnabled(pickPrev,pickOffset>0); setEnabled(pickNext,pickOffset+10<#pickList)
end
for i=1,10 do
    pickRows[i]=button(picker,"",15,-66-(i-1)*35,520,function(self)
        if self.entry and pickFn then local fn=pickFn; picker:Hide(); fn(self.entry) end
    end)
    pickRows[i]:SetHeight(31)
end
pickPrev=action(picker,"<",15,-423,75,function() pickOffset=math.max(0,pickOffset-10); drawPicker() end)
pickNext=action(picker,">",460,-423,75,function() pickOffset=pickOffset+10; drawPicker() end)
pickClear=action(picker,"Clear link",175,-423,200,function() local fn=pickFn; picker:Hide(); if fn then fn(nil) end end)
local function choose(list,exclude,fn,clear)
    pickList={} for _,r in ipairs(list) do if r.id~=exclude then pickList[#pickList+1]=r end end
    pickOffset=0 pickFn=fn
    showModal(picker)
    if clear then pickClear:Show() else pickClear:Hide() end
    drawPicker()
end

local secondary={ ["Scene setup"]=true,Cues=true,Rulesets=true,["Check setup"]=true,Handouts=true,Tools=true,["Character cards"]=true }
local moreGM=action(f,"More tools >",977,-292,126,function()
    if not allow() then return end
    local list={}
    for _,g in ipairs(groups) do if g.name==groupFor[view] then for _,name in ipairs(g.pages) do if secondary[name] then list[#list+1]={id=name,title=name} end end end end
    choose(list,nil,function(row) if row then ST.navigate(row.id) end end)
end)
ST.bookmark(moreGM);moreGM:SetFrameLevel(f:GetFrameLevel()+12);moreGM:Hide()
local cp=pages.Campaigns
form(cp,{
    {"title","Campaign name",15,-50,658,nil,100},
    {"setting","Setting / location",15,-101,658,nil,150},
    {"premise","Premise / objectives (GM reference)",15,-152,658,125,12000},
    {"notes","Private campaign notes",15,-306,658,120,12000}
})
local function saveCampaign()
    local c,err
    if formNew or not camp() then c,err=ST.newCampaign(raw(cp)) else c,err=ST.saveCampaign(camp(),raw(cp)) end
    if not c then inform(err); return end
    cid=c.id selected=nil formNew=false dirty=false; ST.draw(); inform("Campaign saved.")
end
action(cp.right,"Save campaign",15,-468,150,saveCampaign)
local deleteCampaign=action(cp.right,"Delete",174,-468,90,function()
    local c=camp(); if not c or formNew or not allow() then return end
    ask("Delete this campaign and all its records? Export a private backup first if needed.",function()
        ST.deleteCampaign(c.id); cid=ST.db.campaigns[1] and ST.db.campaigns[1].id; selected=nil; formNew=false; dirty=false; ST.draw(); inform("Campaign deleted.")
    end)
end)
local backupCampaign=action(cp.right,"Private backup",273,-468,145,function()
    if not allow() or not camp() or formNew then return end
    local text,err=ST.export(camp())
    if not text then inform(err); return end
    showText(text,"PRIVATE GM BACKUP. Includes secret notes and private recaps. Store locally; never post or share.",false)
end)
action(cp.right,"Restore copy",427,-468,120,function()
    if not allow() then return end
    showText("","Paste an entire STK4, STK3, STK2 or legacy STK1 campaign backup. Restore creates a separate campaign without overwriting records.",true)
end)
local trp=cycle(cp.right,{"TRP3 on","TRP3 off"},555,-468,118,function(v) ST.db.settings.trp3=v=="TRP3 on"; inform("TRP3 name integration "..(ST.db.settings.trp3 and "enabled." or "disabled.")) end)
if ST.buildWorkshopUI then action(cp.right,"Workshop",15,-499,180,function() return SlashCmdList.STORYTELLERSTOOLKIT("workshop") end) else label(cp.right,"GM workspace. Addon optional for players.",15,-505,"GameFontHighlightSmall",muted) end
action(cp.right,"Campaign Builder",309,-499,176,function() if allow() then ST.blueprintUI.open() end end)
local runCampaign=action(cp.right,"Open Run dashboard",493,-499,180,function() ST.navigate("Run") end)
local campaignHelp=label(cp.right,"",15,-14,"GameFontHighlightSmall",muted); campaignHelp:SetWidth(293)
action(cp.right,"Quest Designer",318,-8,165,function() ST.navigate("Quests") end)
action(cp.right,"Load tutorial",493,-8,180,function()
    if not allow() then return end
    local c,err=ST.demo(nil,true)
    if not c then inform(err); return end
    cid=c.id; selected=nil; formNew=false; ST.draw(); inform("Tutorial campaign loaded. Open Scenes to begin.")
end)

local sp=pages.Scenes
form(sp,{
    {"title","Scene name",15,-14,316,nil,100},
    {"location","Location",345,-14,328,nil,150},
    {"narration","PUBLIC narration / prepared scene text",15,-65,658,144,12000},
    {"notes","PRIVATE GM notes / secrets",15,-235,658,96,12000},
    {"labelA","Choice A label",15,-354,306,nil,80},
    {"labelB","Choice B label",345,-354,328,nil,80}
})
local branchA,branchB="", ""
local branchButtons={}
local function branchText()
    for _,b in ipairs({"A","B"}) do
        local r=ST.record(camp(),"scene",b=="A" and branchA or branchB)
        branchButtons[b]:SetText(r and ST.plain(ST.clean(r.title,34)) or "Choose scene "..b)
    end
end
for i,b in ipairs({"A","B"}) do
    local branch=b
    branchButtons[b]=action(sp.right,"Choose scene "..b,i==1 and 15 or 345,-403,i==1 and 306 or 328,function()
        local c=camp() if not c then return end
        choose(c.scenes,selected,function(r)
            if branch=="A" then branchA=r and r.id or "" else branchB=r and r.id or "" end
            stateDirty(true); branchText()
        end,true)
    end)
end
local function saveRecord(p,kind,extra)
    local c=camp() if not c then inform("Select a campaign first."); return end
    local data=raw(p); if extra then for k,v in pairs(extra) do data[k]=v end end
    local r,err=ST.upsert(c,kind,data,not formNew and selected or nil)
    if not r then inform(err); return end
    if kind=="scene" and formNew and ST.sceneDraftChapter and ST.sceneDraftChapter.campaign==c.id then
        local ok,e=ST.moveScenesToChapter(c,ST.sceneDraftChapter.id,{r.id})
        if not ok then inform(e); ST.sceneDraftChapter=nil; selected=r.id; formNew=false; dirty=false; ST.draw(); return end
    end
    ST.sceneDraftChapter=nil
    selected=r.id formNew=false dirty=false; ST.draw(); inform(kind=="npc" and "NPC saved." or kind=="scene" and "Scene saved." or "Participant saved.")
end
local function removeRecord(kind)
    if not allow() or not camp() or not selected or formNew then return end
    local c,id=camp(),selected
    ask("Remove this "..(kind=="actor" and "participant" or kind).."? This cannot be undone without a backup.",function()
        ST.remove(c,kind,id); selected=nil; formNew=false; ST.draw(); inform("Record removed.")
    end)
end
action(sp.right,"Save scene",15,-443,124,function() saveRecord(sp,"scene",{nextA=branchA,nextB=branchB}) end)
action(sp.right,"Set active",146,-443,112,function()
    if not allow() then return end
    local r,err=ST.activate(camp(),selected); if not r then inform(err); return end
    ST.draw(); inform("Active scene: "..r.title)
end)
action(sp.right,"Follow A",265,-443,100,function()
    if not allow() then return end
    local r,err=ST.follow(camp(),selected,"A"); if not r then inform(err); return end
    selected=r.id; ST.draw(); inform("Followed choice A: "..r.title)
end)
action(sp.right,"Follow B",372,-443,100,function()
    if not allow() then return end
    local r,err=ST.follow(camp(),selected,"B"); if not r then inform(err); return end
    selected=r.id; ST.draw(); inform("Followed choice B: "..r.title)
end)
action(sp.right,"Delete",582,-443,91,function() removeRecord("scene") end)
action(sp.right,"Prepare narration",15,-483,200,function()
    if allow() and camp() and selected and not formNew then prepare(ST.publicText(camp(),"scene",selected),"Saved scene narration") end
end)
local activeInfo=label(sp.right,"",230,-488,"GameFontHighlightSmall",muted); activeInfo:SetWidth(440)

local np=pages.Cast
form(np,{
    {"title","NPC name",15,-14,316,nil,100},
    {"role","Role / affiliation",345,-14,328,nil,150},
    {"description","GM reference / appearance / motivations",15,-65,658,101,12000},
    {"dialogue","PUBLIC prepared dialogue (name will be prefixed)",15,-190,658,127,12000},
    {"notes","PRIVATE secrets / behavior notes",15,-343,658,89,12000}
})
action(np.right,"Save NPC",15,-475,125,function() saveRecord(np,"npc") end)
action(np.right,"Prepare dialogue",150,-475,165,function()
    if allow() and camp() and selected and not formNew then prepare(ST.publicText(camp(),"npc",selected),"Saved NPC dialogue") end
end)
action(np.right,"Add to encounter",325,-475,170,function()
    local c=camp(); if not allow() or not c or formNew then return end
    local n=ST.record(c,"npc",selected); if not n then inform("Select a saved NPC first."); return end
    local a,err=ST.upsert(c,"actor",{title=n.title,kind="NPC",status="",gameName="",hp=10,maxHP=10,initiative=0})
    if not a then inform(err); return end
    ST.navigate("Encounters",a.id); inform("NPC added with 10/10 fictional HP. Edit as needed.")
end)
action(np.right,"Delete",582,-475,91,function() removeRecord("npc") end)

local ep=pages.Encounters
local roundLabel=label(ep.right,"",15,-15,"GameFontNormalLarge",gold); roundLabel:SetWidth(656)
action(ep.right,"Start",15,-43,110,function()
    if not allow() or not camp() then return end
    local a,err=ST.startEncounter(camp()); if not a then inform(err); return end
    ST.draw(); inform("Round 1: "..a.title.." acts first.")
end)
action(ep.right,"Next turn",134,-43,150,function()
    if not allow() or not camp() then return end
    local a,err=ST.nextTurn(camp()); if not a then inform(err); return end
    ST.draw(); inform("Next turn: "..a.title)
end)
action(ep.right,"End encounter",293,-43,156,function()
    if not allow() or not camp() then return end
    ST.endEncounter(camp()); ST.draw(); inform("Encounter ended; participant details retained.")
end)
action(ep.right,"Add target",459,-43,214,function()
    if not allow() or not camp() then return end
    local a,err=ST.target(); if not a then inform(err); return end
    local c=camp()
    for _,existing in ipairs(c.actors) do
        if existing.gameName~="" and existing.gameName:lower()==a.gameName:lower() then selected=existing.id; formNew=false; ST.draw(); inform("Target already in roster."); return end
    end
    local r,e=ST.upsert(c,"actor",a); if not r then inform(e); return end
    formNew=false selected=r.id; ST.draw(); inform("Target added to the local RP roster; no messages sent.")
end)
form(ep,{
    {"title","Participant name",15,-92,316,nil,100},
    {"gameName","Game name (optional reference)",345,-92,328,nil,100},
    {"initiative","Initiative",15,-150,204,nil,10},
    {"hp","Current fictional HP",237,-150,204,nil,10},
    {"maxHP","Max fictional HP",459,-150,214,nil,10},
    {"status","Status / condition",15,-216,658,nil,80}
})
local actorKind=choice(ep.right,{"Player","NPC","Other"},15,-270,172,true)
action(ep.right,"Save participant",197,-270,190,function() saveRecord(ep,"actor",{kind=actorKind.value}) end)
action(ep.right,"Remove",582,-270,91,function() removeRecord("actor") end)
label(ep.right,"QUICK HP ADJUSTMENT (selected saved participant)",15,-323,"GameFontNormal",gold)
local function delta(n)
    if not allow() or not camp() or formNew then return end
    local a,err=ST.adjustHP(camp(),selected,n); if not a then inform(err); return end
    ST.draw(); inform(a.title.." now has "..a.hp.."/"..a.maxHP.." fictional HP.")
end
for i,n in ipairs({-10,-5,-1,1,5,10}) do
    local v=n
    action(ep.right,n>0 and "+"..n or tostring(n),15+(i-1)*110,-351,100,function() delta(v) end)
end
label(ep.right,"The turn order is sorted by initiative, then name. Ties use a stable ID.",15,-402,"GameFontHighlightSmall",muted)
label(ep.right,"Zero HP does not remove or skip a participant. The GM controls outcomes.",15,-424,"GameFontHighlightSmall",muted)
label(ep.right,"These are fictional RP stats, not actual WoW unit health or combat actions.",15,-446,"GameFontHighlightSmall",muted)
action(ep.right,"Saved encounters",15,-485,209,function() libraryUI.open("Saved encounters") end)

local dp=pages.Dice
dp.new:Hide()
local history={}
local serial=0
local diceResult
local stagedCheck
local notation=box(dp.right,20,-42,305,26,32,false)
notation:SetText("1d20")
label(dp.right,"Dice expression",15,-20,"GameFontNormal",gold)
local dc=box(dp.right,355,-42,140,26,10,false)
label(dp.right,"Difficulty (optional)",350,-20,"GameFontNormal",gold)
local mode=cycle(dp.right,{"Normal","Advantage","Disadvantage"},15,-83,210)
local result=scrollBox(dp.right,15,-152,658,145,13000,true,false)
label(dp.right,"RESULT (local RP dice, not a server /roll)",15,-128,"GameFontNormal",gold)
local function showResult()
    setBox(result,diceResult and (diceResult.text..(diceResult.outcome and diceResult.outcome~="" and "\n\nOutcome ("..ST.plain(diceResult.checkTitle).."):\n"..diceResult.outcome or "")) or "No roll yet.")
end
action(dp.right,"Roll dice",234,-83,180,function()
    local r,err=ST.roll(notation:GetText(),mode.value,dc:GetText())
    if not r then inform(err); return end
    local c=camp()
    local preset=stagedCheck and c and stagedCheck.campaign==c.id and ST.asset(c,"check",stagedCheck.id)
    if preset and preset.notation==r.notation and preset.mode==r.mode and (preset.dc=="" and r.dc==nil or tonumber(preset.dc)==r.dc and r.dc~=nil) then
        r.checkTitle=preset.title; r.outcome=r.success==true and preset.successText or r.success==false and preset.failureText or ""
    end
    serial=serial+1; r.id="roll:"..serial; r.title=r.notation.." = "..r.total
    table.insert(history,1,r); if #history>20 then table.remove(history) end
    diceResult=r; selected=r.id; offsets.Dice=0; ST.drawList(); showResult(); inform("Local roll complete. Nothing has been sent.")
end)
action(dp.right,"Prepare result",15,-322,200,function()
    if diceResult then prepare(diceResult.text,"Local RP dice result") else inform("Roll first.") end
end)
local function logRoll(visibility)
    if not diceResult or not camp() then inform("Roll and select a campaign first."); return end
    local e,err=ST.addRecap(camp(),diceResult.text,visibility)
    if not e then inform(err); return end
    inform("Roll added to session "..e.session.." ("..visibility..").")
end
action(dp.right,"Log privately",224,-322,207,function() logRoll("Private") end)
action(dp.right,"Log as public",440,-322,233,function() logRoll("Public") end)
label(dp.right,"Examples: d20, 2d6+3, 1d100-10. Up to 50 dice with 2-1000 sides.",15,-370,"GameFontHighlightSmall",muted)
label(dp.right,"Advantage/disadvantage uses the better/worse of two rolls of one die.",15,-392,"GameFontHighlightSmall",muted)
label(dp.right,"Difficulty is optional. An equal or higher modified total is a success.",15,-414,"GameFontHighlightSmall",muted)
label(dp.right,"History holds the last 20 rolls until reload. Use Log to retain a result.",15,-436,"GameFontHighlightSmall",muted)
label(dp.right,"For verifiable game rolls, use WoW's built-in /roll instead.",15,-458,"GameFontHighlightSmall",muted)
action(dp.right,"Saved checks",15,-486,200,function() libraryUI.open("Dice checks") end)
action(dp.right,"Prepare outcome",225,-486,207,function()
    if diceResult and diceResult.outcome and diceResult.outcome~="" then prepare(diceResult.outcome,"Saved check outcome") else inform("Load and roll a check with a scripted outcome first.") end
end)
libraryUI.loadCheck=function(c,r)
    if r.method~="Local dice" or r.comparison~="At least" or r.criticalSuccess~="" or r.criticalFailure~="" or r.partialMargin~="" then ST.openCheck(c,r); return end
    ST.navigate("Dice")
    setBox(notation,r.notation); setBox(dc,r.dc); mode:SetValue(r.mode)
    stagedCheck={campaign=c.id,id=r.id}
    diceResult=nil; selected=nil; showResult(); ST.drawList()
    inform("Check loaded: "..r.title..". Click Roll dice when ready.")
end

local rp=pages.Recap
local sessionLabel=label(rp.right,"",15,-15,"GameFontNormalLarge",gold)
action(rp.right,"New session",492,-10,181,function()
    if not allow() or not camp() then return end
    ST.newSession(camp()); formNew=true selected=nil; ST.draw(); inform("Started a new recap session.")
end)
label(rp.right,"Visibility",15,-60,"GameFontHighlightSmall",muted)
local visibility=choice(rp.right,{"Private","Public"},100,-54,160,true)
label(rp.right,"Private entries are excluded from public copies and narration.",277,-60,"GameFontHighlightSmall",muted)
form(rp,{{"text","Recap text",15,-96,658,247,12000}})
action(rp.right,"Save recap",15,-388,140,function()
    local c=camp(); if not c then inform("Select a campaign first."); return end
    local text=rp.form.text:GetText()
    local e,err
    if formNew or not selected then e,err=ST.addRecap(c,text,visibility.value) else e,err=ST.saveRecap(c,selected,text,visibility.value) end
    if not e then inform(err); return end
    selected=e.id; formNew=false; ST.draw(); inform("Saved "..e.visibility.." recap.")
end)
action(rp.right,"Prepare entry",166,-388,171,function()
    if not allow() or not camp() then return end
    local text=ST.publicText(camp(),"recap",selected)
    if text=="" then inform("Only saved Public recap entries can be prepared."); return end
    prepare(text,"Saved public recap")
end)
action(rp.right,"Delete",582,-388,91,function()
    if not allow() or not camp() or not selected or formNew then return end
    local c,id=camp(),selected
    ask("Remove this recap entry?",function() ST.removeRecap(c,id); selected=nil; formNew=false; ST.draw(); inform("Recap removed.") end)
end)
local function copyRecap(all)
    if not allow() or not camp() then return end
    local text=ST.publicRecap(camp(),not all and camp().session or nil)
    if text=="" then inform("No public recap entries in this selection."); return end
    if #text>ST.backupLimit then inform("Recap is too large to copy in this panel. Copy individual entries instead."); return end
    showText(text,"PUBLIC RECAP ONLY. Review before copying to Campfire Tales or sharing elsewhere.",false)
end
action(rp.right,"Copy this session",15,-434,205,function() copyRecap(false) end)
action(rp.right,"Copy all public",232,-434,205,function() copyRecap(true) end)
action(rp.right,"Quest recap",449,-434,224,function()
    if ST.questUI then ST.questUI.openCampaignRecap(camp()) end
end)
label(rp.right,"Quest recap: reach a linked quest ending, then review a public retelling for CFT.",15,-483,"GameFontHighlightSmall",muted)

do
    local lp=pages.Library
    local modes={"Modules","Saved encounters","Dice checks"}
    local kinds={Modules="module",["Saved encounters"]="encounter",["Dice checks"]="check"}
    local lists={Modules="modules",["Saved encounters"]="encounters",["Dice checks"]="checks"}
    local sub,toggles={},{}
    local draft={}
    local refsButtons={}
    local roster
    local checkMode
    local counts
    local function current()
        return camp() and not formNew and ST.asset(camp(),kinds[libraryUI.mode],selected)
    end
    local function kind() return kinds[libraryUI.mode] end
    libraryUI.list=function(c) return c[lists[libraryUI.mode]] or {} end
    libraryUI.open=function(m,id)
        if not allow() then return end
        if not camp() then inform("Create or select a campaign first."); return end
        libraryUI.mode=m; offsets.Library=0; ST.navigate("Library",id)
    end
    for i,m in ipairs(modes) do
        local key=m
        toggles[m]=action(lp.right,m,15+(i-1)*220,-10,210,function() libraryUI.open(key) end)
        local panel=CreateFrame("Frame",nil,lp.right)
        panel:SetPoint("TOPLEFT",0,-45); panel:SetSize(689,450); panel:Hide()
        sub[m]={right=panel,fields={}}
    end
    -- Select reusable asset references from this campaign. Edits commit only on Done.
    local multi=modal(580,530,"Select assets")
    modals[#modals+1]=multi
    local multiLabel=label(multi,"",15,-43,"GameFontHighlightSmall",muted); multiLabel:SetWidth(540)
    local rows,items,checked,offset,done={}, {}, {},0,nil
    local back,forward
    local function drawMulti()
        local count=0 for _,r in ipairs(items) do if checked[r.id] then count=count+1 end end
        multiLabel:SetText(count.." selected / "..#items.."  |  Choose rows, then Done")
        for i,w in ipairs(rows) do
            local r=items[offset+i]; w.entry=r
            if r then w:SetText((checked[r.id] and "[x] " or "[ ] ")..ST.plain(ST.clean(r.title,86))); w:Show() else w:Hide() end
        end
        setEnabled(back,offset>0); setEnabled(forward,offset+11<#items)
    end
    for i=1,11 do
        rows[i]=button(multi,"",15,-66-(i-1)*34,550,function(self)
            if self.entry then checked[self.entry.id]=not checked[self.entry.id]; drawMulti() end
        end)
        rows[i]:SetHeight(30)
    end
    back=action(multi,"<",15,-449,62,function() offset=math.max(0,offset-11); drawMulti() end)
    forward=action(multi,">",503,-449,62,function() offset=offset+11; drawMulti() end)
    action(multi,"Select all",87,-449,190,function() for _,r in ipairs(items) do checked[r.id]=true end drawMulti() end)
    action(multi,"Clear all",287,-449,205,function() checked={}; drawMulti() end)
    action(multi,"Cancel",15,-487,260,function() multi:Hide(); done=nil end)
    action(multi,"Done",305,-487,260,function()
        local out={}
        for _,r in ipairs(items) do if checked[r.id] then out[#out+1]=r.id end end
        local cb=done; done=nil; multi:Hide(); if cb then cb(out) end
    end)
    local function multiSelect(key)
        local c=camp(); if not c then return end
        items=c[key]; offset=0; checked={}
        for _,id in ipairs(draft[key] or {}) do checked[id]=true end
        done=function(out)
            draft[key]=out; stateDirty(true); libraryUI.updateRefs()
        end
        showModal(multi); drawMulti()
    end
    local labels={scenes="Scenes",npcs="Cast",checks="Dice checks",encounters="Encounters"}
    function libraryUI.updateRefs()
        local b=refsButtons[libraryUI.mode]
        if b then for key,w in pairs(b) do w:SetText(labels[key].." ("..#(draft[key] or {})..")") end end
        if roster then roster:SetText("Saved roster: "..#(draft.actors or {}).." participants (fictional stats)") end
        if counts then
            local c=camp()
            if c and libraryUI.mode=="Modules" then
                local resolved=ST.closure(c,draft,"Module")
                counts:SetText("Export includes "..#resolved.scenes.." scenes, "..#resolved.npcs.." cast, "..#resolved.checks.." checks, "..#resolved.encounters.." encounters (with dependencies).")
            else counts:SetText("") end
        end
    end
    local function extraRefs()
        local c=camp(); if not c then return end
        local options={} for _,k in ipairs(ST.extKinds) do options[#options+1]={id=k,title=k.." ("..#(draft[k] or {})..")"} end
        choose(options,nil,function(r) multiSelect(r.id) end)
    end
    local function refs(m,keys,y)
        refsButtons[m]={}
        local panel=sub[m].right
        for i,key in ipairs(keys) do
            local k=key
            local col=(i-1)%2; local row=math.floor((i-1)/2)
            refsButtons[m][k]=action(panel,labels[k],15+col*334,y-row*32,322,function() multiSelect(k) end)
        end
    end
    local function save()
        local c=camp()
        if not c then return end
        local v=raw(sub[libraryUI.mode])
        if kind()=="check" then v.mode=checkMode.value
        else
            for _,k in ipairs(ST.refKinds) do v[k]=draft[k] or {} end
            if kind()=="encounter" then v.actors=draft.actors or {} end
        end
        local r,err=ST.saveAsset(c,kind(),v,not formNew and selected or nil)
        if not r then inform(err); return end
        selected=r.id; formNew=false; ST.draw(); inform("Saved "..kind()..": "..r.title)
    end
    local function remove()
        if not allow() then return end
        local r=current(); if not r then inform("Choose a saved record."); return end
        local c,k=camp(),kind()
        ask("Delete this "..k.." definition? Other content remains, but references to it are removed.",function()
            ST.deleteAsset(c,k,r.id); selected=nil; formNew=false; ST.draw(); inform("Definition removed.")
        end)
    end
    local function export()
        if not allow() then return end
        local r=current(); if not r then inform("Save and select a record first."); return end
        local k=kind()=="module" and "Module" or "Encounter"
        local data,err=ST.exportPackage(camp(),k,r.id)
        if not data then inform(err); return end
        local info=assert(ST.inspectPackage(data))
        showText(data,"GM PACKAGE (may contain spoilers). "..ST.summaryPackage(info)..". Select all and copy the entire text.",false)
    end
    local m=sub.Modules
    form(m,{
        {"title","Module name",15,-7,658,nil,100},
        {"description","Module synopsis / GM-only information",15,-58,658,116,12000}
    })
    label(m.right,"SELECT MODULE ASSETS",15,-202,"GameFontNormal",gold)
    refs("Modules",{"scenes","npcs","checks","encounters"},-225)
    counts=label(m.right,"",15,-304,"GameFontHighlightSmall",muted); counts:SetWidth(658)
    action(m.right,"More attachments",15,-336,240,extraRefs)
    label(m.right,"Scene dependencies included automatically.",270,-343,"GameFontHighlightSmall",muted)
    action(m.right,"Save module",15,-379,162,save)
    action(m.right,"Export module",188,-379,200,export)
    action(m.right,"Delete",581,-379,91,remove)
    label(m.right,"Modules are live references until exported. Exported packages are independent snapshots.",15,-415,"GameFontHighlightSmall",muted)
    local e=sub["Saved encounters"]
    form(e,{
        {"title","Encounter name",15,-7,658,nil,100},
        {"briefing","PUBLIC encounter briefing / script",15,-58,658,73,12000},
        {"notes","PRIVATE GM encounter script",15,-155,658,71,12000}
    })
    refs("Saved encounters",{"scenes","npcs","checks"},-251)
    action(e.right,"Snapshot live roster",349,-283,322,function()
        local c=camp(); if not c then return end
        local a,err=ST.snapshotRoster(c); if not a then inform(err); return end
        draft.actors=a; stateDirty(true); libraryUI.updateRefs(); inform("Roster snapshot copied. Save encounter to retain it.")
    end)
    roster=label(e.right,"",15,-319,"GameFontHighlightSmall",muted); roster:SetWidth(655)
    action(e.right,"Save encounter",15,-348,160,save)
    action(e.right,"Export encounter",186,-348,191,export)
    action(e.right,"Delete",581,-348,91,remove)
    action(e.right,"Load roster",15,-387,160,function()
        if not allow() then return end
        local c,r=camp(),current(); if not r then inform("Save and select an encounter first."); return end
        if c.started then inform("End the active encounter first."); return end
        ask("Load "..r.title.."'s roster? This replaces the idle live roster, not any saved encounter. Snapshot it first if needed.",function()
            local loaded,err=ST.loadEncounter(c,r.id)
            if not loaded then inform(err); return end
            ST.navigate("Encounters"); inform("Roster loaded. Review participants, then Start when ready.")
        end)
    end)
    action(e.right,"Prepare briefing",186,-387,191,function()
        if allow() then local r=current(); if r then prepare(r.briefing,"Saved encounter briefing") else inform("Save an encounter first.") end end
    end)
    action(e.right,"More attachments",15,-420,240,extraRefs)
    label(e.right,"Load does not start an encounter.",270,-427,"GameFontHighlightSmall",muted)
    local d=sub["Dice checks"]
    form(d,{
        {"title","Check name",15,-7,316,nil,100},
        {"notation","Dice expression",345,-7,170,nil,32},
        {"dc","DC (optional)",530,-7,143,nil,10},
        {"successText","PUBLIC success script",15,-95,322,100,12000},
        {"failureText","PUBLIC failure script",350,-95,323,100,12000},
        {"notes","PRIVATE GM instructions",15,-227,658,105,12000}
    })
    label(d.right,"Roll mode",15,-63,"GameFontHighlightSmall",muted)
    checkMode=choice(d.right,{"Normal","Advantage","Disadvantage"},104,-56,206,true)
    action(d.right,"Save check",15,-375,150,save)
    action(d.right,"Load into Dice",176,-375,194,function()
        if not allow() then return end
        local r=current(); if not r then inform("Save and select a check first."); return end
        libraryUI.loadCheck(camp(),r)
    end)
    action(d.right,"Advanced setup",382,-375,190,function() ST.navigate("Check setup",selected) end)
    action(d.right,"Delete",581,-375,91,remove)
    label(d.right,"Attach checks to modules/encounters. Outcomes are never sent automatically.",15,-415,"GameFontHighlightSmall",muted)
    -- Allow window-close and tab changes to clear every library editor's focus.
    for _,s in pairs(sub) do for _,box in ipairs(s.fields) do lp.fields[#lp.fields+1]=box end end
    action(lp.right,"Import package",15,-501,200,function()
        if allow() then showText("","Paste a full STK4 campaign, STK3/STK2 module, encounter or campaign, or a legacy STK1 campaign. Preview before importing. GM content may contain secrets.", "package") end
    end)
    label(lp.right,"Import adds independent copies; never starts narration.",230,-506,"GameFontHighlightSmall",muted)
    function libraryUI.draw(c)
        ST.migrateContent(c)
        for _,mode in ipairs(modes) do
            if mode==libraryUI.mode then sub[mode].right:Show(); toggles[mode]:LockHighlight()
            else sub[mode].right:Hide(); toggles[mode]:UnlockHighlight(); clearFocus(sub[mode]) end
        end
        local r=not formNew and (ST.asset(c,kind(),selected) or libraryUI.list(c)[1])
        if r then selected=r.id else selected=nil; formNew=true end
        draft=ST.deepCopy(r or {})
        fill(sub[libraryUI.mode],r or (kind()=="check" and {notation="1d20",dc="12"} or nil))
        if kind()=="check" then checkMode:SetValue(r and r.mode or "Normal") end
        lp.heading:SetText(libraryUI.mode=="Modules" and "MODULES" or libraryUI.mode=="Saved encounters" and "ENCOUNTERS" or "DICE CHECKS")
        libraryUI.updateRefs()
    end
end

advanced=ST.buildAdvancedUI({
    pages=pages,playerNav=playerNav,action=action,button=button,label=label,field=field,area=area,form=form,fill=fill,raw=raw,choose=choose,
    ask=ask,inform=inform,camp=camp,view=function() return view end,visible=function() return f:IsShown() end,selected=function() return selected end,isNew=function() return formNew end,
    select=function(id,new) selected=id; formNew=new end,draw=function() ST.draw() end,
    dirty=stateDirty,allow=allow,autoAllowed=function() syncBlocker(); return not dirty and not openModal() end,enable=setEnabled,choice=choice,cycle=cycle,scrollBox=scrollBox,box=box,setBox=setBox,
    modal=modal,showModal=function(m) showModal(m) end,
    registerModal=function(m) modals[#modals+1]=m; if blocker then m:HookScript("OnHide",syncBlocker) end end,
    unregisterModal=function(m) for i=#modals,1,-1 do if modals[i]==m then table.remove(modals,i) end end end,
    showText=showText,prepare=prepare
})

ST.campaignUI=ST.buildCampaignUI({
    frame=f, playerNav=playerNav, action=action, button=button, label=label, box=box, scrollBox=scrollBox, setBox=setBox, cycle=cycle,
    camp=camp, view=function() return view end, allow=allow, enable=setEnabled, draw=function() ST.draw() end,
    modal=modal, registerModal=function(m) modals[#modals+1]=m end, showModal=function(m) showModal(m) end,
    ask=ask, choose=choose, inform=inform, showText=showText, switchCampaign=function(id,resume) return ST.switchCampaign(id,resume) end
})
ST.questUI=ST.buildQuestUI({
    page=pages.Quests,action=action,button=button,label=label,form=form,fill=fill,raw=raw,
    selected=function() return selected end,isNew=function() return formNew end,
    select=function(id,new) selected=id; formNew=new end,draw=function() ST.draw() end,
    dirty=stateDirty,allow=allow,enable=setEnabled,cycle=cycle,scrollBox=scrollBox,box=box,setBox=setBox,
    modal=modal,registerModal=function(m) modals[#modals+1]=m end,showModal=function(m) showModal(m) end,
    ask=ask,choose=choose,inform=inform,showText=showText,prepare=prepare
})
ST.blueprintUI=ST.buildBlueprintUI({
    action=action,button=button,label=label,box=box,scrollBox=scrollBox,setBox=setBox,cycle=cycle,
    allow=allow,enable=setEnabled,draw=function() ST.draw() end,
    modal=modal,registerModal=function(m) modals[#modals+1]=m end,showModal=function(m) showModal(m) end,
    ask=ask,choose=choose,inform=inform,showText=showText,
    switchCampaign=function(id,resume) return ST.switchCampaign(id,resume) end
})
ST.journalUI=ST.buildJournalUI({
    action=action,button=button,label=label,box=box,scrollBox=scrollBox,setBox=setBox,cycle=cycle,
    allow=allow,enable=setEnabled,draw=function() ST.draw() end,
    modal=modal,registerModal=function(m) modals[#modals+1]=m end,showModal=function(m) showModal(m) end,
    ask=ask,choose=choose,inform=inform,showText=showText
})
local drawCache
local function currentList()
    if drawCache and drawCache.view==view then return drawCache.list end
    local c=camp()
    if view=="Quests" then return ST.questUI.list()
    elseif view=="Campaigns" then return ST.db.campaigns
    elseif view=="Dice" then return history
    elseif view=="Player" or view=="Run" or view=="Scene setup" or view=="Cues" or view=="Progress" or view=="Rulesets" or view=="Check setup" or view=="Handouts" or view=="Timeline" or view=="Tools" or view=="Ready check" or view=="Character cards" then return advanced.list(view,c)
    elseif not c then return {}
    elseif view=="Scenes" then return c.scenes
    elseif view=="Cast" then return c.npcs
    elseif view=="Encounters" then return ST.order(c)
    elseif view=="Library" then return libraryUI.list(c)
    elseif view=="Recap" then
        local out={}
        for i=#c.recap,1,-1 do out[#out+1]=c.recap[i] end
        return out
    end
    return {}
end
local function short(t,n) return ST.plain(ST.clean(t,n)) end
local function rowText(r)
    if view=="Quests" then return ST.plain(ST.questUI.row(r))
    elseif view=="Campaigns" then return short(r.title,23).." | "..short(r.playthroughName,15)
    elseif view=="Scenes" then return (camp().activeScene==r.id and "* " or "")..short(r.title,38)
    elseif view=="Encounters" then return (camp().started and camp().turn==r.id and "> " or "")..r.initiative.."  "..short(r.title,20).."  "..r.hp.."/"..r.maxHP
    elseif view=="Recap" then return "S"..r.session.." "..(r.visibility=="Private" and "[GM] " or "[RP] ")..short(r.text:match("^[^\n]*") or r.text,25)
    else return ST.plain(advanced.row(view,r)) end
end
function ST.drawList()
    if view=="Player" then return end
    local p=pages[view]
    local list=currentList()
    local offset=math.min(offsets[view] or 0,math.max(0,math.floor((#list-1)/12)*12)); offsets[view]=offset
    for i,row in ipairs(p.rows) do
        local r=list[offset+i]
        row.entry=r
        if r then
            row:SetText(rowText(r)); row:Show()
            if not formNew and r.id==(view=="Campaigns" and cid or selected) then row:LockHighlight() else row:UnlockHighlight() end
        else row:Hide() end
    end
    p.count:SetText((#list==0 and "0 records" or ((offset+1).." - "..math.min(offset+12,#list).." of "..#list)))
    setEnabled(p.prev,offset>0); setEnabled(p.next,offset+12<#list)
end
local names={Campaigns="CAMPAIGNS",Quests="QUEST LIBRARY",Scenes="SCENES",Cast="NPC CAST",Encounters="TURN ORDER",Dice="RECENT ROLLS",Recap="SESSION LOG",Library="LIBRARY"}
local function drawUI()
    if not ST.db then return end
    painting=true
    local c=camp()
    if view~="Player" and not c and not formNew and #ST.db.campaigns>0 then cid=(ST.campaign(ST.db.settings.lastGMCampaign) or ST.db.campaigns[1]).id; c=camp() end
    if view~="Campaigns" and view~="Quests" and view~="Dice" and view~="Player" and view~="Ready check" and view~="Character cards" and not c then view="Campaigns"; formNew=true end
    if c and view~="Player" then
        ST.reconcileChapters(c); ST.db.settings.lastGMCampaign=c.id
    end
    layoutRole()
    ST.campaignUI.layout(c,view=="Player")
    local secondaryCount=0;local slot=0
    for _,g in ipairs(groups) do if g.name==groupFor[view] then
        for _,key in ipairs(g.pages) do
            if secondary[key] then secondaryCount=secondaryCount+1 else
                local t=tabs[key];t:ClearAllPoints();t:SetPoint("TOPLEFT",977,-292-slot*32);slot=slot+1
            end
        end
    end end
    if view~="Player" and secondaryCount>0 then
        moreGM:ClearAllPoints();moreGM:SetPoint("TOPLEFT",977,-292-slot*32);moreGM:SetWidth(126);moreGM:SetText("More tools >");if secondary[view] then moreGM:LockHighlight() else moreGM:UnlockHighlight() end;moreGM:Show()
    else moreGM:Hide() end
    for _,key in ipairs(views) do
        local p=pages[key]; local t=tabs[key]
        if key==view then p:Show(); if t then t:LockHighlight() end
        else p:Hide(); clearFocus(p); if t then t:UnlockHighlight() end end
        if t then
            if groupFor[key]==groupFor[view] and view~="Player" and not secondary[key] then t:Show() else t:Hide() end
            setEnabled(t,c~=nil or key=="Campaigns" or key=="Quests" or key=="Dice" or key=="Ready check" or key=="Character cards")
        end
    end
    for name,w in pairs(groupTabs) do
        if view=="Player" then w:Hide()
        else w:Show(); if name==groupFor[view] then w:LockHighlight() else w:UnlockHighlight() end end
    end
    context:SetText(view=="Player" and "PLAYER WORKSPACE | no campaign required" or view=="Quests" and "QUEST DESIGNER | no campaign required" or view=="Campaigns" and formNew and "NEW CAMPAIGN DRAFT" or c and ((short(c.title,25)).." / "..short(c.playthroughName,15).." / Ch "..(select(2,ST.chapter(c,c.activeChapter)) or 1)) or "NO CAMPAIGN SELECTED")
    local p=pages[view]; p.heading:SetText(names[view] or view:upper())
    if view=="Campaigns" then
        if not c then formNew=true end
        fill(cp,not formNew and c or nil)
        campaignHelp:SetText(not formNew and c and "Adventures switches groups; Chapters organizes scenes." or "Start with a quest, or create a campaign.")
        setEnabled(deleteCampaign,c~=nil and not formNew); setEnabled(backupCampaign,c~=nil and not formNew); setEnabled(runCampaign,c~=nil and not formNew)
        trp:SetValue(ST.db.settings.trp3 and "TRP3 on" or "TRP3 off")
    elseif view=="Quests" then
        ST.questUI.draw()
    elseif view=="Scenes" then
        local r=not formNew and (ST.record(c,"scene",selected) or ST.record(c,"scene",c.activeScene) or c.scenes[1])
        if r then selected=r.id else selected=nil formNew=true end
        fill(sp,r); branchA=r and r.nextA or ""; branchB=r and r.nextB or ""; branchText()
        local a=ST.record(c,"scene",c.activeScene)
        local target=formNew and ST.sceneDraftChapter and ST.sceneDraftChapter.campaign==c.id and ST.chapter(c,ST.sceneDraftChapter.id)
        activeInfo:SetText(target and ("NEW SCENE IN: "..short(target.title,42)) or a and ("ACTIVE: "..short(a.title,47)) or "No active scene")
    elseif view=="Cast" then
        local r=not formNew and (ST.record(c,"npc",selected) or c.npcs[1])
        if r then selected=r.id else selected=nil formNew=true end
        fill(np,r)
    elseif view=="Encounters" then
        local r=not formNew and (ST.record(c,"actor",selected) or ST.order(c)[1])
        if r then selected=r.id else selected=nil formNew=true end
        fill(ep,r or {initiative=0,hp=10,maxHP=10}); actorKind:SetValue(r and r.kind or "Player")
        local turn=ST.record(c,"actor",c.turn)
        roundLabel:SetText(c.started and ("Round "..c.round.."  |  Current: "..short(turn and turn.title or "Unknown",55)) or "Encounter ready / not started")
    elseif view=="Dice" then
        if selected then diceResult=ST.find(history,selected) or diceResult end
        if diceResult then selected=diceResult.id end
        formNew=false; showResult()
    elseif view=="Library" then
        libraryUI.draw(c)
    elseif view=="Recap" then
        local r=not formNew and (ST.find(c.recap,selected) or c.recap[#c.recap])
        if r then selected=r.id else selected=nil formNew=true end
        fill(rp,r); visibility:SetValue(r and r.visibility or "Private")
        sessionLabel:SetText("Session "..c.session..(r and "  |  Viewing session "..r.session or "  |  New recap"))
    else
        if view=="Character cards" then drawCache={view=view,list=advanced.list(view,c)} end
        advanced.draw(view,c,p,drawCache and drawCache.list)
    end
    -- Ensure the selected row is visible following a branch or creation.
    local target=view=="Campaigns" and cid or selected
    if target and not formNew then for i,r in ipairs(currentList()) do if r.id==target then offsets[view]=math.floor((i-1)/12)*12; break end end end
    ST.drawList(); drawCache=nil
    painting=false; stateDirty(false)
end
function ST.draw()
    local ok,err=pcall(drawUI)
    if not ok then
        painting=false; drawCache=nil
        -- Include a short diagnostic, without logging note/sheet contents.
        local detail=tostring(err):match("^[^\r\n]+") or "UI render failed"
        ST.lastUIError=ST.clean(detail,160)
        inform("UI error. Type /quill status and report the Lua error.")
        if geterrorhandler then geterrorhandler()(err) else ST.print("UI redraw failed.") end
        return false
    end
    ST.lastUIError=nil
    return true
end
function ST.navigate(name,id,restoreNew)
    if not ST.db or not pages[name] or not allow() then return false end

    if name~="Campaigns" and name~="Quests" and name~="Dice" and name~="Player" and name~="Ready check" and name~="Character cards" and not camp() then inform("Create or select a campaign first."); return false end
    if name=="Player" and view=="Player" and id==nil and restoreNew==nil then return true end
    if name=="Player" and view~="Player" then
        gmLast={view=view,id=selected,new=formNew}
        if id==nil and playerLast then id=playerLast.id; restoreNew=playerLast.new end
    elseif name~="Player" and view=="Player" then
        playerLast={id=selected,new=formNew}
    end
    ST.sceneDraftChapter=nil
    if view~=name and f.bcPageTurn then f.bcPageTurn() end
    view=name; selected=id or (name=="Run" and camp() and camp().activeScene or nil); formNew=restoreNew==true; ST.draw()
    return true
end
function ST.newChapterScene(id)
    local c=camp()
    if view=="Player" or not c or not ST.chapter(c,id) or not allow() then return false end
    if ST.navigate("Scenes",nil,true) then
        ST.sceneDraftChapter={campaign=c.id,id=id}; ST.draw()
        inform("New scene will be saved in the selected chapter."); return true
    end
    return false
end
function ST.switchCampaign(id,resume)
    if view=="Player" or not allow() then return false end
    local c=ST.campaign(id)
    if not c then inform("Adventure no longer exists."); return false end
    if resume then
        local r,e=ST.resumePlaythrough(c)
        if not r then inform(e); return false end
    end
    cid=c.id; selected=nil; formNew=false; offsets={}; ST.sceneDraftChapter=nil
    if resume then view="Run"; selected=c.activeScene end
    ST.draw()
    inform((resume and "Resumed: " or "Selected: ")..c.title.." | "..c.playthroughName)
    return true
end
function ST.openGM()
    if view~="Player" then return end
    if not allow() then return end
    if not camp() and #ST.db.campaigns>0 then cid=(ST.campaign(ST.db.settings.lastGMCampaign) or ST.db.campaigns[1]).id end
    local last=gmLast
    if last and (camp() or last.view=="Campaigns" or last.view=="Quests" or last.view=="Dice" or last.view=="Ready check" or last.view=="Character cards") then
        ST.navigate(last.view,last.id,last.new)
    else
        if ST.navigate("Campaigns") then inform("GM tools: create a campaign, open Quest Designer, or load the guided tutorial.") end
    end
end
blocker=CreateFrame("Frame",nil,f)
blocker:SetAllPoints(f); blocker:SetFrameLevel(f:GetFrameLevel()+25); blocker:EnableMouse(false); if blocker.SetMouseClickEnabled then blocker:SetMouseClickEnabled(false) end; blocker:Hide()
-- Intercept clicks behind local modals; no game-level secure buttons or keyboard capture.
local originalShow=showModal
showModal=function(m)
    for _,p in pairs(pages) do clearFocus(p) end
    notation:ClearFocus(); dc:ClearFocus()
    originalShow(m); syncBlocker()
end
for _,m in ipairs(modals) do m:HookScript("OnHide",syncBlocker) end
f:HookScript("OnShow",syncBlocker)
f:SetScript("OnHide",function()
    for i=#modals,1,-1 do if modals[i]:IsShown() then modals[i]:Hide() end end
    blocker:EnableMouse(false); if blocker.SetMouseClickEnabled then blocker:SetMouseClickEnabled(false) end; blocker:Hide()
    for _,p in pairs(pages) do clearFocus(p) end
    notation:ClearFocus(); dc:ClearFocus()
end)
function ST.uiStatus()
    syncBlocker()
    return "v"..ST.version.." | "..view..(view=="Player" and ST.playerPage and (" / "..ST.playerPage()) or "").." | draft: "..(dirty and "yes" or "no").." | dialog: "..(openModal() and "yes" or "no").." | blocker: "..(blocker and blocker:IsShown() and "yes" or "no").." | last navigation click: "..(ST.lastNavClick or "none").." | editor mouse: "..(ST.editorMouseStatus or "none")..(ST.lastUIError and (" | render error: "..ST.lastUIError) or "")
end
function ST.toggle()
    if not ST.db then ST.init(); ST.draw() end
    if f:IsShown() then f:Hide() else
        fitWindow(); f:Show()
    end
end
function ST.openCampfireSource(key)
    if not ST.db then return nil,"Open Quill first." end
    local source
    for _,s in ipairs(ST.campfireHooks()) do if s.key==key then source=s; break end end
    if not source then return nil,"Source is no longer available for adaptation." end
    if not ST.navigate("Quests") then return nil,"Save or discard your Quill draft and close dialogs first." end
    if not f:IsShown() then ST.toggle() end
    ST.questUI.openSource(source)
    return true
end
function ST.openLinkedQuest(id)
    if not ST.db or not ST.quest(id) then return nil,"This quest design no longer exists." end
    if not ST.navigate("Quests",id) then return nil,"Save or discard your Quill draft and close dialogs first." end
    if not f:IsShown() then ST.toggle() end
    return true
end
-- Optional Horizon navigation never activates a scene or advances playthrough.
function ST.openHorizonRecord(kind,id,parent)
    if not ST.db or not allow() then return false,"Save or discard your Quill draft first." end
    if kind=="Quest" then return ST.openLinkedQuest(id) end
    if kind=="Recap" then
        local recap=ST.find(ST.questRecaps(),id)
        if not recap then return false,"Public recap no longer exists." end
        if not ST.navigate("Campaigns") then return false,"GM tools unavailable." end
        if not f:IsShown() then ST.toggle() end
        showText(recap.body..((recap.credit or "")~="" and ("\n\n["..recap.credit.."]") or ""),"PUBLIC RECAP: "..recap.title..". Copy for review; edits are not saved.",false)
        return true
    end
    local c=ST.campaign(kind=="Campaign" and id or parent)
    if not c then return false,"Adventure no longer exists." end
    if kind=="Scene" and not ST.record(c,"scene",id) or kind=="Chapter" and not ST.chapter(c,id)
        or kind=="Encounter" and not ST.asset(c,"encounter",id) or kind=="Module" and not ST.asset(c,"module",id) then
        return false,"Source no longer exists."
    end
    if kind~="Campaign" and kind~="Chapter" and kind~="Scene" and kind~="Encounter" and kind~="Module" then return false,"Unknown source." end
    if view=="Player" and not ST.navigate("Campaigns") then return false,"GM tools unavailable." end
    if not ST.switchCampaign(c.id,false) then return false,"Could not select campaign." end
    local page=kind=="Scene" and "Scenes" or (kind=="Encounter" or kind=="Module") and "Library" or "Campaigns"
    if page=="Library" then libraryUI.mode=kind=="Module" and "Modules" or "Saved encounters" end
    local record=(kind=="Scene" or page=="Library") and id or nil
    if not ST.navigate(page,record) then return false,"Could not open record." end
    if not f:IsShown() then ST.toggle() end
    if kind=="Chapter" then return ST.campaignUI.openChapter(id) end
    return true
end
local function horizonOpen()
    if not ST.db or not allow() then return end
    if view=="Player" then inform("Select a saved source in GM tools first.");return end
    local b=QuietHorizonRPBridge
    if type(b)~="table" or b.version~=1 or b.edition~=ST.edition or type(b.open)~="function" then
        inform("Enable Quiet Horizon 0.4.0 or later for linked illustrations.");return
    end
    local c=camp()
    local kind,id,parent
    if view=="Quests" and selected and ST.quest(selected) then kind,id="Quest",selected
    elseif c and view=="Scenes" and selected and ST.record(c,"scene",selected) then kind,id,parent="Scene",selected,c.id
    elseif c and view=="Library" and selected and libraryUI.mode=="Saved encounters" and ST.asset(c,"encounter",selected) then kind,id,parent="Encounter",selected,c.id
    elseif c and view=="Library" and selected and libraryUI.mode=="Modules" and ST.asset(c,"module",selected) then kind,id,parent="Module",selected,c.id
    elseif c and view~="Player" then kind,id="Campaign",c.id end
    if not kind then inform("Select a saved campaign, scene, module, encounter or quest in GM tools.");return end
    local ok,err=ST.call(b.open,kind,id,parent)
    if ok then f:Hide() else inform(err or "Quiet Horizon could not open the link.") end
end
horizonButton=button(f,"Horizon illustrations",655,-671,140,horizonOpen)
horizonButton:SetFrameLevel(f:GetFrameLevel()+12); horizonButton:Hide()
f:HookScript("OnShow",layoutRole)

SLASH_STORYTELLERSTOOLKIT1="/storyteller"
SLASH_STORYTELLERSTOOLKIT2="/stk"
SLASH_STORYTELLERSTOOLKIT3="/waywardquill"
SLASH_STORYTELLERSTOOLKIT4="/quill"
SlashCmdList.STORYTELLERSTOOLKIT=function(msg)
    msg=ST.trim(msg):lower()
    local windowAction=msg:match("^window%s+(.+)$")
    if windowAction and ST.workspaceCommand then ST.workspaceCommand(windowAction);return end
    if msg=="horizon" then if not f:IsShown() then ST.toggle() end horizonOpen();return end
    local minimapAction=msg:match("^minimap%s+(.+)$")
    if (msg=="minimap" or minimapAction) and ST.minimapCommand then
        if not ST.db then ST.init(); ST.draw() end
        ST.minimapCommand(minimapAction or "show"); return
    end
    if msg=="compose" or msg=="rpcompose" then
        if ST.openRPComposer then return ST.openRPComposer({label=label,box=box,scrollBox=scrollBox,cycle=cycle,action=action,setBox=setBox}) end
        return false
    end
    if msg=="help" then ST.print("Use /quill to open Player by default. /quill gm opens GM tools. Player tabs: /quill quick, /quill sheets, /quill handouts, /quill readiness. /quill builder, /quill quests, /quill adventures, /quill myadventures, /quill journal, /quill publish, /quill horizon, /quill dice, /quill ready, /quill status, /quill workshop, /quill offers, /quill compose and /quill minimap show/hide/reset also work."); return end
    if (msg=="workshop" or msg=="offers" or msg=="sendhandout") and ST.buildWorkshopUI then
        if not ST.db then ST.init(); ST.draw() end
        if not allow() then return false end
        if not f:IsShown() then ST.toggle() end
        if not ST.workshopUI then
            ST.workshopUI=ST.buildWorkshopUI({action=action,label=label,box=box,scrollBox=scrollBox,setBox=setBox,cycle=cycle,
                modal=modal,registerModal=function(m) modals[#modals+1]=m;m:HookScript("OnHide",syncBlocker) end,showModal=showModal,
                ask=ask,choose=choose,draw=ST.draw,builder=function() return SlashCmdList.STORYTELLERSTOOLKIT("builder") end,
                run=function(id) if not ST.navigate("Campaigns") then return false end;if not ST.switchCampaign(id,false) then return false end;return ST.navigate("Run") end})
        end
        return ST.workshopUI.open(msg)
    end
    if msg=="status" then ST.print(ST.uiStatus()); return end
    if msg=="builder" or msg=="campaignbuilder" then
        if not ST.db then ST.init(); ST.draw() end
        if not f:IsShown() then ST.toggle() end
        if ST.navigate("Campaigns") then ST.blueprintUI.openCurrent(camp());return true end
        return false
    end
    if msg=="quests" or msg=="quest" then
        if not ST.db then ST.init(); ST.draw() end
        if not f:IsShown() then ST.toggle() end
        return ST.navigate("Quests")
    end
    if msg=="journal" or msg=="publish" then
        if not ST.db then ST.init(); ST.draw() end
        if not f:IsShown() then ST.toggle() end
        if ST.navigate(msg=="journal" and "Player" or "Campaigns") then
            if msg=="journal" then ST.journalUI.open() else ST.journalUI.openGM(camp()) end
            return true
        end
        return false
    end
    if msg=="adventures" or msg=="myadventures" then
        if not ST.db then ST.init(); ST.draw() end
        if not allow() then return false end
        if msg=="adventures" then ST.openGM() elseif not ST.navigate("Player") then return false end
        if not f:IsShown() then ST.toggle() end
        if msg=="adventures" then ST.campaignUI.open() else ST.campaignUI.personal() end
        return true
    end
    if msg=="quick" or msg=="sheets" or msg=="handouts" or msg=="readiness" then
        if not ST.db then ST.init(); ST.draw() end
        local modes={quick="Quick play",sheets="Optional sheets",handouts="Handout inbox",readiness="Readiness"}
        local ok=ST.openPlayerTab(modes[msg]); if not f:IsShown() then ST.toggle() end; return ok
    end
    if msg=="dice" or msg=="player" or msg=="ready" or msg=="gm" then
        if not ST.db then ST.init(); ST.draw() end
        local ok; if msg=="gm" then if not allow() then return false end; ST.openGM();ok=view~="Player" else ok=ST.navigate(msg=="player" and "Player" or msg=="ready" and "Ready check" or "Dice") end; if not f:IsShown() then ST.toggle() end;return ok
    else ST.toggle() end
end
SLASH_WAYWARDQUILLRPCOMPOSE1="/rpcompose"
SlashCmdList.WAYWARDQUILLRPCOMPOSE=function() return SlashCmdList.STORYTELLERSTOOLKIT("compose") end
BINDING_HEADER_WAYWARDQUILL="The Wayward Quill"
BINDING_NAME_WAYWARDQUILL_RPCOMPOSE="Open roleplay composer"
function WaywardQuill_OpenRPComposer() return SlashCmdList.STORYTELLERSTOOLKIT("compose") end
local init=CreateFrame("Frame")
init:RegisterEvent("ADDON_LOADED")
init:SetScript("OnEvent",function(self,event,addon)
    if addon=="StorytellersToolkit" then ST.init(); ST.draw(); if ST.RefreshMinimap then ST.RefreshMinimap() end; ST.print("Ready. Type /quill to open Player, or /quill gm for GM tools.") end
end)
ST.frame=f

-- Shared compact launcher and proportional workspace scaling.
if ST.attachWorkspaceTools then
    ST.attachWorkspaceTools(f,"The Wayward Quill",355,-19,function() return ST.db and ST.db.settings end,allow,ST.print)
    if ST.workspacePlace then ST.workspacePlace(view=="Player" and 355 or 625,view=="Player" and -13 or -38) end
end

ST.TutorialTargets={{playerToggle,"Player tools are optional; no dice or sheet required to join.",1},{gmToggle,"GM means storyteller. Open authoring and campaign tools.",5}}
