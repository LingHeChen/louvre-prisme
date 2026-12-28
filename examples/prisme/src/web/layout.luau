--!strict
-- Small layout primitives for the exhibition. Geometry is expressed in logical
-- pixels. The same component APIs and palette are used in both renderers.
local ui = require("ui")
local web = require("web")
local P = require("prisme")
local M = require("../studio")
local syntax = require("./syntax")
local W = {}

W.mono = '"SFMono-Regular",Menlo,Consolas,monospace'
W.serif = 'Baskerville,"Iowan Old Style","Songti SC",serif'
W.clear = "#00000000"
W.width = ui.computed(function()
    local screen=web.viewport()
    local w=screen.width
    local pad=if w<480 then 14 elseif w<740 then 22 elseif w<1080 then 32 else math.floor(w*.055)
    pad=math.max(pad,screen.safeArea.left+8,screen.safeArea.right+8)
    return math.max(1,math.min(1360,w-2*pad))
end)
W.bar = ui.computed(function()
    return web.viewport().safeArea.top+(if W.width:get()>=870 then 68 else 102)
end)
W.narrow = ui.computed(function() return W.width:get()<580 end)
function W.props(node:ui.Node, props:any):ui.Node
    local view:any=table.clone(node :: any)
    view.web=props
    return view
end
function W.component(id:string, render:()->ui.Node):ui.Node
    return ui.component{key="book."..id,render=render}
end
function W.text(value:any, size:number?, weight:number?, color:any?, hint:any?):ui.Node
    return ui.Text{text=value,style={font_size=size or 14,font_weight=weight or 450,color=color or "$text"},web=hint}
end
function W.note(value:string):ui.Node
    return W.text(value,15,430,"$muted",{tag="p",style={line_height=1.85,text_wrap="pretty"}})
end
function W.caption(value:string):ui.Node
    return ui.Row{gap=12,style={align_items="center"},
        ui.Div{style={width=34,height=1,background="$accent"}},
        W.text(value,11,680,"$accent",{style={letter_spacing=2.6}})}
end
function W.icon(name:P.IconName,size:number?,ink:any?):ui.Node
    return P.Icon{name=name,size=size or 18,color=ink or "$text"}
end
function W.small(id:string,icon:P.IconName,label:string,click:()->(),size:number?,shortcut:string?):ui.Node
    local node:any=P.IconButton{id=id,icon=icon,label=label,height=size or 38,round=true,
        variant="quiet",style={background=W.clear,hover_background="$soft"},onClick=click}
    if shortcut then node.shortcut=shortcut end
    return node
end
function W.link(id:string,label:string,icon:P.IconName,click:(()->())?,props:any?,ink:any?):ui.Node
    local s=ink or "$accent"
    return ui.Button{id=id,label=label,onClick=click,web=props,
        style={padding=0,background=W.clear,hover_background=W.clear,active_background="$soft",
            flex_direction="row",gap=7,align_items="center",height=36},
        W.text(label,13,600,s),W.icon(icon,15,s)}
end
function W.wrap(id:string,title:string,ending:any,body:ui.Node):ui.Node
    local w=W.width:get()
    local tight=W.narrow:get()
    local head:any={gap=if tight then 12 else 18,
        style={align_items="center",width=w,justify_content="space-between",wrap=true},
        W.text(title,if tight then 25 else 32,690,nil,{tag="h2",style={letter_spacing=-.6}})}
    if type(ending)=="string" then
        table.insert(head,W.text(ending,if tight then 15 else 20,500,"$muted",
            {style={font_family=W.serif,font_style="italic"}}))
    else table.insert(head,ending) end
    return ui.Column{id="chapter."..id,gap=if tight then 18 else 26,
        web={tag="section",section=true,style={scroll_margin_top=W.bar:get()+14,padding_top=if tight then 22 else 31,
            padding_bottom=if tight then 32 else 50,border_top="1px solid var(--border)"}},
        style={width=w},ui.Row(head),body}
end
function W.code(id:string,source:string,header:ui.Node?,maxH:number?):ui.Node
    local pad=if W.narrow:get() then 14 else 20
    local fields:any={gap=13,style={background="#1C1D23",padding=pad,border_radius=10},
        web={style={width="100%"}}}
    if header then
        table.insert(fields,header)
        table.insert(fields,ui.Div{style={height=1,background="#393A43"}})
    end
    local size=if W.narrow:get() then 12 else 13
    local props:any={id=id,label="示例代码",web={tag="pre",role="group",tabIndex=0,
        style={display="block",font_family=W.mono,line_height=1.75,white_space="pre-wrap",overflow_wrap="anywhere",
            max_height=maxH,overflow_y=if maxH then "auto" else nil}},
        style={font_size=size,color="#F3F1EB",font_weight=430}}
    if id=="detail.snippet" then
        table.insert(props,syntax(source,size))
        table.insert(fields,ui.Div(props))
    else
        props.text=source
        table.insert(fields,ui.Text(props))
    end
    return ui.Column(fields)
end
function W.feedback():ui.Node
    local text=M.feedback:get()
    return ui.Column{id="book.feedback",web={role="status",live="polite",hidden=text=="",
        style={position="fixed",z_index=60,bottom="calc(28px + env(safe-area-inset-bottom))",left="50%",transform="translateX(-50%)",
            padding_inline=22,padding_block=12,pointer_events="none",max_width="90vw"}},
        style={background="$text",border_radius=8},
        W.text(text,14,560,"$surface")}
end
return W
