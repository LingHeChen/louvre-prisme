--!strict
local ui = require("ui")
local base = require("./base")
local icons = require("./icons")
local Actions = {}

local sizes: {[string]: any} = {
    sm = {height=31, pad=12, typeSize=12, icon=15, gap=6},
    md = {height=39, pad=16, typeSize=14, icon=17, gap=8},
    lg = {height=46, pad=20, typeSize=15, icon=19, gap=10},
}
local treatments: {[string]: any} = {
    primary={color="$onAccent",background="$accent",hover_background="$hover",active_background="$pressed"},
    ink={color="$background",background="$text",hover_background=base.adaptive("#393940","#DBD9D3"),
        active_background=base.adaptive("#09090C","#C0BFBB")},
    outline={color="$text",background="$surface",border_width=1,border_color="$border",
        hover_background="$soft",active_background="$border"},
    soft={color="$accent",background="$soft",hover_background=base.adaptive("#DFE1EA","#373742"),
        active_background="$border"},
    quiet={color="$text",background="$surface",hover_background="$soft",active_background="$border"},
    danger={color="#FFFFFF",background="#AD1F34",hover_background="#97182C",active_background="#731022"},
}

local function action(p: any, square: boolean): ui.Node
    local scale = assert(sizes[p.size or "md"],"prisme: invalid button size")
    local variant = p.variant or (if square then "outline" else "primary")
    local text = p.text or p[1]
    if square then
        assert(p.icon and p.label, "prisme.IconButton requires an icon and an accessible label")
    else
        assert(text, "prisme.Button requires text")
    end
    local skin = assert(treatments[variant], "prisme: unknown button variant " .. tostring(variant))
    local height = p.height or scale.height
    local s: any = base.merge(skin, {
        height=height, width=if square then height else p.width, grow=p.grow, padding=0,
        flex_direction="row", align_items="center", justify_content="center", gap=0,
        border_radius=if p.round then height/2 else 6,
        font_size=scale.typeSize, font_weight=570, focus_color="$focus",
    })
    s = base.merge(s, p.style)
    local button: any = {
        id=p.id, label=p.label or text, disabled=p.disabled, autofocus=p.autofocus, shortcut=p.shortcut,
        onClick=p.onClick, style=s, animate=p.animate,
    }
    local function space(px:number)
        table.insert(button,ui.Div{style={width=px,height=1}})
    end
    local function glyph(name:string)
        table.insert(button, icons.Icon{name=name, size=p.iconSize or scale.icon, color=s.color, solid=p.solid})
    end
    local auto = not (square or s.width or s.grow)
    if auto then space(scale.pad) end
    if p.icon then
        glyph(p.icon)
        if not square then space(scale.gap) end
    end
    if not square then
        table.insert(button,base.text(text,s.font_size,s.font_weight,s.color))
        if p.trailing then
            space(scale.gap)
            glyph(p.trailing)
        end
    end
    if auto then space(scale.pad) end
    return ui.Button(button)
end

function Actions.Button(p:any): ui.Node
    return action(p,false)
end

function Actions.IconButton(p:any): ui.Node
    return action(p,true)
end

function Actions.Stepper(p:any): ui.Node
    base.requireModel(p, "Stepper")
    local min, max, step = p.min or 0, p.max or 99, p.step or 1
    assert(max>min and step>0, "prisme.Stepper expects min < max and step > 0")
    local format: ((number)->string)? = p.format
    local size = p.size or "md"
    local height = if size=="lg" then 48 else assert(sizes[size],"prisme: invalid stepper size").height
    local function button(sign: number, name: string, label: string): ui.Node
        return Actions.IconButton{
            id=base.id(p,name), icon=name, label=label, variant="quiet", size=size, height=height-4,
            disabled=ui.binding(function()
                if base.read(p.disabled) then return true end
                local current = p.model:get()
                return if sign==1 then current>=max else current<=min
            end),
            onClick=function()
                base.set(p,math.clamp(p.model:get()+sign*step,min,max))
            end,
        }
    end
    return ui.Row {
        id=p.id, style=base.merge({
            align_items="center",background="$surface",border_radius=7,border_width=1,
            border_color="$border",padding=1,height=height,width=p.width or (height*2+46),
        },p.style),
        button(-1,"minus",p.decreaseLabel or "减少"),
        ui.Row{style={grow=true,justify_content="center"},ui.Text {
            id=base.id(p,"value"),text=ui.binding(function()
                local n = p.model:get()
                return if format then format(n) else tostring(n)
            end),style={font_size=14,font_weight=600},
        }},
        button(1,"plus",p.increaseLabel or "增加"),
    }
end

return table.freeze(Actions)
