local _, ST = ...
-- UTF-8 byte offsets match EditBox:SetCursorPosition. The native editor
-- remains authoritative; this layout is a fallback for clients that route
-- a click to the scroll container or fail to move the insertion cursor.
local function boundaries(text)
    local offsets={0}
    local i=1
    while i<=#text do
        i=i+1
        while i<=#text do
            local b=text:byte(i)
            if b<128 or b>=192 then break end
            i=i+1
        end
        offsets[#offsets+1]=i-1
    end
    return offsets
end
function ST.editorLayout(text,width,measure)
    local rows,base={},0
    width=math.max(1,width)
    for paragraph in (text.."\n"):gmatch("(.-)\n") do
        local offsets=boundaries(paragraph)
        if #offsets==1 then
            rows[#rows+1]={text=paragraph,offsets=offsets,first=1,last=1,base=base}
        else
            local first=1
            while first<#offsets do
                local left,right,best=first+1,#offsets,first
                while left<=right do
                    local mid=math.floor((left+right)/2)
                    local length=measure(paragraph:sub(offsets[first]+1,offsets[mid]))
                    if length<=width then best=mid left=mid+1 else right=mid-1 end
                end
                if best==first then best=first+1 end
                if best<#offsets then
                    -- Prefer word wrapping, but split a long single word when necessary.
                    local nextGlyph=paragraph:sub(offsets[best]+1,offsets[best+1])
                    if nextGlyph:match("^%s$") then
                        -- Keep separator whitespace on the previous row rather
                        -- than indenting a word that wraps at the right edge.
                        repeat
                            best=best+1
                            nextGlyph=best<#offsets and paragraph:sub(offsets[best]+1,offsets[best+1]) or ""
                        until not nextGlyph:match("^%s$")
                    else
                        for br=best,first+1,-1 do
                            local glyph=paragraph:sub(offsets[br-1]+1,offsets[br])
                            if glyph:match("^%s$") then best=br break end
                        end
                    end
                end
                rows[#rows+1]={text=paragraph,offsets=offsets,first=first,last=best,base=base}
                first=best
            end
        end
        base=base+#paragraph+1
    end
    return rows
end
function ST.editorCursorAt(rows,x,y,lineHeight,measure)
    if #rows==0 then return 0,0,0 end
    lineHeight=math.max(1,lineHeight)
    local rowIndex=math.floor(math.max(0,y)/lineHeight)+1
    local beyond=rowIndex>#rows
    rowIndex=math.min(#rows,rowIndex)
    local row=rows[rowIndex]
    local function span(index)
        return measure(row.text:sub(row.offsets[row.first]+1,row.offsets[index]))
    end
    local index=row.first
    if beyond or x>=span(row.last) then
        index=row.last
    elseif x>0 then
        local low,high=row.first,row.last
        while low<high do
            local mid=math.floor((low+high)/2)
            if span(mid)<x then low=mid+1 else high=mid end
        end
        index=low
        if index>row.first and math.abs(x-span(index-1))<math.abs(span(index)-x) then index=index-1 end
    end
    return row.base+row.offsets[index],span(index),(rowIndex-1)*lineHeight
end
