-- Mock only; run from the suite root with Lua 5.1+ or luatex --luaonly.
local opts, vars, visible, enabled, measures, known, runs, logs={}, {}, {}, {}, {}, {}, 0, 0
local function inventoryFile(name)
    for line in io.lines(name) do
        local s=line:match('^%[([^%]]+)%]$')
        if s then known[s]=true end
    end
end
inventoryFile("Network/Network.ini")
inventoryFile("Network/AdapterMeasures.inc")
inventoryFile("Network/AdapterMeters.inc")
local function getMeasure(name)
    assert(known[name], "unknown measure "..name)
    local m=measures[name] or {}
    return {GetStringValue=function() return m.s or "" end, GetValue=function() return m.n or 0 end}
end
SKIN={}
function SKIN:GetMeasure(name) return getMeasure(name) end
function SKIN:GetMeter(name)
    assert(known[name],"unknown meter "..name)
    return {GetW=function() return #(opts[name..":Text"] or "")*7 end}
end
function SKIN:GetVariable(name,default) return vars[name] or default end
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
    return table.concat({'IF',tostring(idx),id,alias,model,kind,tostring(primary),
        v4,v6,gw4,gw6,tostring(ping),mac},'\t')
end
local a=record(17,'{A}','Ethernet 2','Ethernet',1,'Long hardware description which needs truncating',
    '192.168.1.20','2001:db8:1234:1234:1234:1234:1234:1234','192.168.1.1','fe80::1%17',1,'02:00:00:00:00:01')
local b=record(19,'{B}','Wi-Fi','WiFi',0,'Wireless','192.168.2.20','','192.168.2.1','',0,'02:00:00:00:00:02')
local function discover(...)
    measures.measureDiscovery={s='NETADV2\n'..table.concat({...},'\n')..'\nEND'}
    OnDiscovery()
    return Update()
end
dofile('@Resources/Layout.lua')
Initialize()
assert(Update()==0 and runs==1,"startup inventory")
RequestDiscovery(true); assert(runs==1,"prevent overlap")
assert(discover(a,b)==2)
assert(opts['Adapter1Title:Text']=='Ethernet 2' and opts['Adapter2Title:Text']=='Wi-Fi')
assert(enabled.Adapter1Traffic and enabled.Adapter2Traffic and enabled.Adapter1Ping and not enabled.Adapter2Ping)
assert(visible.Adapter1HeaderDivider and visible.Adapter1FooterDivider and not visible.Adapter3Background)
assert(opts['Adapter1Model:ToolTipText']~='' and opts['Adapter2Model:ToolTipText']=='')
assert(opts['Adapter1Value2:ToolTipText']=='')
assert(opts['Adapter1Value3:ToolTipText']~='')
assert(tonumber(vars.Adapter2Y)>tonumber(vars.Adapter1Y))
-- Ensure the gateway RTT row is visible, routed to the expected target, and
-- reports actual ping results (including a failed or ineligible probe).
local function gatewayValue(slot)
    for r=1,15 do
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
local all={}
for i=1,9 do all[i]=record(i,'{id'..i..'}','Adapter '..i,'Ethernet',i==1 and 1 or 0,'Model',
    '192.0.2.'..i,'','','',0,'') end
local unpackValues=table.unpack or unpack
assert(discover(unpackValues(all))==8)
assert(opts['meterNotice:Text']=='Showing 8 of 9 interfaces')
assert(visible.Adapter8Background)
assert(discover()==0 and opts['meterNotice:Text']=='No connected matching interfaces')
assert(not visible.Adapter8Background and not enabled.Adapter8Traffic)
print('Network mock checks passed')
