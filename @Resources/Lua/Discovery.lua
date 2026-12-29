-- Generic asynchronous scheduling; nominal elapsed seconds, not callback count.
local M={}
function M.new(interval,cooldown,retry,run)
    local busy,lastStart,nextDue=false,-math.huge,0
    local p={}
    function p.request(now,force)
        if busy or (not force and now-lastStart<cooldown) then return false end
        busy=true; lastStart=now
        run()
        return true
    end
    function p.complete(now,ok)
        busy=false
        nextDue=now+(ok and interval or math.min(interval,retry))
    end
    function p.due(now) return not busy and now>=nextDue end
    return p
end
function M.split(s,sep)
    local t={}
    local start=1
    while true do
        local i,j=s:find(sep,start,true)
        if not i then t[#t+1]=s:sub(start); return t end
        t[#t+1]=s:sub(start,i-1); start=j+1
    end
end
function M.decode(s)
    return (s:gsub('%%(%x%x)',function(h) return string.char(tonumber(h,16)) end))
end
return M
