--!strict
local ui = require("ui")
local base = require("./base")
local act = require("./actions")
local icon = require("./icons").Icon
local surface = require("./surfaces")
local detail = require("./detail")
local F = {}

function F.Statistic(p:any):ui.Node
    local header:any={id=p.id,gap=5,style={width=p.width},base.text(p.title,13,510,"$muted")}
    local line:any={gap=7,style={align_items="center"},
        base.text(ui.binding(function() return tostring(base.read(p.value)) end),29,620)}
    if p.unit then table.insert(line,base.text(p.unit,14,520,"$muted")) end
    table.insert(header,ui.Row(line))
    if p.delta~=nil then
        table.insert(header,ui.binding(function()
            local d:number=base.read(p.delta)
            local sign=if d>0 then "+" else ""
            return ui.Row{gap=7,style={align_items="center"},
                surface.Badge{tone=if d>0 then "success" elseif d<0 then "danger" else "neutral",
                    text=sign..tostring(d)..(p.deltaUnit or "%")},
                base.text(p.caption or "较上期",12,470,"$muted")}
        end))
    end
    return ui.Column(header)
end

local function ratio(p:any):number
    local min:number,max:number = p.min or 0,p.max or 100
    assert(max>min,"prisme: max must be greater than min")
    local value:number=base.read(p.value)
    assert(math.abs(value)<math.huge,"prisme: expected a finite value")
    return math.clamp((value-min)/(max-min),0,1)
end

function F.Meter(p:any):ui.Node
    local n:number = p.segments or 12
    local w:number = p.width or 220
    assert(n>=1 and n<=60 and n%1==0 and w>=n*4,"prisme.Meter requires 1–60 segments and at least 4 units each")
    local pills:any={gap=3,style={width=w}}
    for i=1,n do
        table.insert(pills,ui.Div{style={width=(w-3*(n-1))/n,height=p.height or 13,border_radius=2,
            background=ui.binding(function()
                local level = ratio(p)
                if i>math.round(level*n) then return "$border" end
                if p.warningAt and base.read(p.value)>=p.warningAt then
                    return if ui.tokens().mode=="dark" then "#FFB488" else "#A94D0F"
                end
                return base.read(p.color) or "$accent"
            end)}})
    end
    local value = ui.binding(function() return math.round(100*ratio(p)).."%" end)
    return ui.Column{id=p.id,gap=9,style={width=w},
        ui.Row{style={width=w,align_items="center"},base.text(p.label,14,540),ui.Spacer(),
            base.text(value,14,610)},ui.Row(pills)}
end

function F.ProgressRing(p:any):ui.Node
    local size:number = p.size or 88
    local line:number = p.stroke or 6
    assert(size>=42 and line>0 and line<size/3,"prisme.ProgressRing requires size >= 42 and stroke < size/3")
    local c,r = size/2,(size-line)/2-1
    return base.dynamic(p.id,size,function()
        local v=ratio(p)
        local percent=math.round(v*100).."%"
        local shapes:any={label=base.read(p.label).." "..percent,style={width=size,height=size},
            ui.Circle{x=c,y=c,radius=r,stroke=base.paint("$border"),stroke_width=line}}
        if v>0 then
            local points={{c,c-r}}
            local steps=math.max(2,math.ceil(56*v))
            for i=1,steps do
                local a=i/steps*2*math.pi*v
                table.insert(points,{c+r*math.sin(a),c-r*math.cos(a)})
            end
            local ink = base.paint(p.color or "$accent")
            table.insert(shapes,ui.Path{points=points,stroke=ink,stroke_width=line,closed=false})
            for _,index in ipairs({1,#points}) do
                table.insert(shapes,ui.Circle{x=points[index][1],y=points[index][2],radius=line/2,fill=ink})
            end
        end
        return ui.Row{style={width=size,height=size,align_items="center",justify_content="center"},
            ui.Canvas(shapes),ui.Row{style={position="absolute",top=0,left=0,width=size,height=size,
                align_items="center",justify_content="center"},
                base.text(percent,math.clamp(size*0.21,11,24),610)}}
    end)
end

function F.Timeline(p:any):ui.Node
    local w:number = p.width or 260
    local column:any={id=p.id,style={width=w}}
    for i,event in ipairs(p.items :: {any}) do
        local ink=ui.binding(function() return if base.read(event.current) then "$accent" else "$muted" end)
        local pin:any={gap=3,style={width=14,align_items="center"},
            ui.Div{style={height=2}},ui.Div{style={width=9,height=9,border_radius=5,background=ink}}}
        if i<#p.items then table.insert(pin,ui.Div{style={width=1,height=if event.detail then 30 else 15,background="$border"}}) end
        local labels:any={gap=3,style={width=w-85},base.text(event.title,14,550)}
        if event.detail then table.insert(labels,base.text(event.detail,12,460,"$muted")) end
        table.insert(column,ui.Row{gap=9,style={width=w,align_items="start"},
            base.text(event.time,13,500,ink,{width=50}),ui.Column(pin),ui.Column(labels)})
    end
    return ui.Column(column)
end

function F.DescriptionList(p:any):ui.Node
    local w:number,term:number = p.width or 260,p.labelWidth or 76
    assert(term>0 and term<w-12,"prisme.DescriptionList requires room for both columns")
    local list:any={id=p.id,style={width=w},gap=10}
    for i,it in ipairs(p.items :: {any}) do
        if i>1 and p.dividers~=false then table.insert(list,surface.Rule{length=w}) end
        table.insert(list,ui.Row{gap=12,style={width=w,align_items="start"},
            base.text(it.label,13,470,"$muted",{width=term}),base.text(it.value,14,540,"$text",{width=w-term-12})})
    end
    return ui.Column(list)
end

function F.Toast(p:any):ui.Node
    local open:ui.State<boolean> = assert(p.open,"prisme.Toast requires a writable open state")
    local w:number=p.width or 260
    local function close()
        open:set(false)
        local dismiss:(()->())?=p.onDismiss
        if dismiss then dismiss() end
    end
    local style={width=w,padding=0,align_items="center",background="$text",border_radius=10}
    local line:any={gap=8,style=style,ui.Div{style={width=4}},icon{name=p.icon or "done",size=17,color="$background"},
        base.text(p.text,14,540,"$background"),ui.Spacer()}
    local callback:(()->())?=p.onAction
    if callback then
        table.insert(line,act.Button{id=base.id(p,"action"),text=assert(p.actionLabel,"prisme.Toast needs actionLabel"),
            variant="ink",size="sm",height=44,onClick=function()
                close()
                callback()
            end})
    end
    table.insert(line,act.IconButton{id=base.id(p,"close"),icon="close",label=p.closeLabel or "关闭通知",
        height=44,variant="ink",onClick=close})
    local toast=ui.Row(line)
    return base.dynamic(p.id,w,function() return if open:get() then toast else ui.Div{style={height=0}} end)
end

-- Accept the public query.result protocol directly. Reading a snapshot never
-- starts a request or changes ownership of the caller's query.
function F.QueryState(p:any):ui.Node
    local render:(any)->ui.Node = assert(p.render,"prisme.QueryState requires a success renderer")
    local retry:(()->())? = p.retry
    local w:number = p.width or 260
    return base.dynamic(p.id,w,function()
        local result = base.read(p.result)
        local status = result.status
        if status=="success" then return render(result.data) end
        if status=="loading" then
            return ui.Row{gap=10,style={align_items="center"},
                detail.Spinner{id=base.id(p,"loading")},base.text(p.loading or "正在加载",14,490,"$muted")}
        end
        assert(status=="idle" or status=="cancelled" or status=="error","prisme.QueryState: unknown status")
        local failed=status=="error"
        local rows:any={gap=9,style={width=w,align_items="center"},
            base.text(if failed then result.error or "加载失败"
                elseif status=="cancelled" then p.cancelled or "已取消" else p.idle or "等待加载",14,530,
                if failed then base.adaptive("#AC1B32","#FFA5B2") else "$muted",{width=w})}
        if retry then
            table.insert(rows,act.Button{id=base.id(p,"retry"),text=p.retryLabel or (if status=="idle" then "加载" else "重试"),
                icon="reset",height=44,variant="soft",onClick=retry})
        end
        return ui.Column(rows)
    end)
end

return table.freeze(F)
