--!strict
local ui = require("ui")
local base = require("./base")
local glyph = require("./icons").Icon
local Choice = {}

local function selected(model: any, key: string, yes: any, no: any): any
    return ui.binding(function()
        return if model:get()==key then yes else no
    end)
end

-- Keep the host Toggle / Checkbox in the focus order and let Louvre own the
-- model, keyboard shortcuts and change dispatch. The indicator is drawn in its
-- hit area, with the built-in text mark painted in the same ink as the track.
function Choice.Switch(p: any): ui.Node
    base.requireModel(p,"Switch")
    local label:ui.Prop<string> = p.label
    assert(label,"prisme.Switch requires a label")
    local enabled:ui.State<boolean> = p.model
    local track = ui.binding(function()
        if enabled:get() then return "$accent" end
        return if ui.tokens().mode=="dark" then "#777781" else "#8A8A91"
    end)
    return ui.Toggle {
        id=p.id, model=enabled, onChange=p.onChange, label=label,
        disabled=p.disabled, autofocus=p.autofocus, shortcut=p.shortcut,
        style=base.merge({width=40,height=24,padding=0,font_size=1,border_radius=12,color=track,
            background=track,hover_background=track,focus_color="$focus"},p.style),
        ui.Div{style={width=18,height=18,position="absolute",top=3,
            left=ui.binding(function() return if enabled:get() then 19 else 3 end),
            background="$onAccent",border_radius=9}},
    }
end

function Choice.Checkbox(p:any): ui.Node
    base.requireModel(p,"Checkbox")
    local enabled:ui.State<boolean> = p.model
    local label:ui.Prop<string> = p.label or p.text
    assert(label,"prisme.Checkbox requires label or text")
    local paper:string = p.surface or "$surface"
    local selectedColor = ui.binding(function()
        return if enabled:get() then "$accent" else paper
    end)
    local border = ui.binding(function()
        return if enabled:get() then "$accent" else "$muted"
    end)
    local contents:any = {gap=9, style={align_items="center"},
        ui.Row{style={width=18,height=18,border_radius=4,border_color=border,border_width=1,
            align_items="center",justify_content="center",background=selectedColor},
            ui.Div{style={width=14,height=14,
                opacity=ui.binding(function() return if enabled:get() then 1 else 0 end)},
                glyph{name="check",size=14,stroke=1.9,color="$onAccent"}},
        },
    }
    if p.text then
        table.insert(contents,base.text(p.text,14,450))
    end
    -- Use one native hit target for the mark AND caption. The stock symbol is
    -- minimized; the visible caption has its own typography and contrast.
    return ui.Checkbox {
        id=p.id, label=label,
        model=enabled, onChange=p.onChange, disabled=p.disabled, autofocus=p.autofocus, shortcut=p.shortcut,
        style=base.merge({height=28,font_size=1,gap=0,padding=0,border_radius=4,
            background=paper,hover_background=paper,color=paper,flex_direction="row",focus_color="$focus"},p.style),
        ui.Row(contents),
    }
end

local function group(p:any, kind:string): ui.Node
    base.requireModel(p,kind)
    base.items(p)
    local segmented, tabs = kind=="Segmented", kind=="Tabs"
    local surface = p.surface or (if tabs then "$background" else "$surface")
    local pad = if segmented then 3 else 0
    local gap = p.gap or (if segmented then 2 elseif tabs then 12 else 18)
    local groupWidth = p.width
    local width = if groupWidth then (groupWidth-pad*2-gap*(#p.items-1))/#p.items else nil
    local grow = p.grow == true or (not tabs and segmented and not width and p.grow~=false)
    local row: any = {id=p.id, gap=gap, style=base.merge({
        background=if segmented then base.adaptive("#EEEDE9","#303034") else nil,
        padding=pad,border_radius=if segmented then 8 else 0,width=groupWidth,
        grow=p.grow,auto_width=not grow,align_items="center",wrap=p.wrap,
    },p.style)}
    for _, item in ipairs(p.items) do
        local key = item.key
        local active = selected(p.model,key,true,false)
        local color = selected(p.model,key,if segmented then "$text" else "$accent",if tabs or segmented then "$muted" else "$text")
        local shade: any = surface
        if segmented then
            shade = ui.binding(function()
                if p.model:get()==key then return "$surface" end
                return if ui.tokens().mode=="dark" then "#303034" else "#EEEDE9"
            end)
        end
        local tab: any = {
            id=base.id(p,key),label=item.label or item.text,checked=active,shortcut=item.shortcut,
            disabled=ui.binding(function() return base.read(p.disabled)==true or base.read(item.disabled)==true end),
            onClick=function() base.set(p,key) end,
            style={padding=0,gap=0,focus_color="$focus",height=p.height or (if segmented then 32 elseif tabs then 42 else 30),
                color=color,background=shade,hover_background="$soft",active_background="$border",
                border_radius=if segmented then 6 elseif tabs then 0 else 4,
                width=item.width or width or (if tabs and not grow then 80 else nil),grow=grow and not width,
                flex_direction=if tabs then "column" else "row"},
        }
        local label: any = {gap=7, style={align_items="center",justify_content="center"}}
        if kind=="RadioGroup" then
            table.insert(label,ui.Canvas{style={width=19,height=19},
                ui.Circle{x=9.5,y=9.5,radius=8.2,stroke=base.paint(selected(p.model,key,"$accent","$muted")),stroke_width=1.4},
                ui.Circle{x=9.5,y=9.5,radius=4.6,fill=base.paint("$accent"),
                    alpha=selected(p.model,key,1,0)}})
        end
        if item.icon then table.insert(label,glyph{name=item.icon,size=16,color=color}) end
        if item.text then
            table.insert(label,base.text(item.text,p.fontSize or (if segmented then 13 else 14),
                selected(p.model,key,620,480),color))
        end
        assert(item.text or (item.icon and item.label),"prisme: provide text or an icon with a label")
        table.insert(tab,ui.Row(label))
        if tabs then
            table.insert(tab,ui.Div{style={position="absolute",left=0,top=(p.height or 42)-2,
                auto_width=false,height=2,background="$accent",opacity=selected(p.model,key,1,0)}})
        end
        table.insert(row,ui.Tab(tab))
    end
    return ui.Row(row)
end

function Choice.Segmented(p:any): ui.Node return group(p,"Segmented") end
function Choice.Tabs(p:any): ui.Node return group(p,"Tabs") end
function Choice.RadioGroup(p:any): ui.Node return group(p,"RadioGroup") end

-- Inline selection, in normal layout flow. The application owns expansion,
-- so a disappearing panel never leaves a floating menu or a stale listener.
function Choice.Select(p:any):ui.Node
    base.requireModel(p,"Select")
    base.items(p)
    local expanded:ui.State<boolean> = p.expanded
    assert(expanded and expanded.set and expanded.get,"prisme.Select requires expanded state")
    local w=p.width or 210
    local cap=p.maxVisible or 5
    assert(w>64 and cap>=1 and cap%1==0,"prisme.Select requires a usable width and item count")
    local options:any={style={width=w,padding=4,background="$surface",border_width=1,
        border_radius=6,border_color="$border",height=math.min(cap,#p.items)*33+10}}
    local lookup:{[string]:any}={}
    for _,item in ipairs(p.items :: {any}) do
        local key=item.key
        lookup[key]=assert(item.text,"prisme.Select requires option text")
        local checked=selected(p.model,key,true,false)
        local ink=selected(p.model,key,"$accent","$text")
        local row:any={id=base.id(p,"item."..key),label=item.label or item.text,
            checked=checked,shortcut=item.shortcut,
            disabled=ui.binding(function() return base.read(p.disabled)==true or base.read(item.disabled)==true end),
            onClick=function()
                expanded:set(false)
                base.set(p,key)
            end,
            style={height=33,width=w-10,flex_direction="row",padding=0,align_items="center",
                background=selected(p.model,key,"$soft","$surface"),hover_background="$soft",
                active_background="$border",border_radius=4,color=ink},
            ui.Div{style={width=9}},
        }
        if item.icon then
            table.insert(row,glyph{name=item.icon,color=ink,size=15})
            table.insert(row,ui.Div{style={width=8}})
        end
        table.insert(row,base.text(item.text,13,480,ink))
        table.insert(row,ui.Spacer())
        table.insert(row,ui.Div{style={opacity=selected(p.model,key,1,0)},glyph{name="check",size=14,color=ink}})
        table.insert(row,ui.Div{style={width=9}})
        table.insert(options,ui.Tab(row))
    end
    local list = if #p.items>cap then ui.Scroll(options) else ui.Column(options)
    local function isOpen():boolean
        return expanded:get() and not base.read(p.disabled)
    end
    local title=ui.binding(function()
        return base.read(lookup[p.model:get()] or p.placeholder or "请选择")
    end)
    local trigger:any={id=p.id,label=p.label or title,shortcut=p.shortcut,disabled=p.disabled,autofocus=p.autofocus,
        onClick=function() expanded:set(not expanded:get()) end,
        style=base.merge({height=39,width=w,padding=0,align_items="center",flex_direction="row",
            background="$surface",hover_background="$soft",active_background="$border",
            border_width=1,border_radius=6,border_color="$border",color="$text"},p.style),
        ui.Div{style={width=12}},base.text(title,14,460),ui.Spacer(),
        ui.binding(function() return glyph{name=if isOpen() then "up" else "down",size=15,color="$muted"} end),
        ui.Div{style={width=12}},
    }
    return ui.Column{id=base.id(p,"select-frame"),style={width=w},ui.Button(trigger),ui.binding(function()
        if isOpen() then return ui.Column{ui.Div{style={height=4}},list} end
        return ui.Div{style={height=0}}
    end)}
end

return table.freeze(Choice)
