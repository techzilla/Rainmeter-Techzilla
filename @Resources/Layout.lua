-- Rainmeter's embedded Lua: no subprocesses except the separate discovery measure.
-- Compatible with Lua 5.1 syntax.
local MAX_CARDS, MAX_ROWS = 12, 16
local cards, ordered, previous = {}, {}, {}
local busy, lastStart, nextDue, tick, settleUntil = false, -1000, 0, 0, 0
local discoveryInterval, cooldown = 300, 15
local notice = 'Discovering network interfaces...'
local rendered, dirty = {}, true
local bestSignature, changePending = nil, false
local lastPublic4, lastPublic6, lastInternet = '', '', ''
local W, LEFT, RIGHT = 280, 20, 260
local TOP = 119
local icons = { Ethernet='', WiFi='', VPN='', Other='' }
local function trim(s) return (tostring(s or ''):gsub('^%s+',''):gsub('%s+$','')) end
local function getstr(n)
    local m = SKIN:GetMeasure(n); if not m then return '' end
    return trim(m:GetStringValue())
end
local function getnum(n)
    local m = SKIN:GetMeasure(n); if not m then return nil end
    return tonumber(m:GetValue())
end
local function setOption(n,k,v)
    -- The Bang form is supported on Rainmeter 4.5 as well as 5.x.
    SKIN:Bang('!SetOption',n,k,v)
end
local function opt(n,k,v)
    -- Avoid rewriting options (and parsing meter text) when the value is unchanged.
    v=tostring(v or '')
    local key=n..':'..k
    if rendered[key]~=v then setOption(n,k,v); rendered[key]=v; return true end
    return false
end
local function visible(n,yes)
    local key=n..':visible'
    if rendered[key]~=yes then
        SKIN:Bang(yes and '!ShowMeter' or '!HideMeter', n)
        rendered[key]=yes
    end
end
local function update(n) SKIN:Bang('!UpdateMeter',n) end
local function meter(n, text, y, tip)
    opt(n,'Text',text); opt(n,'Y',y); opt(n,'ToolTipText',tip or '')
    visible(n,true); update(n)
end
local function shape(n, x, y, w, h, radius, color)
    opt(n,'X',x); opt(n,'Y',y)
    opt(n,'Shape',string.format('Rectangle 0,0,%d,%d,%d | Fill Color %s | StrokeWidth 0',w,h,radius,color))
    visible(n,true); update(n)
end
local function split(s,sep)
    local t={}
    if s=='' then return t end
    for v in (s..sep):gmatch('(.-)'..sep) do t[#t+1]=v end
    return t
end
local function decode(s)
    return (s:gsub('%%(%x%x)',function(h) return string.char(tonumber(h,16)) end))
end
local function list(s) return split(s or '', ';') end
local function tooltipList(t) return table.concat(t, '\n') end
local function ipShort(ip)
    if #ip <= 21 then return ip end
    return ip:sub(1,12)..'…'..ip:sub(-7)
end
local function validV4(s)
    if not s:match('^%d+%.%d+%.%d+%.%d+$') then return false end
    local count=0
    for p in s:gmatch('%d+') do if tonumber(p)>255 then return false end; count=count+1 end
    return count==4
end
local function validV6(s) return s:find(':',1,true) and s:match('^[0-9A-Fa-f:]+$') end
local function bps(n)
    if not n or n<0 then return '—' end
    if n>=1e9 then return string.format('%.1f GB/s',n/1e9) end
    if n>=1e6 then return string.format('%.1f MB/s',n/1e6) end
    if n>=1e3 then return string.format('%.1f KB/s',n/1e3) end
    return string.format('%.0f B/s',n)
end
local function bits(n)
    if not n or n<=0 then return 'N/A' end
    if n>=1e9 then return string.format('%g Gbps',math.floor(n/1e7+0.5)/100) end
    if n>=1e6 then return string.format('%g Mbps',math.floor(n/1e4+0.5)/100) end
    if n>=1e3 then return string.format('%g Kbps',math.floor(n/10+0.5)/100) end
    return string.format('%g bps',n)
end
local function rtt(n)
    if not n then return '—' end
    if n<0 then return 'Timeout' end
    return string.format('%.0f ms',n)
end
local function signature(prefix)
    return getstr(prefix..'Alias')..'|'..getstr(prefix..'IP')..'|'..getstr(prefix..'Gateway')..'|'..getstr(prefix..'Status')
end

local function parse(raw)
    raw=(raw or ''):gsub('^\239\187\191',''):gsub('\r','')
    local items, seen, header, finished = {}, {}, false, false
    for line in (raw..'\n'):gmatch('(.-)\n') do
        if line=='NETADV1' then header=true
        elseif line=='END' then finished=true
        elseif line:sub(1,3)=='IF\t' and header and not finished then
            local f=split(line,'\t')
            if #f~=15 then return nil,'Malformed adapter inventory' end
            for i=1,#f do f[i]=decode(f[i]) end
            local idx=tonumber(f[2])
            if idx and idx>0 and f[3]~='' and not seen[f[3]] then
                seen[f[3]]=true
                items[#items+1]={index=idx,guid=f[3],alias=f[4],model=f[5],kind=f[6],primary=f[7]=='1',
                    v4=list(f[8]),v6=list(f[9]),allv6=list(f[10]),gw4=list(f[11]),gw6=list(f[12]),
                    ping=f[13]=='1',mac=f[14],dns=list(f[15])}
            end
        elseif line:sub(1,6)=='ERROR\t' then return nil,decode(line:sub(7)) end
    end
    if not header or not finished then return nil,'Incomplete adapter inventory' end
    return items
end

function RequestDiscovery(force)
    if busy then return end
    if not force and tick-lastStart<cooldown then return end
    busy=true; lastStart=tick; changePending=false
    SKIN:Bang('!CommandMeasure','measureDiscovery','Run')
end

local function configure(slot,d)
    local p='C'..slot
    local old=cards[slot]; local changed=not old or old.guid~=d.guid or old.index~=d.index
    local pingChanged=changed or not old or old.ping~=d.ping or (old.gw4[1] or '')~=(d.gw4[1] or '')
    if changed then
        for _,suffix in ipairs({'In','Out'}) do setOption(p..suffix,'Interface',tostring(d.index)) end
        for _,suffix in ipairs({'Alias','IP','Gateway','Status','RxSpeed','TxSpeed'}) do
            setOption(p..suffix,'SysInfoData',tostring(d.index))
        end
        SKIN:Bang('!EnableMeasureGroup','Native'..slot)
        d.ready=tick+6
    else d.ready=old.ready end
    if pingChanged then
        SKIN:Bang('!DisableMeasure',p..'Ping')
        if d.ping and validV4(d.gw4[1] or '') then
            setOption(p..'Ping','DestAddress',d.gw4[1])
            SKIN:Bang('!EnableMeasure',p..'Ping')
            d.pingReady=tick+6
        else d.ping=false; d.pingReady=nil end
    else d.pingReady=old.pingReady end
    cards[slot]=d
end
local function clearSlot(slot)
    SKIN:Bang('!DisableMeasureGroup','Native'..slot)
    SKIN:Bang('!DisableMeasure','C'..slot..'Ping')
    cards[slot]=nil
end

function OnDiscovery()
    busy=false
    local items,err=parse(getstr('measureDiscovery'))
    if not items then
        notice='Discovery failed · click title to retry'
        nextDue=tick+math.min(discoveryInterval,60)
        SKIN:Bang('!Log','NetworkAdvanced: '..tostring(err),'Warning')
        dirty=true; return
    end
    local keep, desired, order={}, {}, {}
    for i=1,math.min(#items,MAX_CARDS) do desired[items[i].guid]=items[i] end
    -- Keep existing slot assignments to avoid resetting bandwidth counters on reordering.
    for i=1,MAX_CARDS do
        if cards[i] and desired[cards[i].guid] then keep[cards[i].guid]=i
        elseif cards[i] then clearSlot(i) end
    end
    for i=1,math.min(#items,MAX_CARDS) do
        local d=items[i]; local slot=keep[d.guid]
        if not slot then
            for j=1,MAX_CARDS do if not cards[j] then slot=j; break end end
        end
        if slot then configure(slot,d); order[#order+1]=slot end
    end
    ordered=order
    notice= #items==0 and 'No connected matching interfaces' or
        (#items>MAX_CARDS and ('Showing '..MAX_CARDS..' of '..#items..' interfaces') or '')
    nextDue=tick+discoveryInterval
    settleUntil=tick+7
    bestSignature=nil; previous={}; dirty=true
end

local function addrow(rows,label,value,tip,live)
    rows[#rows+1]={label=label,value=value,tip=tip or '',live=live}
end
local function rowlist(rows, label, values, limit, tip)
    for i=1,math.min(#values,limit) do
        local value=values[i]
        if i==limit and #values>limit then value=ipShort(value)..' +'..(#values-limit)
        else value=ipShort(value) end
        addrow(rows,label,value,tip)
    end
end
local function makeRows(d)
    local rows={}
    if d.kind=='Ethernet' then addrow(rows,'Link Speed','—','Negotiated Ethernet link speed','speed') end
    rowlist(rows,'IPv4',d.v4,5,'IPv4 addresses:\n'..tooltipList(d.v4))
    rowlist(rows,'IPv6',d.v6,4,'All IPv6 addresses (including link-local and randomized):\n'..tooltipList(d.allv6))
    if #d.v6==0 and #d.allv6>0 then addrow(rows,'IPv6','Link-local / other',tooltipList(d.allv6)) end
    if d.mac~='' then addrow(rows,'MAC',d.mac,'Adapter MAC address') end
    rowlist(rows,'Gateway',d.gw4,1,'IPv4 gateways:\n'..tooltipList(d.gw4))
    rowlist(rows,'Gateway v6',d.gw6,1,'IPv6 gateways:\n'..tooltipList(d.gw6))
    if d.ping then
        addrow(rows,'Gateway RTT','—','Windows selected this adapter for the IPv4 gateway route at discovery; native ICMP is not source-bound.','ping')
    elseif #d.gw4>0 then
        addrow(rows,'Gateway RTT','N/A','Gateway route uses a different interface or cannot be verified. Native ping cannot bind a source interface.')
    elseif #d.gw6>0 then
        addrow(rows,'Gateway RTT','N/A','IPv6-only gateway; this skin probes IPv4 gateways only.')
    end
    return rows
end
local function hideCard(slot)
    local p='C'..slot
    for _,n in ipairs({'BG','Icon','Title','Model','HeadLine','FootLine','UpLabel','DownLabel','UpValue','DownValue'}) do visible(p..n,false) end
    for i=1,MAX_ROWS do visible(p..'Label'..i,false); visible(p..'Value'..i,false) end
end
local function liveValue(d,slot,what)
    local p='C'..slot
    if tick < d.ready then return '—' end
    if what=='speed' then
        local rx,tx=getnum(p..'RxSpeed'),getnum(p..'TxSpeed')
        if rx and tx and rx>0 and tx>0 and rx~=tx then return bits(rx)..' / '..bits(tx) end
        return bits(rx and rx>0 and rx or tx)
    elseif what=='ping' then
        return d.pingReady and tick>=d.pingReady and rtt(getnum(p..'Ping')) or '—'
    elseif what=='up' then return bps(getnum(p..'Out'))
    elseif what=='down' then return bps(getnum(p..'In')) end
    return '—'
end
local function layout()
    -- Card dimensions in logical Rainmeter pixels. Text values are right aligned.
    local active, y={}, TOP
    for _,slot in ipairs(ordered) do
        active[slot]=true
        local d=cards[slot]; local p='C'..slot
        local rows=makeRows(d); d.rows=rows
        local start=y+52; local footer=start+#rows*20+5; local bottom=footer+59
        shape(p..'BG',8,y,W-16,bottom-y,8,'45,46,49,248')
        meter(p..'Icon',icons[d.kind] or icons.Other,y+11,d.kind)
        meter(p..'Title',d.alias,y+9,d.alias)
        local titleTip=d.model..'\nInterface index: '..d.index..'\nGUID: '..d.guid
        if d.primary then titleTip=titleTip..'\nSelected route to internet target' end
        if #d.dns>0 then titleTip=titleTip..'\nDNS:\n'..tooltipList(d.dns) end
        if #d.allv6>0 then titleTip=titleTip..'\nIPv6:\n'..tooltipList(d.allv6) end
        meter(p..'Model',d.model,y+28,titleTip)
        shape(p..'HeadLine',LEFT,y+46,RIGHT-LEFT,1,0,'255,255,255,24')
        for i=1,MAX_ROWS do
            local row=rows[i]
            if row then
                meter(p..'Label'..i,row.label,start+(i-1)*20,row.tip)
                meter(p..'Value'..i,row.live and liveValue(d,slot,row.live) or row.value,start+(i-1)*20,row.tip)
            else visible(p..'Label'..i,false); visible(p..'Value'..i,false) end
        end
        shape(p..'FootLine',LEFT,footer,RIGHT-LEFT,1,0,'255,255,255,24')
        meter(p..'UpLabel','↑  Upload',footer+7,'Traffic leaving this interface, including LAN and WAN')
        meter(p..'DownLabel','↓  Download',footer+7,'Traffic entering this interface, including LAN and WAN')
        meter(p..'UpValue',liveValue(d,slot,'up'),footer+24,'Bytes per second, decimal SI units')
        meter(p..'DownValue',liveValue(d,slot,'down'),footer+24,'Bytes per second, decimal SI units')
        y=bottom+8
    end
    for i=1,MAX_CARDS do if not active[i] then hideCard(i) end end
    if notice~='' then
        meter('meterNotice',notice,y+2,'Click NETWORK to refresh adapter discovery manually.')
        y=y+25
    else visible('meterNotice',false) end
    shape('meterBackground',0,0,W,y+2,9,'33,33,35,245')
    dirty=false
end
local function liveMeters()
    for _,slot in ipairs(ordered) do
        local d=cards[slot]; local p='C'..slot
        for i,row in ipairs(d.rows or {}) do
            if row.live then local n=p..'Value'..i
                if opt(n,'Text',liveValue(d,slot,row.live)) then update(n) end
            end
        end
        for _,x in ipairs({{'UpValue','up'},{'DownValue','down'}}) do
            local n=p..x[1]; if opt(n,'Text',liveValue(d,slot,x[2])) then update(n) end
        end
    end
end
local function publicMeters()
    local v4=getstr('measurePublicIPv4'); if not validV4(v4) then v4='N/A' end
    local v6=getstr('measurePublicIPv6'); if not validV6(v6) then v6='N/A' end
    local latency=tick<6 and '—' or rtt(getnum('measureInternetPing'))
    if v4~=lastPublic4 then opt('meterPublic4','Text',v4); opt('meterPublic4','ToolTipText','Observed public IPv4: '..v4); update('meterPublic4'); lastPublic4=v4 end
    if v6~=lastPublic6 then opt('meterPublic6','Text',ipShort(v6)); opt('meterPublic6','ToolTipText','Observed public IPv6: '..v6); update('meterPublic6'); lastPublic6=v6 end
    if latency~=lastInternet then opt('meterInternet','Text',latency); update('meterInternet'); lastInternet=latency end
end

function Initialize()
    discoveryInterval=math.max(60,tonumber(SKIN:GetVariable('DiscoverySeconds','300')) or 300)
    cooldown=math.max(10,tonumber(SKIN:GetVariable('ChangeCooldownSeconds','15')) or 15)
end
function Update()
    tick=tick+1
    -- Stability window prevents freshly enabled measures triggering a discovery loop.
    if tick>=settleUntil and tick%5==0 then
        local sig=signature('Best')
        if bestSignature and sig~=bestSignature then changePending=true end
        bestSignature=sig
        for _,slot in ipairs(ordered) do
            local s=signature('C'..slot)
            if previous[slot] and previous[slot]~=s then changePending=true end
            previous[slot]=s
        end
    end
    if not busy and (tick>=nextDue or changePending) then RequestDiscovery(false) end
    publicMeters()
    if dirty then layout() else liveMeters() end
    return #ordered
end
