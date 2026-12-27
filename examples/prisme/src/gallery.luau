--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")

local function artwork(w:number):ui.Node
    return M.column(w,8,{
        M.image(w),
        M.row(w,11,{
            ui.Text{id="plate.title",style={font_size=13,font_weight=560},
                text=ui.binding(function() return M.plate:get().title.."   ·   "..M.plate:get().name end)},
            ui.Spacer(),
            P.Text{role="caption",text=ui.binding(function() return string.format("%02d   /   03",M.plate:get().index) end)},
            M.h(2),M.compactButton("plate.previous","left","上一件",function() M.turn(-1) end),
            M.compactButton("plate.next","right","下一件",function() M.turn(1) end),
        }),
    })
end

local function identity(w:number,artHeight:number):ui.Node
    local size=math.min(w-27,378)
    local tight=w<400
    local h=math.floor(size*113/391)
    return M.column(w,0,{
        M.v(if tight then 1 else math.max(4,math.floor((artHeight-h-160)/2))),
        M.kicker("L U A U     /     D E S I G N   S Y S T E M"),
        M.v(if tight then 13 else 20),
        ui.Row{gap=10,style={align_items="center"},
            ui.Image{
                label="Prisme",
                src=ui.binding(function() return if M.isDark:get() then "assets/prisme-inverse.svg" else "assets/prisme.svg" end),
                style={width=size,height=h},
            },
            ui.Column{M.v(math.max(0,h-28)),P.Icon{name="diamond",color="$accent",size=16,solid=true}},
        },
        M.v(if tight then 13 else 17),
        P.Text{text="为 Louvre UI 打造的原生桌面组件库",size=if tight then 15 else 17,weight=410,color="$muted"},
        M.v(if tight then 22 else 28),
        ui.Row{gap=12,
            P.Button{id="browse",text="浏览组件",trailing="right",size=if w<300 then "md" else "lg",onClick=M.go("collection")},
            P.Button{id="start",text="快速开始",icon="code",variant="outline",size=if w<300 then "md" else "lg",onClick=M.go("guide")},
        },
    })
end

local function specimen(w:number,key:string,title:string,en:string,content:any):ui.Node
    return P.Card{width=w,height=220,padding=21,gap=18,
        ui.Row{gap=10,style={align_items="center",auto_width=false},
            P.Text{text=title,size=16,weight=590},P.Text{text=en,role="small"},ui.Spacer(),
            M.compactButton("open."..key,"upRight","查看"..title.."组件",function() M.open(key) end,"$surface")},
        content,
    }
end

local function actions(w:number):ui.Node
    local small=w<335
    local iconSize:P.Size=if small then "sm" else "md"
    return specimen(w,"Button","操作","Actions",ui.Column{gap=17,
        ui.Row{gap=10,
            P.Button{id="book",text="预约参观",trailing="upRight",onClick=M.go("booking"),
                size=if small then "sm" else "md"},
            P.Button{id="copy.color",text="复制色值",icon="copy",variant="outline",
                size=if small then "sm" else "md",onClick=function() M.copy(ui.tokens().accent) end},
        },
        ui.Row{gap=if small then 6 else 10,style={align_items="center"},
            ui.binding(function()
                return P.IconButton{id="like",size=iconSize,icon="heart",round=true,variant=if M.favorite:get() then "primary" else "outline",
                    label=if M.favorite:get() then "取消收藏" else "收藏作品",solid=M.favorite:get(),onClick=M.toggleFavorite}
            end),
            P.IconButton{id="palette",size=iconSize,icon="layers",label="进入设计规范",round=true,variant="ink",onClick=M.go("style")},
            P.IconButton{id="reference",size=iconSize,icon="book",label="打开指南",round=true,variant="soft",onClick=M.go("guide")},
            M.h(if small then 0 else 3),P.Rule{vertical=true},
            ui.binding(function()
                local marked=M.favorite:get()
                return P.Badge{text=if marked then "已收藏" else "可预约",
                    tone=if marked then "accent" else "success",dot=true,round=true}
            end),
        },
    })
end

local function choices(w:number):ui.Node
    local inner=w-44
    return specimen(w,"Segmented","选择","Selection",ui.Column{gap=17,
        P.Segmented{id="slot",items=M.periods,model=M.period,width=inner},
        M.row(inner,0,{P.Text{text="语音导览",role="body"},ui.Spacer(),
            P.Switch{id="audio",model=M.audio,label="语音导览"}}),
        M.row(inner,0,{P.Text{text="会员优惠",role="body"},ui.Spacer(),
            P.Checkbox{id="member",model=M.member,label="会员优惠"}}),
    })
end

local function values(w:number):ui.Node
    local inner=w-44
    return specimen(w,"Slider","调节","Controls",ui.Column{gap=16,
        M.row(inner,0,{P.Text{text="参观人数"},ui.Spacer(),P.Stepper{id="tickets",min=1,max=8,model=M.tickets,size="sm"}}),
        ui.Column{gap=6,
            M.row(inner,0,{P.Text{text="导览音量"},ui.Spacer(),
                P.Text{id="volume.label",role="label",color="$accent",
                    text=ui.binding(function() return tostring(math.round(M.volume:get())).."%" end)}}),
            P.Slider{id="volume",label="导览音量",model=M.volume,width=inner,disabled=ui.binding(function()return not M.audio:get() end)},
        },
    })
end

return function(w:number):ui.Node
    local narrow = w<800
    local gap = if w>=1000 then 22 else 14
    local aw=if narrow then w else math.floor(w*0.54/2)*2
    local hero = if narrow then M.column(w,24,{identity(w,0),artwork(aw)})
        else ui.Row{style={width=w},identity(w-aw-20,aw/2),M.h(20),artwork(aw)}
    local col=if not narrow then math.floor((w-2*gap)/3) elseif w>=610 then M.half(w,gap) else w
    return M.column(w,0,{
        M.v(if narrow then 22 else 35),hero,M.v(22),P.Rule(),M.v(21),
        M.row(w,12,{
            M.lead("组件选集",if w<565 then "" else "Sélection",narrow),ui.Spacer(),
            P.Button{id="reset",text="重置",icon="reset",variant="quiet",size="sm",
                style={background="$background"},onClick=M.reset},
        }),M.v(15),
        ui.Row{gap=gap,style={width=w,wrap=true},actions(col),choices(col),values(col)},
        M.v(35),
    })
end
