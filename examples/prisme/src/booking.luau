--!strict
local ui = require("ui")
local P = require("prisme")
local M = require("./studio")
local panel = require("./panels")

local function price():number return if M.member:get() then 12 else 15 end
local function slot():string
    local period=M.period:get()
    if period=="morning" then return "上午  09:30" end
    if period=="afternoon" then return "下午  14:00" end
    return "夜场  18:30"
end
local function visitor():string
    local name:string=M.name:get()
    return name:gsub("　"," "):match("^%s*(.-)%s*$") or ""
end
local function problem():string
    local name=visitor()
    if name=="" then return "请填写参观人昵称" end
    if (utf8.len(name) or 0)>18 then return "昵称最多 18 个字符" end
    return ""
end
local function issue()
    M.attempted:set(true)
    if problem()=="" then M.confirmed:set(true) end
end

local function total(w:number):ui.Node
    return M.row(w,8,{
        P.Text{text="合计",role="label"},ui.Spacer(),
        P.Text{id="amount",role="value",color="$accent",text=ui.binding(function()
            return "€ "..tostring(M.sum:get())
        end)},
    })
end

local function summary(w:number):ui.Node
    local inner=w-4
    return M.column(w,0,{
        M.image(w),M.v(18),
        M.row(inner,12,{
            P.Text{role="heading",text=ui.binding(function() return M.plate:get().title end)},
            P.Text{role="small",text=ui.binding(function() return M.plate:get().name end)},
            ui.Spacer(),
            M.compactButton("work.previous","left","上一件",function() M.turn(-1) end),
            M.compactButton("work.next","right","下一件",function() M.turn(1) end),
        }),
        M.v(10),P.Text{text=ui.binding(function() return M.plate:get().detail end),color="$muted"},
        M.v(22),P.Rule(),M.v(18),
        M.row(inner,6,{
            P.Text{role="small",text=ui.binding(function()
                return (if M.member:get() then "会员票" else "普通票").."     ×  "..M.tickets:get()
            end)},ui.Spacer(),
            P.Text{id="subtotal",role="label",text=ui.binding(function() return "€ "..M.tickets:get()*price() end)},
        }),
        M.v(10),
        M.row(inner,6,{P.Text{role="small",text="语音导览"},ui.Spacer(),
            P.Text{id="surcharge",role="label",text=ui.binding(function() return if M.audio:get() then "€ 6" else "€ 0" end)}}),
        M.v(6),total(inner),
    })
end

local function booking(w:number):ui.Node
    local pad=if w>=450 then 25 else 16
    local inner=w-2*pad-2
    return P.Card{width=w,gap=19,padding=pad,
        M.row(inner,10,{P.Text{role="title",text="参观信息"},ui.Spacer(),
            P.Badge{text="本地示例",tone="accent",round=true}}),
        P.Field{id="visitor",title="参观人",model=M.name,placeholder="输入昵称即可",width=inner,
            onSubmit=issue,
            invalid=ui.binding(function() return M.attempted:get() and problem()~="" end),
            hint=ui.binding(function()
                if M.attempted:get() and problem()~="" then return problem() end
                return "昵称只显示在本次生成的票样上"
            end)},
        ui.Column{gap=9,
            M.row(inner,6,{P.Text{role="label",text="选择场次"},ui.Spacer(),P.Text{role="small",text=ui.binding(slot)}}),
            P.Segmented{id="period",items=M.periods,model=M.period,width=inner},
        },
        M.row(inner,10,{P.Text{role="label",text="参观人数"},ui.Spacer(),
            P.Stepper{id="quantity",model=M.tickets,min=1,max=8,decreaseLabel="减少人数",increaseLabel="增加人数"}}),
        M.row(inner,0,{P.Checkbox{id="discount",text="会员价  ·  每人减 € 3",model=M.member},ui.Spacer()}),
        P.Rule(),
        ui.Column{gap=9,
            M.row(inner,8,{P.Text{text="语音导览",role="label"},
                P.Text{text="+ € 6",role="small"},ui.Spacer(),
                P.Switch{id="headset",label="语音导览",model=M.audio}}),
            M.row(inner,10,{P.Slider{id="sound",label="音量",model=M.volume,width=inner-52,
                    disabled=ui.binding(function() return not M.audio:get() end)},
                P.Text{role="caption",text=ui.binding(function()
                    return if M.audio:get() then math.round(M.volume:get()).."%" else "关闭"
                end)}}),
        },
        P.Button{id="issue",text="生成票样",icon="ticket",size="lg",width=inner,onClick=issue},
    }
end

local function ticket(w:number):ui.Node
    local wide=w>=810
    local pad=if w>=450 then 26 else 16
    local gap=if wide then 26 else 22
    local half=if wide then M.half(w-gap-2,0) else w-2
    local inner=half-pad*2
    local image=M.column(half,0,{
        M.image(half),
        ui.Column{gap=8,style={width=half,padding=pad,background="$accent"},
            P.Text{text=ui.binding(function() return M.plate:get().title end),
                role="display",color="$onAccent",size=if wide then 42 else 30},
            M.row(inner,8,{P.Text{role="label",color="$onAccent",text=ui.binding(function()
                return "P R I S M E     /     0"..tostring(M.plate:get().index)
            end)},ui.Spacer(),P.Icon{name="prism",size=25,color="$onAccent"}}),
        },
    })
    local function line(label:string, value:string):ui.Node
        return M.row(inner,12,{P.Text{text=label,role="small"},ui.Spacer(),P.Text{text=value,role="label"}})
    end
    local body=M.column(half,0,{
        ui.Column{gap=14,style={width=half,padding=pad},
            M.row(inner,10,{P.Icon{name="ticket",size=23,color="$accent"},P.Text{text="参观票样",role="title"},
                ui.Spacer(),P.Badge{text="仅供展示",tone="neutral",round=true}}),
            P.Rule(),
            P.Text{id="pass.name",text=visitor(),size=20,weight=600,width=inner},
            line("场次",slot()),line("参观人数",tostring(M.tickets:get()).." 人"),
            line("票种",if M.member:get() then "会员票" else "普通票"),
            line("语音导览",if M.audio:get() then "开启" else "关闭"),
            P.Rule(),total(inner),
        },
    })
    return M.column(w,20,{
        P.Card{width=w,padding=0,gap=0,style={border_radius=0},
            if wide then ui.Row{gap=gap,style={align_items="center"},image,body}
            else ui.Column{image,body}},
        ui.Row{gap=10,style={wrap=true,width=w},
            P.Button{id="edit",text="修改信息",icon="left",variant="outline",onClick=function() M.confirmed:set(false) end},
            P.Button{id="again",text="重新体验",icon="reset",variant="soft",onClick=M.reset},
        },
    })
end

return function(w:number):ui.Node
    local confirmed=M.confirmed:get()
    local wide=w>=810
    local gap=if wide then math.floor(w*0.056) else 24
    local col=if wide then M.half(w,gap) else w
    local content:ui.Node
    if confirmed then content=ticket(w)
    elseif wide then content=ui.Row{gap=gap,summary(col),booking(col)}
    else content=M.column(w,gap,{summary(col),booking(col)}) end
    return M.column(w,0,{
        M.v(if wide then 30 else 20),
        panel.heading(w,if confirmed then "你的票样" else "预约参观",
            if confirmed then "票样已在本机生成。未实际预约或支付，不能用于入场。"
            else "沿用展厅中的选择。价格和场次均为示例，信息只在本机处理。"),
        M.v(24),content,M.v(36),
    })
end
