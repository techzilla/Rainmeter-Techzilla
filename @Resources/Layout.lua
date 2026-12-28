-- NetworkAdvanced state controller. Lua 5.1-compatible.
-- INI owns style, geometry formulas, meters, groups and native measure bindings.
local MAX_ADAPTERS, MAX_ROWS = 8, 15
local cards, ordered, options, visibility, previous = {}, {}, {}, {}, {}
local busy, lastStart, nextDue, tick, settleUntil = false, -1000, 0, 0, 0
local interval, cooldown = 300, 15
local dirty, stale, changePending = true, false, false
local notice, bestSignature, lastError = 'Discovering interfaces...', nil, nil
local failedPublic = {}
local icons = {Ethernet='', WiFi='', VPN='', Other=''}
local dims = {}
local function trim(s) return (tostring(s or ''):gsub('^%s+',''):gsub('%s+$','')) end
local function str(name)
    local m=SKIN:GetMeasure(name); return m and trim(m:GetStringValue()) or ''
end
local function num(name)
    local m=SKIN:GetMeasure(name); return m and tonumber(m:GetValue()) or nil
end
local function variable(name, value)
    local key='var:'..name
    value=tostring(value)
    if options[key]~=value then
        SKIN:Bang('!SetVariable',name,value); options[key]=value
    end
end
local function opt(name,key,value)
    local id=name..':'..key
    value=tostring(value or '')
    if options[id]~=value then
        SKIN:Bang('!SetOption',name,key,value); options[id]=value; return true
    end
    return false
end
local function show(name, yes)
    if visibility[name]~=yes then
        opt(name,'Hidden',yes and '0' or '1')
        SKIN:Bang(yes and '!ShowMeter' or '!HideMeter',name)
        visibility[name]=yes
    end
end
local function update(name) SKIN:Bang('!UpdateMeter',name) end
local function prefix(slot) return 'Adapter'..slot end

-- Ask a hidden, unbounded meter using the same font for the actual text width.
-- The visible meter performs ellipsis clipping. Only clipped text gets a tooltip.
local function text(name,value,role,width)
    value=tostring(value or '')
    local full=value
    local cache='fit:'..name
    local cacheValue=value..'\0'..tostring(role)..':'..tostring(width)
    if options[cache]==cacheValue then return end
    options[cache]=cacheValue
    local tip=''
    if role then
        local probe='probe'..role
        opt(probe,'Text',value); update(probe)
        local m=SKIN:GetMeter(probe)
        local w=m and m:GetW() or 0
        if w>width then tip=full
        elseif w<=0 and #value>22 then
            -- Fallback if the hidden probe has not yet acquired dimensions.
            -- Deliberately shorten only on UTF-8 character boundaries.
            local chars={}
            for ch in value:gmatch('[%z\1-\127\194-\244][\128-\191]*') do chars[#chars+1]=ch end
            if #chars>20 then
                value=table.concat(chars,'',1,17)..'…'..table.concat(chars,'',#chars-3,#chars)
                tip=full
            end
        end
    end
    opt(name,'Text',value); opt(name,'ToolTipText',tip); update(name)
end
local function split(s,sep)
    local t={}
    if s=='' then return t end
    for v in (s..sep):gmatch('(.-)'..sep) do t[#t+1]=v end
    return t
end
local function decode(s) return (s:gsub('%%(%x%x)',function(h) return string.char(tonumber(h,16)) end)) end
local function list(s) return split(s or '', ';') end
local function validV4(s)
    if not s:match('^%d+%.%d+%.%d+%.%d+$') then return false end
    for p in s:gmatch('%d+') do if tonumber(p)>255 then return false end end
    return true
end
local function validV6(s) return s:find(':',1,true) and s:match('^[0-9A-Fa-f:]+$') end
local function bits(n)
    if not n or n<=0 then return 'N/A' end
    if n>=1e9 then return string.format('%g Gbps',math.floor(n/1e7+0.5)/100) end
    if n>=1e6 then return string.format('%g Mbps',math.floor(n/1e4+0.5)/100) end
    if n>=1e3 then return string.format('%g Kbps',math.floor(n/10+0.5)/100) end
    return string.format('%g bps',n)
end
local function rtt(n)
    if not n then return 'N/A' end
    if n<0 then return 'Timeout' end
    return string.format('%.0f ms',n)
end
local function signature(p)
    return str(p..'Alias')..'|'..str(p..'IP')..'|'..str(p..'Gateway')..'|'..str(p..'Status')
end
local function parse(raw)
    raw=(raw or ''):gsub('^\239\187\191',''):gsub('\r','')
    local items, seen, indexes, header, finished = {}, {}, {}, false, false
    for line in (raw..'\n'):gmatch('(.-)\n') do
        if line=='' then -- tolerate blank boundary lines
        elseif line=='NETADV2' and not header and not finished then header=true
        elseif line=='END' and header and not finished then finished=true
        elseif line:sub(1,6)=='ERROR\t' then return nil,'Discovery helper reported an error'
        elseif line:sub(1,3)=='IF\t' and header and not finished then
            local f=split(line,'\t')
            if #f~=13 then return nil,'Malformed inventory record' end
            for i=1,#f do f[i]=decode(f[i]) end
            local idx=tonumber(f[2]); local guid=f[3]:lower()
            if not idx or idx<=0 or idx%1~=0 or guid=='' or f[4]=='' or
                seen[guid] or indexes[idx] or not icons[f[6]] or
                (f[7]~='0' and f[7]~='1') or (f[12]~='0' and f[12]~='1') then
                return nil,'Invalid or duplicate inventory record'
            end
            seen[guid], indexes[idx] = true,true
            items[#items+1]={index=idx,guid=guid,alias=f[4],model=f[5],kind=f[6],primary=f[7]=='1',
                v4=list(f[8]),v6=list(f[9]),gw4=list(f[10]),gw6=list(f[11]),
                eligible=f[12]=='1',mac=f[13]}
        else return nil,'Unexpected inventory output' end
    end
    if not header or not finished then return nil,'Incomplete adapter inventory' end
    return items
end
function RequestDiscovery(force)
    if busy or (not force and tick-lastStart<cooldown) then return end
    busy=true; lastStart=tick; changePending=false
    SKIN:Bang('!CommandMeasure','measureDiscovery','Run')
end
local function stopPing(slot,d)
    SKIN:Bang('!DisableMeasure',prefix(slot)..'Ping')
    d.pingActive=false; d.pingReady=nil
end
local function invalidate()
    if not stale then
        for _,slot in ipairs(ordered) do
            local d=cards[slot]
            stopPing(slot,d)
            SKIN:Bang('!DisableMeasureGroup',prefix(slot)..'Traffic')
            d.trafficActive=false
        end
    end
    stale=true; dirty=true
end
local function configure(slot,d)
    local p=prefix(slot)
    local old=cards[slot]
    local changed=not old or old.guid~=d.guid or old.index~=d.index
    if changed then
        SKIN:Bang('!DisableMeasureGroup',p..'Traffic')
        SKIN:Bang('!DisableMeasureGroup',p..'State')
        for _,n in ipairs({'In','Out'}) do opt(p..n,'Interface',d.index) end
        for _,n in ipairs({'Alias','IP','Gateway','Status','RxSpeed','TxSpeed'}) do
            opt(p..n,'SysInfoData',d.index)
        end
        SKIN:Bang('!EnableMeasureGroup',p..'State')
        d.ready=tick+6
    else d.ready=old.ready end
    if changed or not old.trafficActive then
        SKIN:Bang('!EnableMeasureGroup',p..'Traffic')
        d.trafficReady=tick+2
    else d.trafficReady=old.trafficReady end
    d.trafficActive=true
    local target=d.gw4[1] or ''
    d.eligible=d.eligible and validV4(target)
    if d.eligible then
        if changed or not old.pingActive or (old.gw4[1] or '')~=target then
            SKIN:Bang('!DisableMeasure',p..'Ping')
            opt(p..'Ping','DestAddress',target)
            SKIN:Bang('!EnableMeasure',p..'Ping')
            d.pingReady=tick+6
        else d.pingReady=old.pingReady end
        d.pingActive=true
    else stopPing(slot,d) end
    cards[slot]=d
end
local function clearSlot(slot)
    local p=prefix(slot)
    SKIN:Bang('!DisableMeasureGroup',p..'Traffic')
    SKIN:Bang('!DisableMeasureGroup',p..'State')
    SKIN:Bang('!DisableMeasure',p..'Ping')
    cards[slot]=nil
end
function OnDiscovery()
    busy=false
    local items,err=parse(str('measureDiscovery'))
    if not items then
        invalidate()
        notice=#ordered>0 and 'Adapter inventory stale' or 'Interface discovery failed'
        nextDue=tick+math.min(interval,60)
        if lastError~=err then SKIN:Bang('!Log','NetworkAdvanced: '..err,'Warning'); lastError=err end
        return
    end
    local keep,desired,order={},{},{}
    for i=1,math.min(#items,MAX_ADAPTERS) do desired[items[i].guid]=true end
    for i=1,MAX_ADAPTERS do
        if cards[i] and desired[cards[i].guid] then keep[cards[i].guid]=i
        elseif cards[i] then clearSlot(i) end
    end
    for i=1,math.min(#items,MAX_ADAPTERS) do
        local d=items[i]; local slot=keep[d.guid]
        if not slot then
            for j=1,MAX_ADAPTERS do if not cards[j] then slot=j; break end end
        end
        configure(slot,d); order[#order+1]=slot
    end
    ordered=order
    notice=#items==0 and 'No connected matching interfaces' or
        (#items>MAX_ADAPTERS and ('Showing '..MAX_ADAPTERS..' of '..#items..' interfaces') or '')
    lastError=nil; stale=false; nextDue=tick+interval
    settleUntil=tick+7; bestSignature=nil; previous={}; dirty=true
end

local function add(rows,label,value,role,live)
    rows[#rows+1]={label=label,value=value or 'N/A',role=role,live=live}
end
local function addresses(rows,label,values,limit,role)
    for i=1,math.min(#values,limit) do add(rows,label,values[i],role) end
    return math.max(0,#values-limit)
end
local function makeRows(d)
    local rows,extra={},0
    if d.kind=='Ethernet' then add(rows,'Link Speed','N/A',nil,'speed') end
    extra=extra+addresses(rows,'IPv4',d.v4,5,nil)
    extra=extra+addresses(rows,'IPv6',d.v6,4,'Value')
    if d.mac~='' then add(rows,'MAC',d.mac) end
    extra=extra+addresses(rows,'Gateway',d.gw4,1,nil)
    extra=extra+addresses(rows,'Gateway v6',d.gw6,1,'Value')
    if #d.gw4>0 or #d.gw6>0 then add(rows,'Gateway RTT','N/A',nil,'ping') end
    if extra>0 then add(rows,'More addresses','+'..extra) end
    if #rows==0 then add(rows,'Properties','N/A') end
    return rows
end
local function liveValue(d,slot,kind)
    if stale or tick<d.ready then return 'N/A' end
    local p=prefix(slot)
    if kind=='speed' then
        local rx,tx=num(p..'RxSpeed'),num(p..'TxSpeed')
        if rx and tx and rx>0 and tx>0 and rx~=tx then
            -- Compact RX/TX pair; labels make the two directions explicit.
            return bits(rx)..' / '..bits(tx)
        end
        return bits(rx and rx>0 and rx or tx)
    elseif kind=='ping' then
        return d.pingActive and d.pingReady and tick>=d.pingReady and rtt(num(p..'Ping')) or 'N/A'
    end
    return 'N/A'
end
local function hideCard(slot)
    local p=prefix(slot)
    for _,n in ipairs({'Background','Icon','Title','Model','HeaderDivider','FooterDivider','UpLabel','DownLabel','UpValue','DownValue'}) do
        show(p..n,false)
    end
    for r=1,MAX_ROWS do show(p..'Label'..r,false); show(p..'Value'..r,false) end
    opt(p..'UpValue','UpdateDivider','-1'); opt(p..'DownValue','UpdateDivider','-1')
end
local function footer(slot,d)
    local p=prefix(slot)
    local ready=not stale and d.trafficActive and tick>=d.trafficReady
    for _,n in ipairs({'UpValue','DownValue'}) do
        opt(p..n,'UpdateDivider',ready and '1' or '-1')
        if opt(p..n,'Text',ready and '%1B/s' or 'N/A') then update(p..n) end
    end
end
local function layout()
    local y=dims.top
    local active={}
    for _,slot in ipairs(ordered) do
        active[slot]=true
        local d,p=cards[slot],prefix(slot)
        local rows=makeRows(d); d.rows=rows
        variable(p..'Y',y); variable(p..'Rows',#rows)
        for _,n in ipairs({'Background','Icon','Title','Model','HeaderDivider','FooterDivider','UpLabel','DownLabel','UpValue','DownValue'}) do
            show(p..n,true)
        end
        text(p..'Icon',icons[d.kind] or icons.Other)
        text(p..'Title',d.alias,'Title',dims.titleWidth)
        text(p..'Model',d.model,'Secondary',dims.titleWidth)
        for r=1,MAX_ROWS do
            local row=rows[r]
            show(p..'Label'..r,row~=nil); show(p..'Value'..r,row~=nil)
            if row then
                local label=row.label
                if row.live=='speed' and not stale and tick>=d.ready then
                    local rx,tx=num(p..'RxSpeed'),num(p..'TxSpeed')
                    if rx and tx and rx>0 and tx>0 and rx~=tx then label='Link RX / TX' end
                end
                text(p..'Label'..r,label)
                text(p..'Value'..r,row.live and liveValue(d,slot,row.live) or row.value,row.live=='speed' and 'Value' or row.role,dims.valueWidth)
            end
        end
        footer(slot,d)
        SKIN:Bang('!UpdateMeterGroup',p..'Card')
        y=y+dims.cardFixed+#rows*dims.row+dims.gap
    end
    for i=1,MAX_ADAPTERS do if not active[i] then hideCard(i) end end
    if notice~='' then
        variable('NoticeY',y); show('meterNotice',true); text('meterNotice',notice)
        update('meterNotice'); y=y+dims.row+dims.padding
    else show('meterNotice',false); y=y+dims.padding-dims.gap end
    variable('PanelHeight',y); update('meterPanel')
    dirty=false
end
local function liveMeters()
    for _,slot in ipairs(ordered) do
        local d,p=cards[slot],prefix(slot)
        for r,row in ipairs(d.rows or {}) do
            if row.live then
                local label=row.label
                if row.live=='speed' and not stale and tick>=d.ready then
                    local rx,tx=num(p..'RxSpeed'),num(p..'TxSpeed')
                    if rx and tx and rx>0 and tx>0 and rx~=tx then label='Link RX / TX' end
                end
                text(p..'Label'..r,label)
                text(p..'Value'..r,liveValue(d,slot,row.live),row.live=='speed' and 'Value' or nil,dims.valueWidth)
            end
        end
        footer(slot,d)
    end
end
function PublicFailed(family) failedPublic[family]=true end
function PublicReady(family) failedPublic[family]=false end
local function publicMeters()
    local v4=str('measurePublicIPv4'); if failedPublic[4] or not validV4(v4) then v4='N/A' end
    local v6=str('measurePublicIPv6'); if failedPublic[6] or not validV6(v6) then v6='N/A' end
    text('meterPublic4',v4)
    text('meterPublic6',v6,'Value',dims.globalWidth)
    text('meterInternet',tick<6 and 'N/A' or rtt(num('measureInternetPing')))
end
function Initialize()
    local function token(n,default) return tonumber(SKIN:GetVariable(n,tostring(default))) or default end
    interval=math.max(60,token('DiscoverySeconds',300))
    cooldown=math.max(10,token('ChangeCooldownSeconds',15))
    local width=token('PanelWidthCard',280)
    local content=width-2*(token('CardInset',8)+token('CardPadding',12))
    dims.padding=token('PanelPadding',10)
    dims.row=token('RowHeight',20)
    dims.gap=token('CardGap',8)
    dims.top=token('PanelBodyY',40)+3*dims.row+dims.gap
    dims.titleWidth=content-token('CardIconWidth',22)
    dims.valueWidth=content-token('CardLabelWidth',92)-token('RowColumnGap',6)
    dims.globalWidth=width-2*dims.padding-token('CompactLabelWidth',106)-token('RowColumnGap',6)
    dims.cardFixed=token('CardHeaderHeight',46)+2*token('DividerThickness',1)
        +3*token('DividerGap',6)+token('CardFooterHeight',42)
end
function Update()
    tick=tick+1
    if tick>=settleUntil and tick%5==0 then
        local sig=signature('Best')
        local changed=bestSignature and sig~=bestSignature
        bestSignature=sig
        for _,slot in ipairs(ordered) do
            local s=signature(prefix(slot))
            if previous[slot] and previous[slot]~=s then changed=true end
            previous[slot]=s
        end
        if changed then
            invalidate(); notice='Refreshing changed interfaces...'; changePending=true
        end
    end
    if not busy and (tick>=nextDue or changePending) then RequestDiscovery(false) end
    publicMeters()
    if dirty then layout() else liveMeters() end
    return #ordered
end
