--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")
local panel = require("./panels")

local tokens={"background","surface","border","muted","text","soft","accent","onAccent","hover","pressed","focus"}
local roles={"display","heading","title","body","label","small","caption","eyebrow","value"}
local samples={
    display="Prisme",heading="艺术与光",title="Les collections",body="大理石与光学玻璃",
    label="预约参观",small="选择展厅",caption="图录 03",eyebrow="P R I S M E",value="01 / 03",
}

local function poster(w:number, height:number):ui.Node
    local title=ui.binding(function() return M.plate:get().title end)
    return M.column(w,0,{
        P.Facet{label="折光与日轮",width=w,height=height-94},
        ui.Column{gap=4,style={width=w,height=94,padding=18,background="$accent"},
            M.row(w-36,12,{
                P.Text{text=title,size=23,weight=520,color="$onAccent"},ui.Spacer(),
                P.Text{text=ui.binding(function() return string.format("P  /  %02d",M.plate:get().index) end),
                    role="caption",color="$onAccent"},
            }),
            P.Text{size=13,color="$onAccent",text=ui.binding(function()
                return M.plate:get().name.."     ·     "..(if M.isDark:get() then "深色" else "浅色")
            end)},
        },
    })
end
local function tile(key:string,w:number,h:number):ui.Node
    local value=ui.binding(function() return ui.tokens()[key] end)
    local outline=key=="surface" or key=="background" or key=="onAccent"
    return ui.Button{id="token."..key,label="复制 "..key.." 色值",
        style={width=w,height=h,padding=0,border_radius=5,gap=4,
            align_items="start",flex_direction="column",background="$background",
            color="$text",hover_background="$soft",active_background="$border"},
        ui.Div{style={width=w,height=h-52,border_width=if outline then 1 else 0,
            border_radius=5,border_color="$border",background=value}},
        P.Text{text=key,role="label",size=13},
        P.Text{text=value,role="caption"},
        onClick=function() M.copy(ui.tokens()[key]) end,
    }
end
local function palette(w:number):ui.Node
    local columns=if w<410 then 2 elseif w<580 then 3 else 4
    local gap,h=if w<500 then 10 else 18,93
    local cell=math.floor((w-gap*(columns-1))/columns)
    local items:any={gap=gap,style={width=w,wrap=true}}
    for _,key in ipairs(tokens) do table.insert(items,tile(key,cell,h)) end
    table.insert(items,ui.Column{gap=8,style={width=cell,height=h,justify_content="center"},
        M.colors("color",nil,if cell>=115 then 30 else 25),
        P.Text{text="切换主色",role="caption"},
    })
    return ui.Row(items)
end
local function typeScale(w:number):ui.Node
    local inner=w-38
    local children:any={width=w,padding=18,gap=10,
        M.row(inner,10,{P.Text{text="文字层级",role="title"},ui.Spacer(),P.Text{text="Type",role="small"}}),
        P.Rule(),
    }
    for _,key in ipairs(roles) do
        local t=P.typeScale[key]
        local line:any={gap=10,style={width=inner,align_items="center"},
            P.Text{role=key :: P.TextRole,text=(samples :: any)[key]},ui.Spacer(),
        }
        if inner>370 then
            table.insert(line,P.Text{text=key,role="caption",width=74})
        end
        table.insert(line,P.Text{text=tostring(t.size).."  /  "..tostring(t.weight),role="caption",width=58})
        table.insert(children,ui.Row(line))
    end
    return P.Card(children)
end

local function icons(w:number):ui.Node
    local inner=w-38
    local across=math.min(8,math.floor((inner+6)/42))
    local cell=math.min(54,math.floor((inner-(across-1)*6)/across))
    local grid:any={gap=6,style={width=inner,wrap=true}}
    for _,glyph in ipairs(P.icons) do
        local name=glyph
        table.insert(grid,P.IconButton{id="icon."..name,icon=name,label="复制 "..name,
            height=cell,iconSize=if cell>=44 then 22 else 18,variant="quiet",
            style={background="$background"},onClick=function() M.copy(name) end})
    end
    return P.Card{width=w,gap=12,padding=18,
        M.row(inner,9,{P.Text{text="图标",role="title"},
            P.Badge{text=tostring(#P.icons),round=true},ui.Spacer(),P.Text{text="24 × 24",role="small"}}),
        P.Rule(),ui.Row(grid),P.Text{text="点击任意图标复制名称",role="small"},
    }
end

return function(w:number):ui.Node
    local wide=w>=940
    local gap=if wide then 30 else 18
    local left=if wide then math.floor(w*0.35) else w
    local colors=if wide then ui.Row{gap=gap,poster(left,315),palette(w-left-gap)}
        else M.column(w,22,{poster(w,math.min(355,math.floor(w/2)+96)),palette(w)})
    local half=if w>=780 then M.half(w,gap) else w
    return M.column(w,0,{
        M.v(if wide then 30 else 20),panel.heading(w,"设计规范","在顶栏切换主色和明暗模式。点击色板可复制当前色值。"),
        M.v(25),colors,M.v(26),
        ui.Row{gap=gap,style={wrap=true,width=w},typeScale(half),icons(half)},
        M.v(30),
    })
end
