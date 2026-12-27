--!strict
local ui = require("ui")
local base = {}

-- Preserve state/binding references when composing properties. No caller table is mutated.
function base.merge(defaults: any, extra: any): any
    local result = table.clone(defaults)
    if extra then
        for key, value in pairs(extra) do result[key] = value end
    end
    return result
end

function base.read(value: any): any
    if type(value) ~= "table" then return value end
    local get: ((any)->any)? = value.get
    local bind: (()->any)? = value.__binding
    if get then return get(value) end
    if bind then return bind() end
    return value
end

function base.requireModel(p: any, kind: string)
    assert(p.model and type(p.model.get) == "function" and type(p.model.set) == "function",
        "prisme." .. kind .. " expects a writable model")
end

function base.id(p: any, sub: string): string
    assert(type(p.id) == "string" and string.find(p.id, "%S"), "prisme: this control requires a stable id")
    return p.id .. "." .. sub
end

function base.set(p: any, value: any)
    if p.model:get() == value then return end
    p.model:set(value)
    local change: ((any)->())? = p.onChange
    if change then change(value) end
end

-- Palette tokens are interpreted by Louvre on styles. Canvas paint is literal.
function base.paint(value: any): any
    if type(value) == "string" and string.sub(value,1,1) ~= "$" then return value end
    return ui.binding(function()
        local key = base.read(value)
        if string.sub(key,1,1) ~= "$" then return key end
        return assert(ui.tokens()[string.sub(key,2)], "prisme: unknown color " .. key)
    end)
end

function base.adaptive(light: string, dark: string): any
    return ui.binding(function() return if ui.tokens().mode == "dark" then dark else light end)
end

function base.text(text: any, size: number?, weight: number?, color: any?, style: any?): ui.Node
    return ui.Text { text=text, style=base.merge({
        font_size=size or 14, font_weight=weight or 450, color=color or "$text",
    }, style) }
end

function base.items(p: any)
    assert(type(p.items)=="table" and #p.items>0, "prisme: provide at least one item")
    local keys: { [string]: boolean } = {}
    for _, item in ipairs(p.items :: {any}) do
        local key = item.key
        assert(type(key)=="string" and string.find(key,"%S") and not keys[key],
            "prisme: blank or duplicate item key " .. tostring(key))
        keys[key] = true
    end
end

-- Wrap a dynamic child in a single, stable container. Do not create writable
-- state in the binding; the caller owns all models.
function base.dynamic(id:string?,width:any,render:()->ui.Node,style:any?):ui.Node
    local props:any={id=id,style=base.merge({width=width},style),ui.binding(render)}
    return ui.Column(props)
end

function base.blocked(p:any,item:any?):any
    return ui.binding(function()
        return base.read(p.disabled)==true or (item~=nil and base.read(item.disabled)==true)
    end)
end

return table.freeze(base)
