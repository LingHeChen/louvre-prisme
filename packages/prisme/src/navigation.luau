--!strict
local ui = require("ui")
local base = require("./base")
local icon = require("./icons").Icon
local actions = require("./actions")
local fields = require("./forms")
local surface = require("./surfaces")
local N = {}

local function selected(p:any,key:string,a:any,b:any):any
    return ui.binding(function() return if p.model:get()==key then a else b end)
end

function N.Breadcrumb(p:any):ui.Node
    base.items(p)
    local choose:(string)->() = assert(p.onSelect,"prisme.Breadcrumb requires onSelect")
    local row:any = {id=p.id,gap=2,style={align_items="center",wrap=true,width=p.width}}
    for i,it in ipairs(p.items :: {any}) do
        local key = it.key
        if i>1 then table.insert(row,icon{name="next",size=13,color="$muted"}) end
        if i==#p.items then
            table.insert(row,base.text(it.text,14,570))
        else
            table.insert(row,actions.Button{id=base.id(p,key),text=it.text,label=it.label,
                icon=it.icon,size="sm",height=36,variant="quiet",style={color="$accent",font_size=14},
                disabled=base.blocked(p,it),onClick=function() choose(key) end})
        end
    end
    return ui.Row(row)
end

function N.Steps(p:any):ui.Node
    base.requireModel(p,"Steps")
    base.items(p)
    local w:number = p.width or 300
    local count = #p.items
    assert(w>=count*44,"prisme.Steps requires at least 44 units per step")
    local function index():number
        for i,it in ipairs(p.items :: {any}) do
            if it.key==p.model:get() then return i end
        end
        return 0
    end
    local row:any={id=p.id,style={width=w}}
    for i,it in ipairs(p.items :: {any}) do
        local key = it.key
        local ready = ui.binding(function() return i<=index() end)
        local label = ui.binding(function()
            return (if i<index() then "已完成 " elseif i==index() then "当前 " else "")..base.read(it.label or it.text)
        end)
        local props:any={id=base.id(p,key),label=label,checked=selected(p,key,true,false),
            disabled=ui.binding(function()
                return base.read(it.disabled)==true or base.read(p.disabled)==true or (p.linear==true and i>index()+1)
            end),
            onClick=function() base.set(p,key) end,
            style={width=w/count,height=68,gap=6,padding=0,flex_direction="column",background="$surface",
                align_items="center",justify_content="center",border_radius=6,hover_background="$soft",focus_color="$focus"},
            ui.Row{style={width=26,height=26,border_radius=13,align_items="center",justify_content="center",
                background=ui.binding(function() return if base.read(ready) then "$accent" else "$soft" end)},
                ui.binding(function():ui.Node
                    if i<index() then return icon{name="check",color="$onAccent",size=15} end
                    return base.text(tostring(i),13,600,if i==index() then "$onAccent" else "$accent")
                end)},
            base.text(it.text,13,selected(p,key,640,460),selected(p,key,"$accent","$muted"))}
        table.insert(row,ui.Tab(props))
    end
    return ui.Row(row)
end

function N.SideNav(p:any):ui.Node
    base.requireModel(p,"SideNav")
    base.items(p)
    local w:number = p.width or 220
    local column:any = {id=p.id,style={width=w},gap=3}
    for _,it in ipairs(p.items :: {any}) do
        local key = it.key
        local ink = selected(p,key,"$accent","$text")
        local item:any={id=base.id(p,key),label=it.label or it.text,shortcut=it.shortcut,disabled=base.blocked(p,it),
            checked=selected(p,key,true,false),onClick=function() base.set(p,key) end,
            style={width=w,height=44,flex_direction="row",align_items="center",gap=10,padding=0,
                background=selected(p,key,"$soft","$surface"),hover_background="$soft",focus_color="$focus",border_radius=7},
            ui.Div{style={width=3,height=19,border_radius=2,background="$accent",opacity=selected(p,key,1,0)}}}
        if it.icon then table.insert(item,icon{name=it.icon,size=17,color=ink}) end
        table.insert(item,base.text(it.text,14,selected(p,key,610,460),ink))
        table.insert(item,ui.Spacer())
        if it.detail then table.insert(item,base.text(it.detail,12,500,"$muted")) end
        table.insert(item,ui.Div{style={width=1}})
        table.insert(column,ui.Tab(item))
    end
    return ui.Column(column)
end

function N.Toolbar(p:any):ui.Node
    base.items(p)
    local select:(string)->()=assert(p.onSelect,"prisme.Toolbar requires onSelect")
    local row:any={id=p.id,gap=3,style={align_items="center",padding=4,background="$soft",border_radius=9,
        width=p.width,wrap=true}}
    for _,it in ipairs(p.items :: {any}) do
        local key = it.key
        if it.divider then table.insert(row,surface.Rule{length=19,vertical=true}) end
        table.insert(row,actions.IconButton{id=base.id(p,key),icon=it.icon,label=it.label,
            height=math.max(32,p.height or 38),variant="quiet",shortcut=it.shortcut,
            disabled=base.blocked(p,it),onClick=function() select(key) end})
    end
    return ui.Row(row)
end

function N.CommandPalette(p:any):ui.Node
    base.items(p)
    local query:ui.State<string> = assert(p.query,"prisme.CommandPalette requires a query state")
    local choose:(string)->()=assert(p.onSelect,"prisme.CommandPalette requires onSelect")
    local w:number = p.width or 300
    local limit:number = p.limit or 5
    assert(limit>0 and limit%1==0,"prisme.CommandPalette requires a positive limit")
    local function matches():{any}
        local result:{any}={}
        local term = query:get():lower():match("^%s*(.-)%s*$") or ""
        for _,it in ipairs(p.items :: {any}) do
            local keywords = tostring(base.read(it.text)).." "..(it.keywords or "")
            if keywords:lower():find(term,1,true) then
                table.insert(result,it)
                if #result==limit then break end
            end
        end
        return result
    end
    local function run(key:string)
        query:set("")
        choose(key)
    end
    local search = fields.Search{id=base.id(p,"search"),label=p.label or "搜索命令",
        placeholder=p.placeholder or "输入命令",model=query,width=w,disabled=p.disabled,onSubmit=function()
            if base.read(p.disabled) then return end
            for _,it in ipairs(matches()) do
                if not base.read(it.disabled) then
                    run(it.key)
                    break
                end
            end
        end}
    local list = base.dynamic(base.id(p,"results"),w,function()
        local rows:any = {gap=2,style={width=w}}
        for _,it in ipairs(matches()) do
            local key = it.key
            table.insert(rows,actions.Button{id=base.id(p,"item."..key),
                icon=it.icon,text=it.text,label=it.label,disabled=base.blocked(p,it),variant="quiet",width=w,height=38,
                style={justify_content="start",padding=8},onClick=function() run(key) end})
        end
        if #rows==0 then return base.text(p.empty or "未找到命令",14,460,"$muted") end
        return ui.Column(rows)
    end)
    return ui.Column{id=p.id :: string,gap=5,style={width=w},search,list}
end

function N.Accordion(p:any):ui.Node
    base.items(p)
    base.requireModel(p,"Accordion")
    local w:number = p.width or 280
    local group:any = {id=p.id,style={width=w}}
    for i,it in ipairs(p.items :: {any}) do
        local key=it.key
        if i>1 then table.insert(group,surface.Rule{length=w}) end
        local row:any={id=base.id(p,key),label=it.text,disabled=base.blocked(p,it),
            style={width=w,height=44,padding=0,flex_direction="row",align_items="center",
                background="$surface",hover_background="$soft",focus_color="$focus",border_radius=4},
            onClick=function()
                base.set(p,if p.model:get()==key and not p.required then "" else key)
            end,
            base.text(it.text,14,560),ui.Spacer(),
            ui.binding(function():ui.Node return icon{name=if p.model:get()==key then "minus" else "plus",size=16} end)}
        table.insert(group,ui.Button(row))
        table.insert(group,ui.binding(function()
            if p.model:get()~=key then return ui.Div{style={height=0}} end
            return ui.Column{style={width=w},it.content,ui.Div{style={height=10}}}
        end))
    end
    return ui.Column(group)
end

return table.freeze(N)
