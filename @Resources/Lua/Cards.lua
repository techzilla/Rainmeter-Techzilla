-- Generic bounded slot allocation. Identity and presentation belong to the caller.
local M={}
function M.assign(slots,items,capacity,key,clear,configure)
    local wanted,keep,order={},{},{}
    for i=1,math.min(#items,capacity) do wanted[key(items[i])]=true end
    for slot=1,capacity do
        local old=slots[slot]
        if old and wanted[key(old)] then keep[key(old)]=slot
        elseif old then clear(slot); slots[slot]=nil end
    end
    for i=1,math.min(#items,capacity) do
        local item=items[i]
        local slot=keep[key(item)]
        if not slot then
            for j=1,capacity do if not slots[j] then slot=j; break end end
        end
        assert(slot,'No available declared card slot')
        configure(slot,item)
        slots[slot]=item
        order[#order+1]=slot
    end
    return order
end
function M.geometry(number)
    return {
        padding=number('PanelPadding'), row=number('RowHeight'),
        gap=number('CardGap'), groupGap=number('GroupGap'),
        cardContent=number('CardContentWidth'), titleWidth=number('CardTitleWidth'),
        valueWidth=number('CardValueWidth'), globalContent=number('GlobalContentWidth'),
        globalWidth=number('GlobalValueWidth'), cardFixed=number('CardFixedHeight'),
        cardNoFooter=number('CardNoFooterHeight')
    }
end
return M
