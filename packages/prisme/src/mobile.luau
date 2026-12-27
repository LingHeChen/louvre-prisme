--!strict
-- Touch-first components. Geometry and navigation state are caller-owned;
-- all actions are also focusable with a keyboard on the desktop host.
local ui = require("ui")
local base = require("./base")
local act = require("./actions")
local icon = require("./icons").Icon
local M = {}

local function tint(enabled:any,yes:any,no:any):any
    return ui.binding(function() return if base.read(enabled) then yes else no end)
end

local function center(width:number,height:number,child:ui.Node):ui.Node
    return ui.Row{style={width=width,height=height,align_items="center",justify_content="center"},child}
end

function M.NavigationBar(p:any):ui.Node
    local w:number = p.width or 320
    assert(p.title and w>=132,"prisme.NavigationBar needs a title and room for both actions")
    local left = if p.onBack then act.IconButton{id=base.id(p,"back"),icon="previous",
        label=p.backLabel or "返回",onClick=p.onBack,height=44,iconSize=21,variant="quiet",style={color="$accent"}}
        else ui.Div{style={width=44}}
    local right = if p.onAction then act.IconButton{id=base.id(p,"action"),icon=p.icon or "menu",
        label=assert(p.actionLabel,"prisme.NavigationBar requires actionLabel"),onClick=p.onAction,
        height=44,iconSize=20,variant="quiet",style={color="$accent"}} else ui.Div{style={width=44}}
    return ui.Row{id=p.id :: string,style={width=w,height=48,align_items="center",background="$surface"},
        left,center(w-88,48,base.text(p.title,17,610)),right}
end

function M.TabBar(p:any):ui.Node
    base.requireModel(p,"TabBar")
    base.items(p)
    local w:number = p.width or 320
    local n = #p.items
    assert(n>=2 and n<=5 and w>=44*n,"prisme.TabBar expects 2–5 items with at least 44 units each")
    local row:any = {id=p.id,style={width=w,background="$surface",align_items="center"}}
    for _,it in ipairs(p.items :: {any}) do
        local key = it.key
        assert(it.text and it.icon,"prisme.TabBar needs text and an icon")
        local checked = ui.binding(function() return p.model:get()==key end)
        local color = tint(checked,"$accent","$muted")
        local tab:any = {id=base.id(p,key),label=it.label or it.text,shortcut=it.shortcut,
            checked=checked,disabled=base.blocked(p,it),onClick=function() base.set(p,key) end,
            style={width=w/n,height=58,padding=0,border_radius=9,flex_direction="column",
                align_items="center",justify_content="center",gap=3,focus_color="$focus",
                background=tint(checked,"$soft","$surface"),hover_background="$soft",active_background="$border"},
            icon{name=it.icon,size=20,color=color},base.text(it.text,12,tint(checked,640,490),color)}
        table.insert(row,ui.Tab(tab))
    end
    return ui.Row(row)
end

-- One hit area per row. There are no buttons inside other buttons.
function M.ListRow(p:any):ui.Node
    local w:number = p.width or 320
    assert(p.title and w>=100,"prisme.ListRow requires a title and width >= 100")
    local active = p.selected
    local ink = tint(active,"$accent","$text")
    local contents:any = {id=p.id,label=p.label or p.title,
        style={width=w,height=if p.subtitle then 64 else 50,padding=0,border_radius=8,
            flex_direction="row",align_items="center",gap=9,focus_color="$focus",
            background=tint(active,"$soft","$surface"),hover_background="$soft",active_background="$border"},
        ui.Div{style={width=2}}}
    if p.icon then table.insert(contents,icon{name=p.icon,size=20,color="$accent"}) end
    local lines:any={gap=2,style={grow=true},base.text(p.title,16,540,ink)}
    if p.subtitle then table.insert(lines,base.text(p.subtitle,13,430,"$muted")) end
    table.insert(contents,ui.Column(lines))
    if p.value then table.insert(contents,base.text(p.value,14,460,"$muted")) end
    local function endCap()
        table.insert(contents,ui.Div{style={width=2}})
    end
    if not p.onClick then
        endCap()
        return ui.Row(contents)
    end
    contents.disabled,contents.onClick = p.disabled,p.onClick
    if p.checkmark then
        table.insert(contents,ui.Div{style={opacity=tint(active,1,0)},icon{name="check",color="$accent",size=17}})
    elseif p.chevron~=false then
        table.insert(contents,icon{name="next",color="$muted",size=15})
    end
    endCap()
    if active~=nil then
        contents.checked=active
        return ui.Tab(contents)
    end
    return ui.Button(contents)
end

function M.PickerList(p:any):ui.Node
    base.requireModel(p,"PickerList")
    base.items(p)
    local column:any={id=p.id,gap=2,style={width=p.width or 320}}
    for _,it in ipairs(p.items :: {any}) do
        local key = it.key
        table.insert(column,M.ListRow{id=base.id(p,key),title=it.text,label=it.label,
            icon=it.icon,subtitle=it.subtitle,disabled=base.blocked(p,it),
            selected=ui.binding(function() return p.model:get()==key end),checkmark=true,
            onClick=function() base.set(p,key) end,width=p.width})
    end
    return ui.Column(column)
end

function M.PageControl(p:any):ui.Node
    base.requireModel(p,"PageControl")
    local n = p.pages
    assert(n>=1 and n%1==0,"prisme.PageControl expects a positive page count")
    local visible = p.visible or 5
    assert(visible>=math.min(3,n) and visible%1==0,"prisme.PageControl needs at least three visible slots for long lists")
    return base.dynamic(p.id,math.min(visible,n)*44,function()
        local current = p.model:get()
        local first = math.clamp(current-math.floor(visible/2),1,math.max(n-visible+1,1))
        local row:any={}
        for i=first,math.min(n,first+visible-1) do
            local active = i==current
            local label = if p.labels then p.labels[i] else nil
            table.insert(row,ui.Tab{id=base.id(p,tostring(i)),label=label or ("第 "..i.." 页，共 "..n.." 页"),
                checked=active,disabled=p.disabled,onClick=function() base.set(p,i) end,
                style={width=44,height=44,padding=0,align_items="center",justify_content="center",
                    border_radius=12,focus_color="$focus",background="$surface",hover_background="$soft"},
                ui.Div{style={width=if active then 22 else 8,height=8,border_radius=4,
                    background=if active then "$accent" else "$muted"}}})
        end
        return ui.Row(row)
    end)
end

-- Sheets are controlled inline surfaces. A host can reserve its bottom slot
-- for these views, or swap them with its content to isolate focus.
local function dismiss(p:any)
    if not p.open:get() then return end
    p.open:set(false)
    local close:(()->())?=p.onDismiss
    if close then close() end
end

local function sheet(p:any,actions:boolean):ui.Node
    local open:ui.State<boolean> = p.open
    assert(open and open.get and open.set and p.title,"prisme: sheets require title and writable open")
    local w:number = p.width or 320
    assert(w>=144,"prisme: sheet width must fit its controls")
    local id = base.id(p,"panel")
    local frame:any={id=id,gap=6,style={width=w,padding=10,background="$surface",
        border_width=1,border_color="$border",border_radius=15}}
    local close = function() dismiss(p) end
    if actions then
        base.items(p)
        local choose:(string)->()=assert(p.onSelect,"prisme.ActionSheet requires onSelect")
        table.insert(frame,center(w-22,25,base.text(p.title,13,570,"$muted")))
        for _,it in ipairs(p.items :: {any}) do
            local key = it.key
            table.insert(frame,act.Button{id=base.id(p,"item."..key),icon=it.icon,
                text=it.text,label=it.label,width=w-22,height=44,variant="quiet",
                style={color=if it.destructive then base.adaptive("#AB2035","#FFA2AC") else "$accent"},
                disabled=it.disabled,onClick=function()
                    dismiss(p)
                    choose(key)
                end})
        end
        table.insert(frame,act.Button{id=base.id(p,"close"),width=w-22,text=p.closeLabel or "取消",
            height=44,variant="outline",onClick=close})
    else
        table.insert(frame,ui.Row{style={width=w-22,align_items="center"},
            base.text(p.title,17,610),ui.Spacer(),
            act.IconButton{id=base.id(p,"close"),icon="close",label=p.closeLabel or "关闭",
                height=44,round=true,variant="soft",onClick=close}})
        for _,child in ipairs(p) do table.insert(frame,child) end
    end
    local body = ui.Column(frame)
    return base.dynamic(p.id,w,function()
        return if open:get() then body else ui.Div{style={height=0}}
    end)
end

function M.BottomSheet(p:any):ui.Node return sheet(p,false) end
function M.ActionSheet(p:any):ui.Node return sheet(p,true) end

function M.Keypad(p:any):ui.Node
    base.requireModel(p,"Keypad")
    local w,limit = p.width or 240,p.maxLength or 12
    assert(limit>=1 and limit%1==0 and w>=144,"prisme.Keypad expects a positive limit and width >= 144")
    local column:any={id=p.id,style={width=w},gap=4}
    for r=0,3 do
        local row:any={gap=6}
        for c=1,3 do
            local index = 3*r+c
            local key = if index==10 then (if p.decimal then "." else "clear") elseif index==11 then "0"
                elseif index==12 then "erase" else tostring(index)
            local label = if key=="clear" then "清空" elseif key=="erase" then "退格" elseif key=="." then "小数点" else key
            local function nextValue():string
                local s:string = p.model:get()
                if key=="clear" then return "" end
                -- A shared text field can paste a non-numeric value. Erase
                -- one full code point before trying to append more digits.
                if key=="erase" then
                    local start = utf8.offset(s,-1)
                    return if start then s:sub(1,start-1) else ""
                end
                if not s:match(if p.decimal then "^%d*%.?%d*$" else "^%d*$") then return s end
                if key=="." and s:find(".",1,true) then return s end
                local candidate = if key=="." and s=="" then "0." else s..key
                return if #candidate<=limit then candidate else s
            end
            table.insert(row,act.Button{id=base.id(p,if key=="." then "point" else key),
                text=if key=="." then "." else label,label=label,width=(w-12)/3,height=44,
                variant=if index==12 or index==10 then "soft" else "outline",
                disabled=ui.binding(function() return base.read(p.disabled)==true or nextValue()==p.model:get() end),
                onClick=function() base.set(p,nextValue()) end})
        end
        table.insert(column,ui.Row(row))
    end
    return ui.Column(column)
end

return table.freeze(M)
