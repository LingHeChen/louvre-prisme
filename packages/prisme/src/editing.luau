--!strict
local ui = require("ui")
local base = require("./base")
local icon = require("./icons").Icon
local actions = require("./actions")
local fields = require("./forms")
local E = {}

local function trimmed(s:string):string
    return s:match("^%s*(.-)%s*$") or ""
end

function E.FilterChips(p:any):ui.Node
    base.requireModel(p,"FilterChips")
    base.items(p)
    local limit:number = p.max or #p.items
    assert(limit%1==0 and limit>0,"prisme.FilterChips expects a positive limit")
    local row:any={id=p.id,gap=6,style={width=p.width,wrap=true,align_items="center"}}
    for _,it in ipairs(p.items :: {any}) do
        local key = it.key
        local function active():boolean return table.find(p.model:get(),key)~=nil end
        local ink = ui.binding(function() return if active() then "$accent" else "$text" end)
        local chip:any={id=base.id(p,key),label=it.label or it.text,checked=ui.binding(active),
            disabled=ui.binding(function()
                return base.read(p.disabled)==true or base.read(it.disabled)==true or (not active() and #p.model:get()>=limit)
            end),onClick=function()
                local copy = table.clone(p.model:get() :: {string})
                local index = table.find(copy,key)
                if index then table.remove(copy,index)
                elseif #copy<limit then table.insert(copy,key)
                else return end
                base.set(p,copy)
            end,
            style={height=38,border_radius=19,padding=0,border_width=1,
                border_color=ui.binding(function() return if active() then "$accent" else "$border" end),
                background=ui.binding(function() return if active() then "$soft" else "$surface" end),
                flex_direction="row",gap=4,align_items="center",hover_background="$soft",focus_color="$focus"},
            ui.Div{style={width=5}},
            ui.binding(function():ui.Node
                return icon{name=if active() then "check" else "plus",size=13,color=ink}
            end),
            base.text(it.text,13,550,ink),ui.Div{style={width=5}}}
        table.insert(row,ui.Tab(chip))
    end
    return ui.Row(row)
end

function E.TagInput(p:any):ui.Node
    base.requireModel(p,"TagInput")
    local draft:ui.State<string> = assert(p.draft,"prisme.TagInput requires a draft")
    local limit:number,w:number = p.max or 12,p.width or 260
    assert(w>=136 and limit>=1 and limit%1==0,"prisme.TagInput needs width >= 136 and a positive limit")
    local function accept()
        local value=trimmed(draft:get())
        local tags:{string}=p.model:get()
        if value=="" or #tags>=limit or table.find(tags,value) then return end
        local copy=table.clone(tags)
        table.insert(copy,value)
        draft:set("")
        base.set(p,copy)
    end
    local list=base.dynamic(base.id(p,"list"),w,function()
        local row:any={gap=6,style={width=w,wrap=true}}
        for index,value in ipairs(p.model:get() :: {string}) do
            local label=tostring(value)
            local count=math.max(2,math.floor((w-52)/14))
            local boundary=utf8.offset(label,count+1)
            local preview=if boundary and boundary<=#label then label:sub(1,boundary-1).."…" else label
            table.insert(row,actions.Button{id=base.id(p,"remove."..index),text=preview,label="移除 "..label,
                variant="soft",size="sm",round=true,trailing="close",disabled=p.disabled,
                onClick=function()
                    local copy=table.clone(p.model:get() :: {string})
                    table.remove(copy,index)
                    base.set(p,copy)
                end})
        end
        return ui.Row(row)
    end)
    local entry = fields.Field{id=base.id(p,"input"),model=draft,label=p.label or "新标签",
        placeholder=p.placeholder or "输入标签并回车",width=w-48,onSubmit=accept,
        disabled=ui.binding(function() return base.read(p.disabled)==true or #p.model:get()>=limit end)}
    local add = actions.IconButton{id=base.id(p,"add"),icon="plus",label="添加标签",height=40,onClick=accept,
        disabled=ui.binding(function()
            local s=trimmed(draft:get())
            return base.read(p.disabled)==true or s=="" or #p.model:get()>=limit or table.find(p.model:get(),s)~=nil
        end)}
    return ui.Column{id=p.id :: string,gap=8,style={width=w},list,ui.Row{gap=8,entry,add}}
end

function E.Rating(p:any):ui.Node
    base.requireModel(p,"Rating")
    local n:number=p.max or 5
    assert(n>=1 and n<=10 and n%1==0,"prisme.Rating accepts 1 to 10 stars")
    local row:any={id=p.id}
    for i=1,n do
        local star:any={id=base.id(p,tostring(i)),label=i.." 星，共 "..n.." 星",
            checked=ui.binding(function() return i==p.model:get() end),disabled=p.disabled,
            style={width=44,height=44,padding=0,align_items="center",justify_content="center",border_radius=8,
                background="$surface",hover_background="$soft",focus_color="$focus"},
            onClick=function() base.set(p,if p.clearable and p.model:get()==i then 0 else i) end,
            ui.binding(function():ui.Node
                local filled=i<=p.model:get()
                return icon{name="star",size=26,solid=filled,color=if filled then "$accent" else "$muted"}
            end)}
        table.insert(row,ui.Tab(star))
    end
    return ui.Row(row)
end

-- nil means the draft is clean. External model changes are immediately
-- reflected while clean; partial input never leaks into the numeric model.
function E.NumberField(p:any):ui.Node
    base.requireModel(p,"NumberField")
    local draft:ui.State<string?> = assert(p.draft,"prisme.NumberField requires an optional string state as draft")
    local w:number,lo:number,hi:number,step:number=p.width or 220,p.min or 0,p.max or 100,p.step or 1
    assert(w>=164 and hi>lo and step>0 and step<math.huge,"prisme.NumberField requires width >= 164, min < max and positive step")
    local proxy = {
        get=function() return draft:get() or tostring(p.model:get()) end,
        set=function(_:any,s:string) draft:set(s) end,
    }
    local function parse():number
        local value=tonumber(trimmed(proxy.get()))
        if not value or value~=value or math.abs(value)==math.huge then return p.model:get() end
        return math.clamp(value,lo,hi)
    end
    local function commit(delta:number)
        local v=math.clamp(parse()+step*delta,lo,hi)
        draft:set(nil)
        base.set(p,v)
    end
    local function button(delta:number):ui.Node
        local name=if delta<0 then "minus" else "plus"
        return actions.IconButton{id=base.id(p,name),icon=name,label=if delta<0 then "减少" else "增加",
            height=44,variant="soft",onClick=function() commit(delta) end,disabled=ui.binding(function()
                return base.read(p.disabled)==true or (if delta<0 then parse()<=lo else parse()>=hi)
            end)}
    end
    local field=fields.Field{id=base.id(p,"input"),model=proxy,width=w-100,height=44,
        label=p.label or "数值",disabled=p.disabled,onSubmit=function() commit(0) end}
    return ui.Row{id=p.id :: string,style={width=w},gap=6,button(-1),field,button(1)}
end

function E.InlineEdit(p:any):ui.Node
    base.requireModel(p,"InlineEdit")
    local draft:ui.State<string?> = assert(p.draft,"prisme.InlineEdit requires an optional string state as draft")
    local w:number=p.width or 240
    local proxy = {get=function() return draft:get() or "" end,set=function(_:any,s:string) draft:set(s) end}
    local function save()
        local v=trimmed(draft:get() or "")
        if v=="" then return end
        draft:set(nil)
        base.set(p,v)
    end
    return base.dynamic(p.id,w,function()
        if draft:get()==nil then
            return ui.Row{style={width=w,align_items="center"},
                base.text(p.model:get(),15,560,nil,{width=w-46}),ui.Spacer(),
                actions.IconButton{id=base.id(p,"edit"),icon="edit",label=p.label or "编辑",variant="soft",
                    height=44,disabled=p.disabled,onClick=function() draft:set(p.model:get()) end}}
        end
        return ui.Row{gap=4,
            fields.Field{id=base.id(p,"input"),model=proxy,autofocus=true,label=p.label or "编辑",
                width=w-96,height=44,disabled=p.disabled,onSubmit=save},
            actions.IconButton{id=base.id(p,"save"),icon="check",label="保存",height=44,
                disabled=trimmed(proxy.get())=="" or base.read(p.disabled)==true,onClick=save},
            actions.IconButton{id=base.id(p,"cancel"),icon="close",variant="quiet",height=44,
                label="取消编辑",onClick=function() draft:set(nil) end}}
    end)
end

return table.freeze(E)
