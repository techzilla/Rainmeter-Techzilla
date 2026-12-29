-- Mock only; run from the suite root with Lua 5.1+ or luatex --luaonly.
local opts, vars, visible, enabled, measures, known, runs, logs={}, {}, {}, {}, {}, {}, 0, 0
local function inventoryFile(name)
    local section
    for line in io.lines(name) do
        line=line:gsub("^\239\187\191","")
        local s=line:match('^%[([^%]]+)%]$')
        if s then known[s]=true; section=s
        elseif section=="Variables" then
            local k,v=line:match("^([%w_]+)=(.*)$"); if k then vars[k]=v end
        end
    end
end
inventoryFile("@Resources/Theme.inc")
inventoryFile("Storage/Storage.ini")
inventoryFile("Storage/DiskMeasures.inc")
inventoryFile("Storage/DiskMeters.inc")
local zeroWidth = false
local function getMeasure(name)
    assert(known[name], "unknown measure "..name)
    local m=measures[name] or {}
    return {GetStringValue=function() return m.s or "" end, GetValue=function() return m.n or 0 end, GetMaxValue=function() return m.max or 0 end}
end
SKIN={}
function SKIN:GetMeasure(name) return getMeasure(name) end
function SKIN:GetMeter(name)
    assert(known[name],"unknown meter "..name)
    return {GetW=function() return zeroWidth and 0 or #(opts[name..":Text"] or "")*7 end}
end
local widthRead = false
function SKIN:GetVariable(name,default)
    if name=='PanelWidth' then widthRead=true end
    if name=="@" then return "@Resources/" end
    return vars[name] or default
end
function SKIN:ReplaceVariables(value)
    return (value:gsub('#([^#]+)#',function(key)
        return self:ReplaceVariables(assert(self:GetVariable(key),key))
    end))
end
function SKIN:ParseFormula(value)
    -- Only checked-in fixture expressions, not user input.
    return assert((loadstring or load)('return '..value))()
end
function SKIN:Bang(cmd,a,b,c)
    if cmd=='!CommandMeasure' then runs=runs+1
    elseif cmd=='!SetOption' then assert(known[a],a); opts[a..":"..b]=c
    elseif cmd=='!SetVariable' then vars[a]=b
    elseif cmd=='!ShowMeter' then assert(known[a],a); visible[a]=true
    elseif cmd=='!HideMeter' then assert(known[a],a); visible[a]=false
    elseif cmd=='!EnableMeasureGroup' or cmd=='!EnableMeasure' then enabled[a]=true
    elseif cmd=='!DisableMeasureGroup' or cmd=='!DisableMeasure' then enabled[a]=false
    elseif cmd=='!UpdateMeasure' then assert(known[a],a)
    elseif cmd=='!UpdateMeter' then assert(known[a],a)
    elseif cmd=='!UpdateMeterGroup' then assert(a:match('^Disk[1-8]Card$'),a)
    elseif cmd=='!Log' then logs=logs+1
    else error("unexpected bang "..cmd) end
end
-- Rainmeter converts UTF-16 LE/BOM scripts to UTF-8 internally. Reproduce
-- that boundary in the standalone Lua harness and fail if the BOM is lost.
local function loadRainmeterScript(path)
    local file=assert(io.open(path,'rb'))
    local raw=file:read('*a'); file:close()
    assert(raw:sub(1,2)=='\255\254','Expected UTF-16 LE BOM in '..path)
    assert(#raw%2==0,'Incomplete UTF-16 code unit')
    local parts, i = {}, 3
    while i<=#raw do
        local cp=raw:byte(i)+256*raw:byte(i+1); i=i+2
        if cp>=0xD800 and cp<=0xDBFF then
            local lo=raw:byte(i)+256*raw:byte(i+1); i=i+2
            assert(lo>=0xDC00 and lo<=0xDFFF,'Invalid surrogate pair')
            cp=0x10000+(cp-0xD800)*1024+lo-0xDC00
        else assert(cp<0xDC00 or cp>0xDFFF,'Unpaired surrogate') end
        local c=string.char
        if cp<128 then parts[#parts+1]=c(cp)
        elseif cp<2048 then parts[#parts+1]=c(192+math.floor(cp/64),128+cp%64)
        elseif cp<65536 then parts[#parts+1]=c(224+math.floor(cp/4096),128+math.floor(cp/64)%64,128+cp%64)
        else parts[#parts+1]=c(240+math.floor(cp/262144),128+math.floor(cp/4096)%64,128+math.floor(cp/64)%64,128+cp%64) end
    end
    local compile=loadstring or load
    assert(compile(table.concat(parts),'@'..path))()
end
local function record(...)
    local fields={...}
    for i,v in ipairs(fields) do fields[i]=tostring(v):gsub('%%','%%25') end
    return table.concat(fields,'\t')
end
local function disk(id,number,counter)
    return record('D',id,number,'Disk model '..id,2000000000000,counter)
end
local function volume(id,parent,mount,guid,label)
    return record('V',id,parent,mount,label or 'Data',guid)
end
local guid1=[[\\?\Volume{11111111-1111-1111-1111-111111111111}\]]
local guid2=[[\\?\Volume{22222222-2222-2222-2222-222222222222}\]]
local guid3=[[\\?\Volume{33333333-3333-3333-3333-333333333333}\]]
local a,b=disk('a',0,'0 C: D:'),disk('b',1,'1 E:')
local c=volume('c','a',[[C:\]],guid1,'System')
local d=volume('d','a',[[D:\]],guid2)
local e=volume('e','b',[[E:\]],guid3)
local f=volume('f','',[[F:\]],'','Unsupported')
local function discover(...)
    measures.measureDiscovery={s='STORAGE1\n'..table.concat({...},'\n')..'\nEND'}
    OnDiscovery(); return Update()
end
loadRainmeterScript('@Resources/Lua/Storage.lua')
Initialize()
assert(Update()==0 and runs==1,'startup')
RequestDiscovery(true); assert(runs==1,'prevent overlapping execution')
assert(discover(b,a,e,c,f,d)==3)
assert(opts['Disk1Title:Text']=='Disk 0' and opts['Disk2Title:Text']=='Disk 1')
assert(opts['Disk3Title:Text']=='Other volumes')
assert(opts['Disk1ReadRaw:Name']=='0 C: D:' and opts['Disk2WriteRaw:Name']=='1 E:')
assert(opts['Disk1Volume1Used:Drive']==guid1 and opts['Disk1Volume2Used:Drive']==guid2)
assert(opts['Disk1Volume1Label:Text']=='C: System')
assert(visible.Disk1Volume1Branch and visible.Disk1Volume2Branch and not visible.Disk1Volume3Branch)
assert(vars.Disk1VolumeCount=='2' and not visible.Disk3Volume1Branch)
assert(enabled.Disk1Traffic and enabled.Disk2Traffic and not enabled.Disk3Traffic)
assert(not visible.Disk3FooterDivider and not visible.Disk3ReadValue and not visible.Disk4Background)
assert(opts['Disk1ReadValue:Text']=='N/A')
measures.Disk1Volume1Used={n=400,max=1000}
measures.Disk1Volume2Used={n=600,max=1000}
Update()
assert(opts['Disk1ReadValue:Text']=='%1B/s' and opts['Disk1Volume1Value:Text']=='%1%')
assert(opts['Disk3Volume1Value:Text']=='N/A')
-- Stable slots despite reordered real disk numbers; bind newly discovered exact counters.
local a2,b2=disk('a',3,'3 C: D:'),disk('b',0,'0 E:')
assert(discover(a2,b2,e,c,d,f)==3)
assert(opts['Disk1Title:Text']=='Disk 3' and opts['Disk2Title:Text']=='Disk 0')
assert(tonumber(vars.Disk2Y)<tonumber(vars.Disk1Y))
assert(opts['Disk1ReadRaw:Name']=='3 C: D:' and opts['Disk1ReadValue:Text']=='N/A')
-- Invalid mapping preserves inventory but suppresses live readings.
assert(discover(a2,volume('x','missing',[[X:\]],guid3))==3)
assert(not enabled.Disk1Traffic and not enabled.Disk1Capacity)
assert(opts['meterNotice:Text']=='Storage inventory stale' and opts['Disk1Volume1Value:Text']=='N/A')
assert(discover(a2,b2,c,d,e,f)==3)
assert(enabled.Disk1Traffic and enabled.Disk1Volume1Used)
assert(discover(disk('a',3,'_Total'),b2)==3 and not enabled.Disk1Traffic)
assert(discover(a2,a2)==3 and opts['meterNotice:Text']=='Storage inventory stale')
-- Successful inventory with missing verified counter stays N/A.
assert(discover(disk('a',3,''),c)==1)
assert(not enabled.Disk1Traffic and opts['Disk1ReadValue:Text']=='N/A')
assert(not visible.Disk2Background and not visible.Disk3Background)
Update()
assert(opts['Disk1Volume1Value:Text']=='%1%')
measures.Disk1Volume1Used.max=0
Update()
assert(opts['meterNotice:Text']=='Refreshing changed storage...' and opts['Disk1Volume1Value:Text']=='N/A')
-- Capacity and inventory limits are explicit. Other card takes priority.
local items={}
for i=0,8 do items[#items+1]=disk('disk'..i,i,tostring(i)) end
for i=1,7 do items[#items+1]=volume('vol'..i,'disk0',string.char(64+i)..':\\','') end
items[#items+1]=volume('z','',[[Z:\]],'')
assert(discover((unpack or table.unpack)(items))==8)
assert(opts['meterNotice:Text']=='Showing 8 of 10 cards')
local first,other
for i=1,8 do
    if opts['Disk'..i..'Title:Text']=='Disk 0' then first='Disk'..i end
    if opts['Disk'..i..'Title:Text']=='Other volumes' and visible['Disk'..i..'Background'] then other='Disk'..i end
end
assert(first and other)
assert(opts[first..'VolumeNotice:Text']=='+1 more volumes' and visible[first..'VolumeNotice'])
assert(not visible[other..'FooterDivider'] and not enabled[other..'Traffic'])
assert(discover()==0 and opts['meterNotice:Text']=='No matching disks or volumes')
for i=1,8 do assert(not visible['Disk'..i..'Background'] and not enabled['Disk'..i..'Traffic']) end
print('Storage mock checks passed')
