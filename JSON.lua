local _,ST=...
local arrayMT={}
function ST.jsonArray(t) return setmetatable(t or {},arrayMT) end
function ST.isJSONArray(t) return type(t)=="table" and getmetatable(t)==arrayMT end
local escapes={['"']='\\"',['\\']='\\\\',['\b']='\\b',['\f']='\\f',['\n']='\\n',['\r']='\\r',['\t']='\\t'}
local function quote(s)
    return '"'..s:gsub('[%z\1-\31\\"]',function(c) return escapes[c] or string.format("\\u%04x",c:byte()) end)..'"'
end
local function encode(v,d)
    if d>14 then error("Package is too deeply nested.") end
    if type(v)=="string" then return quote(v)
    elseif type(v)=="number" and v==math.floor(v) and math.abs(v)<1e12 then return string.format("%.0f",v)
    elseif type(v)=="boolean" then return v and "true" or "false"
    elseif type(v)=="table" then
        local out={}
        if ST.isJSONArray(v) then
            for i,x in ipairs(v) do out[i]=encode(x,d+1) end
            return "["..table.concat(out,",").."]"
        end
        local keys={}
        for k in pairs(v) do if type(k)~="string" then error("Invalid object key.") end keys[#keys+1]=k end
        table.sort(keys)
        for _,k in ipairs(keys) do out[#out+1]=quote(k)..":"..encode(v[k],d+1) end
        return "{"..table.concat(out,",").."}"
    end
    error("Unsupported package value.")
end
function ST.jsonEncode(v) return encode(v,0) end
local function utf8char(n)
    if n<0x80 then return string.char(n)
    elseif n<0x800 then return string.char(0xC0+math.floor(n/64),0x80+n%64)
    elseif n<0x10000 then return string.char(0xE0+math.floor(n/4096),0x80+math.floor(n/64)%64,0x80+n%64)
    else return string.char(0xF0+math.floor(n/262144),0x80+math.floor(n/4096)%64,0x80+math.floor(n/64)%64,0x80+n%64) end
end
local function validUTF8(s)
    local i=1
    while i<=#s do
        local a,b,c,d=s:byte(i,i+3)
        if a<128 then i=i+1
        elseif a>=194 and a<=223 and b and b>=128 and b<=191 then i=i+2
        elseif a>=224 and a<=239 and b and c and b>=128 and b<=191 and c>=128 and c<=191 and (a~=224 or b>=160) and (a~=237 or b<160) then i=i+3
        elseif a>=240 and a<=244 and b and c and d and b>=128 and b<=191 and c>=128 and c<=191 and d>=128 and d<=191 and (a~=240 or b>=144) and (a~=244 or b<=143) then i=i+4
        else return false end
    end
    return true
end
function ST.jsonDecode(s)
    if type(s)~="string" or #s>ST.backupLimit then error("Package must be at most 200,000 bytes.") end
    if not validUTF8(s) then error("Package is not valid UTF-8.") end
    local i,n,nodes=1,#s,0
    local function ws() while i<=n and s:sub(i,i):match("%s") do i=i+1 end end
    local function char() ws(); return s:sub(i,i) end
    local function expect(c) if char()~=c then error("Expected '"..c.."' at byte "..i..".") end i=i+1 end
    local function hex()
        local h=s:sub(i,i+3)
        if #h~=4 or h:find("[^%da-fA-F]") then error("Invalid Unicode escape.") end
        i=i+4 return tonumber(h,16)
    end
    local function str()
        expect('"')
        local out,start={},i
        while i<=n do
            local b=s:byte(i)
            if b==34 then out[#out+1]=s:sub(start,i-1); i=i+1; return table.concat(out)
            elseif b==92 then
                out[#out+1]=s:sub(start,i-1); i=i+1
                local e=s:sub(i,i); i=i+1
                local m={['"']='"',['\\']='\\',['/']='/',b='\b',f='\f',n='\n',r='\r',t='\t'}
                if e=="u" then
                    local c=hex()
                    if c>=0xD800 and c<=0xDBFF then
                        if s:sub(i,i+1)~="\\u" then error("Invalid Unicode surrogate.") end
                        i=i+2; local d=hex()
                        if d<0xDC00 or d>0xDFFF then error("Invalid Unicode surrogate.") end
                        c=0x10000+(c-0xD800)*1024+d-0xDC00
                    elseif c>=0xDC00 and c<=0xDFFF then error("Invalid Unicode surrogate.") end
                    out[#out+1]=utf8char(c)
                elseif m[e] then out[#out+1]=m[e] else error("Invalid JSON escape.") end
                start=i
            elseif b<32 then error("Unescaped control character in string.")
            else i=i+1 end
        end
        error("Unterminated JSON string.")
    end
    local value
    value=function(depth)
        nodes=nodes+1
        if depth>14 or nodes>30000 then error("Package structure is too large.") end
        local c=char()
        if c=='"' then return str()
        elseif c=="{" then
            i=i+1; local t={}
            if char()=="}" then i=i+1; return t end
            repeat
                local k=str()
                if t[k]~=nil then error("Duplicate object key.") end
                expect(":"); t[k]=value(depth+1)
                local x=char()
                if x=="}" then i=i+1; return t end
                expect(",")
            until false
        elseif c=="[" then
            i=i+1; local t=ST.jsonArray()
            if char()=="]" then i=i+1; return t end
            repeat
                t[#t+1]=value(depth+1)
                if char()=="]" then i=i+1; return t end
                expect(",")
            until false
        elseif s:sub(i,i+3)=="true" then i=i+4; return true
        elseif s:sub(i,i+4)=="false" then i=i+5; return false
        else
            local a,b,num=s:find("(-?%d+)",i)
            if a~=i or #num>15 or num:match("^%-?0%d") then error("Invalid JSON value at byte "..i..".") end
            i=b+1; local v=tonumber(num)
            if not v or math.abs(v)>=1e12 then error("Invalid package integer.") end
            return v
        end
    end
    local v=value(0); ws()
    if i<=n then error("Unexpected trailing JSON data.") end
    return v
end
