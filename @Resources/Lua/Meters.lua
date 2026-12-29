-- ASCII source, loaded through Lua 5.1 dofile, not Rainmeter's ScriptFile decoder.
-- All state is local to this instance of the calling skin.
local M={}
function M.new(skin)
    local self,options,visibility={},{},{}
    function self.setting(name)
        local value=skin:GetVariable(name)
        assert(value~=nil,'Missing INI variable '..name)
        return value
    end
    function self.number(name)
        local value=self.setting(name)
        local n=tonumber(value) or skin:ParseFormula(skin:ReplaceVariables(value))
        assert(n~=nil,'Invalid numeric INI variable '..name)
        return n
    end
    function self.str(name)
        local m=skin:GetMeasure(name)
        return m and (tostring(m:GetStringValue() or ''):gsub('^%s+',''):gsub('%s+$','')) or ''
    end
    function self.num(name)
        local m=skin:GetMeasure(name); return m and tonumber(m:GetValue()) or nil
    end
    function self.variable(name,value)
        local key='var:'..name; value=tostring(value)
        if options[key]~=value then
            skin:Bang('!SetVariable',name,value); options[key]=value
        end
    end
    function self.opt(name,key,value)
        local id=name..':'..key; value=tostring(value or '')
        if options[id]~=value then
            skin:Bang('!SetOption',name,key,value); options[id]=value; return true
        end
        return false
    end
    function self.show(name,yes)
        if visibility[name]~=yes then
            self.opt(name,'Hidden',yes and '0' or '1')
            skin:Bang(yes and '!ShowMeter' or '!HideMeter',name)
            visibility[name]=yes
        end
    end
    function self.update(name) skin:Bang('!UpdateMeter',name) end
    function self.textWidth(value,role)
        local probe='probe'..role
        self.opt(probe,'Text',value); self.update(probe)
        local m=skin:GetMeter(probe)
        return m and m:GetW() or 0
    end
    function self.text(name,value,role,width)
        value=tostring(value or '')
        local full=value
        local cache='fit:'..name
        local cacheValue=value..'\0'..tostring(role)..':'..tostring(width)
        if options[cache]==cacheValue then return end
        options[cache]=cacheValue
        local tip=''
        if role then
            local w=self.textWidth(value,role)
            if w>width then tip=full
            elseif w<=0 then
                -- When the probe is unavailable, estimate conservatively from the configured font.
                local chars={}
                for ch in value:gmatch('[%z\1-\127\194-\244][\128-\191]*') do chars[#chars+1]=ch end
                local font=role=='Secondary' and self.number('FontSizeSmall') or self.number('FontSizeBody')
                local limit=math.max(4,math.floor(width/(font*4/3)))
                if #chars>limit then
                    value=table.concat(chars,'',1,limit-1)..'\226\128\166'
                    tip=full
                end
            end
        end
        self.opt(name,'Text',value); self.opt(name,'ToolTipText',tip); self.update(name)
    end
    return self
end
return M
