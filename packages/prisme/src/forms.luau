--!strict
local ui = require("ui")
local base = require("./base")
local glyph = require("./icons").Icon
local action = require("./actions")
local Forms = {}

local function field(p:any, mode:string):ui.Node
    base.requireModel(p, mode)
    local multi, search = mode=="TextArea", mode=="Search"
    local danger = base.adaptive("#A91934","#FFA9BA")
    local border = ui.binding(function()
        return if base.read(p.invalid) then base.read(danger) else "$border"
    end)
    local height = p.height or (if multi then 108 else 40)
    local compound = p.title or p.hint
    local props: any = {
        id=p.id, label=p.label or p.title or p.placeholder, model=p.model, disabled=p.disabled,
        placeholder=p.placeholder, document=p.document, autofocus=p.autofocus,
        onSubmit=p.onSubmit, onChange=p.onChange,
        style=base.merge({height=height, width=p.width, grow=if compound then false else p.grow,
            auto_width=false,background="$surface",padding=10,border_width=1,
            border_radius=6,border_color=border,focus_color="$focus",font_size=14}, p.style),
    }
    local control: ui.Node
    if search then
        -- Only the row owns the border. A surface-coloured inner border still
        -- becomes visible when GPUI focuses the editor. Keep its caret colour
        -- and trade that border pixel for padding so the text stays aligned.
        props.style=base.merge(props.style,{height=height-2,grow=true,padding=7,
            border_width=0,border_radius=0})
        props.style.width=nil
        local contents: any = {id=base.id(p,"search-frame"),
            style={width=p.width,grow=if compound then false else p.grow,auto_width=false,height=height,
                align_items="center",border_width=1,border_radius=7,border_color=border,background="$surface"},
            ui.Div{style={width=11}},glyph{name="search",color="$muted",size=17},ui.Input(props)}
        if p.clearable~=false then
            table.insert(contents,action.IconButton{
                id=base.id(p,"clear"),label=p.clearLabel or "清空",icon="close",size="sm",
                variant="quiet",height=28,iconSize=14,
                disabled=ui.binding(function() return p.model:get()=="" or base.read(p.disabled)==true end),
                style={opacity=ui.binding(function() return if p.model:get()=="" then 0 else 1 end)},
                onClick=function() base.set(p,"") end,
            })
            table.insert(contents,ui.Div{style={width=5}})
        end
        control = ui.Row(contents)
    elseif multi then control = ui.TextArea(props)
    else control = ui.Input(props) end
    if not (p.title or p.hint) then return control end
    local column: any = {gap=6,style={width=p.width,grow=p.grow,auto_width=false}}
    if p.title then table.insert(column,base.text(p.title,13,570)) end
    table.insert(column,control)
    if p.hint then
        table.insert(column,base.text(p.hint,12,440,ui.binding(function()
            return if base.read(p.invalid) then base.read(danger) else "$muted"
        end)))
    end
    return ui.Column(column)
end

function Forms.Field(p:any):ui.Node return field(p,"Field") end
function Forms.TextArea(p:any):ui.Node return field(p,"TextArea") end
function Forms.Search(p:any):ui.Node return field(p,"Search") end

local function range(p:any, interactive:boolean):ui.Node
    local min, max = p.min or 0, p.max or 100
    assert(min < max,"prisme: range needs min < max")
    local props:any={id=p.id,label=p.label,min=min,max=max,
        style=base.merge({height=if interactive then 24 else 12,width=p.width,auto_width=false,grow=p.grow,
            color=p.color or "$accent",border_color="$border",focus_color="$focus",border_radius=4},p.style)}
    if not interactive then
        props.value=assert(p.value, "prisme.Progress requires a value")
        return ui.Progress(props)
    end
    base.requireModel(p,"Slider")
    props.model,props.onChange,props.disabled,props.autofocus = p.model,p.onChange,p.disabled,p.autofocus
    return ui.Slider(props)
end
function Forms.Slider(p:any):ui.Node return range(p,true) end
function Forms.Progress(p:any):ui.Node return range(p,false) end

return table.freeze(Forms)
