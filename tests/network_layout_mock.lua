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
inventoryFile("Network/Network.ini")
inventoryFile("Network/AdapterMeasures.inc")
inventoryFile("Network/AdapterMeters.inc")
local zeroWidth = false
local function getMeasure(name)
    assert(known[name], "unknown measure "..name)
    local m=measures[name] or {}
    return {GetStringValue=function() return m.s or "" end, GetValue=function() return m.n or 0 end}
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
    elseif cmd=='!UpdateMeter' then assert(known[a],a)
    elseif cmd=='!UpdateMeterGroup' then assert(a:match('^Adapter[1-8]Card$'),a)
    elseif cmd=='!Log' then logs=logs+1
    else error("unexpected bang "..cmd) end
end
local function record(idx,id,alias,kind,primary,model,v4,v6,gw4,gw6,ping,mac)
    local fields={'IF',tostring(idx),id,alias,model,kind,tostring(primary),
        v4,v6,gw4,gw6,tostring(ping),mac}
    for i,v in ipairs(fields) do fields[i]=v:gsub('%%','%%25') end
    return table.concat(fields,'\t')
end
local a=record(17,'{A}','Ethernet 2','Ethernet',1,'Long hardware description which needs truncating',
    '192.168.1.20','2001:db8:1234:1234:1234:1234:1234:1234','192.168.1.1','fe80::1%17',1,'02:00:00:00:00:01')
local b=record(19,'{B}','Wi-Fi','WiFi',0,'Wireless','192.168.2.20','','192.168.2.1','',0,'02:00:00:00:00:02')
local function discover(...)
    measures.measureDiscovery={s='NETADV2\n'..table.concat({...},'\n')..'\nEND'}
    OnDiscovery()
    return Update()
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
loadRainmeterScript('@Resources/Layout.lua')
Initialize()
assert(widthRead,'Layout must use the common PanelWidth token')
assert(Update()==0 and runs==1,"startup inventory")
RequestDiscovery(true); assert(runs==1,"prevent overlap")
assert(discover(a,b)==2)
assert(opts['Adapter1Title:Text']=='Ethernet 2' and opts['Adapter2Title:Text']=='Wi-Fi')
assert(opts['Adapter2Icon:Text']=='\238\156\129','Wi-Fi icon must be U+E701')
-- Address groups share a single label and retain every character of every value.
local function unwrapped(value) return (value:gsub('#CRLF#','')) end
assert(opts['Adapter1Label1:Text']=='Local addresses' and vars.Adapter1Property1Stack=='1')
assert(vars.Adapter1Property1Align=='Left' and vars.Adapter1Property2Align=='Left')
assert(unwrapped(opts['Adapter1Value1:Text'])=='192.168.1.20'..'2001:db8:1234:1234:1234:1234:1234:1234')
assert(opts['Adapter1Value1:Text']:match('^192%.168%.1%.20#CRLF#'))
assert(opts['Adapter1Value1:ToolTipText']=='')
assert(opts['Adapter1Label2:Text']=='Gateway addresses')
assert(unwrapped(opts['Adapter1Value2:Text'])=='192.168.1.1fe80::1%17')
assert(opts['Adapter1Label3:Text']=='MAC' and vars.Adapter1Property3Stack=='0')
assert(vars.Adapter1Property3Align=='Right')
assert(tonumber(vars.Adapter1Property2Offset)==(1+tonumber(vars.Adapter1Property1Lines))*20+6)
assert(tonumber(vars.Adapter1Property3Offset)==tonumber(vars.Adapter1Property2Offset)+(1+tonumber(vars.Adapter1Property2Lines))*20+6)
assert(tonumber(vars.Adapter1Property4Offset)==tonumber(vars.Adapter1Property3Offset)+20)
assert(opts['Adapter2Label1:Text']=='Local addresses' and opts['Adapter2Value1:Text']=='192.168.2.20')
assert(opts['Adapter2Label2:Text']=='Gateway addresses' and opts['Adapter2Value2:Text']=='192.168.2.1')
local initialY=tonumber(vars.Adapter1Y)
-- Public group omits unavailable families, and all visible addresses remain whole.
assert(opts['meterPublicAddresses:Text']=='N/A')
zeroWidth=true
local ipv6='2001:db8:1234:5678:90ab:cdef:1234:5678'
measures.measurePublicIPv4={s='192.0.2.10'}
measures.measurePublicIPv6={s=ipv6}
Update()
assert(unwrapped(opts['meterPublicAddresses:Text'])=='192.0.2.10'..ipv6)
assert(opts['meterPublicAddresses:ToolTipText']=='')
assert(tonumber(vars.PublicAddressLines)>2 and tonumber(vars.Adapter1Y)>initialY)
zeroWidth=false
PublicFailed(4)
measures.measurePublicIPv6={s='2001:db8::1'}
Update()
assert(opts['meterPublicAddresses:Text']=='2001:db8::1')
assert(vars.PublicAddressLines=='1' and tonumber(vars.Adapter1Y)==initialY)
PublicReady(4); PublicFailed(6); Update()
assert(opts['meterPublicAddresses:Text']=='192.0.2.10')
PublicFailed(4); Update()
assert(opts['meterPublicAddresses:Text']=='N/A')
assert(enabled.Adapter1Traffic and enabled.Adapter2Traffic and enabled.Adapter1Ping and not enabled.Adapter2Ping)
assert(visible.Adapter1HeaderDivider and visible.Adapter1FooterDivider and not visible.Adapter3Background)
assert(opts['Adapter1Model:ToolTipText']~='' and opts['Adapter2Model:ToolTipText']=='')
assert(opts['Adapter1Value2:ToolTipText']=='')
assert(opts['Adapter1Value3:ToolTipText']=='')
assert(tonumber(vars.Adapter2Y)>tonumber(vars.Adapter1Y))
-- Ensure the gateway RTT row is visible, routed to the expected target, and
-- reports actual ping results (including a failed or ineligible probe).
local function gatewayValue(slot)
    for r=1,6 do
        local p='Adapter'..slot
        if visible[p..'Label'..r] and opts[p..'Label'..r..':Text']=='Gateway RTT' then
            return opts[p..'Value'..r..':Text']
        end
    end
    error('missing gateway RTT row for slot '..slot)
end
assert(opts['Adapter1Ping:DestAddress']=='192.168.1.1')
measures.Adapter1Ping={n=3}
for i=1,7 do Update() end
assert(gatewayValue(1)=='3 ms' and gatewayValue(2)=='N/A')
assert(opts['Adapter1UpValue:UpdateDivider']=='2' and opts['Adapter1DownValue:UpdateDivider']=='2')
measures.Adapter1Ping={n=-1}
Update()
assert(gatewayValue(1)=='Timeout')
measures.Adapter1Ping={n=3}
assert(discover(b,a)==2 and opts['Adapter1Title:Text']=='Ethernet 2' and tonumber(vars.Adapter1Y)>tonumber(vars.Adapter2Y))
-- Establish native signatures, then simulate a change. Old routing and rates must be invalidated.
for i=1,15 do Update() end
measures.BestGateway={s='192.168.100.1'}
for i=1,5 do Update() end
assert(not enabled.Adapter1Ping and not enabled.Adapter1Traffic and opts['meterNotice:Text']=='Refreshing changed interfaces...')
assert(discover(a,b)==2 and enabled.Adapter1Ping and enabled.Adapter1Traffic)
assert(discover(a,a)==2 and logs==1 and not enabled.Adapter1Ping and not enabled.Adapter1Traffic)
assert(opts['meterNotice:Text']=='Adapter inventory stale')
assert(discover(a,a)==2 and logs==1,"deduplicate failure log")
assert(discover(a)==1 and enabled.Adapter1Traffic and not visible.Adapter2Background)
-- Multiple addresses fill one group, preserve the explicit family limits
-- and fit all six semantic properties in the worst-case Ethernet card.
local many=record(17,'{A}','Ethernet 2','Ethernet',1,'Model',
    '192.168.1.20;192.168.1.21;192.168.1.22;192.168.1.23;192.168.1.24;192.168.1.25',
    '2001:db8::1;2001:db8::2;2001:db8::3;2001:db8::4;2001:db8::5',
    '192.168.1.1;192.168.1.2','fe80::1%17;fe80::2%17',1,'02:00:00:00:00:01')
assert(discover(many)==1)
assert(opts['Adapter1Value1:Text']=='192.168.1.20#CRLF#192.168.1.21#CRLF#192.168.1.22#CRLF#192.168.1.23#CRLF#192.168.1.24#CRLF#2001:db8::1#CRLF#2001:db8::2#CRLF#2001:db8::3#CRLF#2001:db8::4')
assert(vars.Adapter1Property1Lines=='9')
assert(opts['Adapter1Value2:Text']=='192.168.1.1#CRLF#fe80::1%17')
assert(opts['Adapter1Label6:Text']=='More addresses' and opts['Adapter1Value6:Text']=='+4')
local all={}
for i=1,9 do all[i]=record(i,'{id'..i..'}','Adapter '..i,'Ethernet',i==1 and 1 or 0,'Model',
    '192.0.2.'..i,'','','',0,'') end
local unpackValues=table.unpack or unpack
assert(discover(unpackValues(all))==8)
assert(opts['meterNotice:Text']=='Showing 8 of 9 interfaces')
assert(visible.Adapter8Background)
assert(discover()==0 and opts['meterNotice:Text']=='No connected matching interfaces')
assert(not visible.Adapter8Background and not enabled.Adapter8Traffic)
-- Model actual wall-clock intervals: the controller runs every two seconds,
-- while discovery and cooldown are expressed in seconds rather than callbacks.
vars.LiveUpdateDivider='2'
local before=runs
loadRainmeterScript('@Resources/Layout.lua')
Initialize()
assert(Update()==0 and runs==before+1)
assert(discover(a)==1) -- first discovery at t=2, next controller update t=4
for i=1,148 do Update() end -- t=300, next inventory due t=302
assert(runs==before+1,'periodic inventory fired before 300 elapsed seconds')
Update()
assert(runs==before+2,'periodic inventory must still run after 300 seconds')
before=runs
loadRainmeterScript('@Resources/Layout.lua')
Initialize()
assert(Update()==0 and runs==before+1)
assert(discover(a)==1)
for i=1,6 do Update() end -- t=16, only 14 seconds since start
RequestDiscovery(false)
assert(runs==before+1,'cooldown must prevent launches before 15 elapsed seconds')
Update() -- t=18
RequestDiscovery(false)
assert(runs==before+2,'cooldown must not accidentally become 30 seconds')
print('Network mock checks passed')
