--!strict
local ui = require("ui")
local base = require("./base")
local glyph = require("./icons").Icon
local S = {}

local typography: {[string]: {any}} = {
    display={38,630,"$text"}, heading={25,620,"$text"}, title={18,610,"$text"},
    body={14,420,"$text"}, label={14,550,"$text"}, small={13,430,"$muted"},
    caption={12,475,"$muted"}, eyebrow={11,640,"$accent"}, value={30,575,"$text"},
}
local scales: {[string]:{size:number,weight:number,color:string}}={}
for key,t in pairs(typography) do
    scales[key]=table.freeze({size=t[1],weight=t[2],color=t[3]})
end
S.typeScale=table.freeze(scales)
function S.Text(p:any):ui.Node
    local role=assert(typography[p.role or "body"],"prisme: unknown text role")
    return ui.Text{id=p.id,text=assert(p.text or p[1],"prisme.Text requires text"),label=p.label,
        animate=p.animate,style=base.merge({font_size=p.size or role[1],font_weight=p.weight or role[2],
            color=p.color or role[3],width=p.width,grow=p.grow},p.style)}
end

function S.Rule(p:any?):ui.Node
    local props:any = p or {}
    return ui.Div{id=props.id,style=base.merge({auto_width=props.vertical==true,
        width=if props.vertical then 1 else props.length,height=if props.vertical then (props.length or 18) else 1,
        background=props.color or "$border"},props.style)}
end

local tones: {[string]: {any}} = {
    accent={"$accent","$soft","info"},
    neutral={"$muted","$background","info"},
    success={base.adaptive("#08644A","#97E0B6"),base.adaptive("#E1F3E9","#203B2F"),"done"},
    danger={base.adaptive("#9C1C33","#FFB1C1"),base.adaptive("#FFE9ED","#45262E"),"warning"},
    warning={base.adaptive("#784306","#FFD99F"),base.adaptive("#FFF1D7","#42331F"),"warning"},
}

function S.Badge(p:any):ui.Node
    local tone = assert(tones[p.tone or "accent"], "prisme: unknown badge tone")
    local ink=p.color or tone[1]
    local style=base.merge({background=p.background or tone[2],align_items="center",
        border_radius=if p.round then 14 else 4,height=24,padding=0},p.style)
    local contents:any = {id=p.id,style=style,ui.Div{style={width=9}}}
    if p.dot then
        table.insert(contents,ui.Div{style={width=6,height=6,border_radius=3,background=ink}})
        table.insert(contents,ui.Div{style={width=6}})
    end
    table.insert(contents,base.text(p.text or p[1],12,540,ink))
    table.insert(contents,ui.Div{style={width=9}})
    return ui.Row(contents)
end

function S.Card(p:any):ui.Node
    local card:any = {id=p.id,gap=p.gap or 16,animate=p.animate,
        style=base.merge({background="$surface",border_color="$border",border_width=1,
            border_radius=10,padding=p.padding or 22,width=p.width,grow=p.grow,height=p.height,
            auto_width=false},p.style)}
    if p.title then
        local header:any = {style={align_items="center",auto_width=false},S.Text{role="title",text=p.title}}
        if p.action then
            table.insert(header,ui.Spacer())
            table.insert(header,p.action)
        end
        table.insert(card,ui.Row(header))
    end
    for _,child in ipairs(p) do table.insert(card,child) end
    return ui.Column(card)
end

function S.Avatar(p:any):ui.Node
    local d = p.size or 36
    return ui.Row{id=p.id,style=base.merge({align_items="center",justify_content="center",
        width=d,height=d,border_radius=d/2,background=p.background or "$soft"},p.style),
        if p.text then base.text(p.text,math.floor(d*0.37),590,p.color or "$accent")
        else glyph{name=p.icon or "person",size=d*0.55,color=p.color or "$accent"}}
end

function S.Notice(p:any):ui.Node
    local tone = assert(tones[p.tone or "accent"], "prisme: unknown notice tone")
    local text:any = {gap=3,style={grow=true}}
    if p.title then table.insert(text,base.text(p.title,14,620,tone[1])) end
    if p.text then table.insert(text,base.text(p.text,13,450,tone[1])) end
    local row:any={id=p.id,gap=11,animate=p.animate,
        style=base.merge({width=p.width,auto_width=false,align_items="center",padding=14,
            border_radius=7,background=tone[2]},p.style),
        glyph{name=p.icon or tone[3],size=18,color=tone[1]},ui.Column(text)}
    if p.action then table.insert(row,p.action) end
    return ui.Row(row)
end

function S.Empty(p:any):ui.Node
    local card:any = {id=p.id,gap=10,style=base.merge({auto_width=false,align_items="center",
        padding=22,justify_content="center"},p.style),
        S.Avatar{size=44,icon=p.icon or "layers"},
        base.text(p.title,17,590),
    }
    if p.text then table.insert(card,base.text(p.text,13,450,"$muted")) end
    if p.action then table.insert(card,p.action) end
    return ui.Column(card)
end

function S.Disclosure(p:any):ui.Node
    base.requireModel(p,"Disclosure")
    local children:any={gap=p.gap or 10,style={auto_width=false}}
    for _,child in ipairs(p) do table.insert(children,child) end
    local inside = ui.Column(children)
    local close = ui.Div{style={height=0}}
    local header=ui.Button{
        id=p.id,label=p.title,shortcut=p.shortcut,disabled=p.disabled,
        onClick=function() base.set(p,not p.model:get()) end,
        style={auto_width=false,height=42,padding=0,background=p.surface or "$surface",
            hover_background="$soft",active_background="$border",border_radius=4,
            flex_direction="row",focus_color="$focus"},
        base.text(p.title,14,560),ui.Spacer(),
        ui.binding(function()
            return glyph{name=if p.model:get() then "minus" else "plus",size=16,color="$muted"}
        end),
    }
    return ui.Column{style=base.merge({auto_width=false},p.style),header,
        ui.binding(function() return if p.model:get() then inside else close end)}
end

return table.freeze(S)
